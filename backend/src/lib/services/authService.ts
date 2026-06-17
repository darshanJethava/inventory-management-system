import mongoose from "mongoose";
import User from "@/lib/database/models/User";
import Business from "@/lib/database/models/Business";
import { ROLES } from "@/lib/constants/roles";
import { defaultPermissionsForRole } from "@/lib/constants/permissions";
import { hashPassword, verifyPassword } from "@/lib/utils/password";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import {
  signAccessToken,
  signRefreshToken,
  verifyRefreshToken,
  type AccessTokenPayload,
} from "@/lib/utils/jwt";

export type RegisterOwnerInput = {
  email: string;
  password: string;
  firstName: string;
  lastName: string;
  phone?: string;
  businessName: string;
  businessType?: string;
};

export type LoginInput = {
  email: string;
  password: string;
};

export type CreateWorkerInput = {
  email: string;
  password: string;
  firstName: string;
  lastName: string;
  phone?: string;
  role?: string;
  permissions?: Partial<Record<string, boolean>>;
};

function toPublicUser(doc: {
  _id: mongoose.Types.ObjectId;
  email: string;
  firstName: string;
  lastName: string;
  role: string;
  phone?: string | null;
  businessId: mongoose.Types.ObjectId;
  permissions: Record<string, boolean>;
  isActive: boolean;
  lastLogin?: Date | null;
}) {
  return {
    id: doc._id.toString(),
    email: doc.email,
    firstName: doc.firstName,
    lastName: doc.lastName,
    role: doc.role,
    phone: doc.phone ?? undefined,
    businessId: doc.businessId.toString(),
    permissions: doc.permissions,
    isActive: doc.isActive,
    lastLogin: doc.lastLogin?.toISOString() ?? null,
  };
}

export class AuthService {
  async registerOwner(input: RegisterOwnerInput) {
    const email = input.email.trim().toLowerCase();
    const passwordHash = await hashPassword(input.password);

    const session = await mongoose.startSession();
    try {
      const result = await session.withTransaction(async () => {
        const existing = await User.findOne({ email }).session(session);
        if (existing) {
          throw new ApiError(409, ERROR_CODES.USER_EXISTS, "An account with this email already exists");
        }

        const userId = new mongoose.Types.ObjectId();

        const [businessDoc] = await Business.create(
          [
            {
              _id: new mongoose.Types.ObjectId(),
              name: input.businessName.trim(),
              ownerId: userId,
              businessType: input.businessType?.trim(),
              isActive: true,
            },
          ],
          { session }
        );

        const permissions = defaultPermissionsForRole(ROLES.OWNER);

        const [userDoc] = await User.create(
          [
            {
              _id: userId,
              email,
              password: passwordHash,
              firstName: input.firstName.trim(),
              lastName: input.lastName.trim(),
              role: ROLES.OWNER,
              phone: input.phone?.trim(),
              isActive: true,
              businessId: businessDoc._id,
              permissions,
            },
          ],
          { session }
        );

        const tokenUser = toPublicUser(userDoc);
        const accessToken = signAccessToken({
          userId: userDoc._id.toString(),
          businessId: businessDoc._id.toString(),
          role: ROLES.OWNER,
          email: userDoc.email,
        });
        const refreshToken = signRefreshToken(userDoc._id.toString());

        return {
          user: tokenUser,
          accessToken,
          refreshToken,
          business: {
            id: businessDoc._id.toString(),
            name: businessDoc.name,
          },
        };
      });

      return result!;
    } finally {
      await session.endSession();
    }
  }

  async createWorker(ownerId: string, businessId: string, input: CreateWorkerInput) {
    const email = input.email.trim().toLowerCase();
    const passwordHash = await hashPassword(input.password);

    const existing = await User.findOne({ email });
    if (existing) {
      throw new ApiError(409, ERROR_CODES.USER_EXISTS, "An account with this email already exists");
    }

    const role = input.role === ROLES.MANAGER ? ROLES.MANAGER : ROLES.STAFF;
    const defaultPermissions = defaultPermissionsForRole(role);
    const permissions = { ...defaultPermissions, ...input.permissions };

    const worker = await User.create({
      email,
      password: passwordHash,
      firstName: input.firstName.trim(),
      lastName: input.lastName.trim(),
      role,
      phone: input.phone?.trim(),
      isActive: true,
      businessId: new mongoose.Types.ObjectId(businessId),
      permissions,
      createdBy: new mongoose.Types.ObjectId(ownerId),
    });

    return toPublicUser(worker);
  }

  async getWorkers(businessId: string) {
    const workers = await User.find({
      businessId: new mongoose.Types.ObjectId(businessId),
      role: { $in: [ROLES.STAFF, ROLES.MANAGER] },
    });
    return workers.map(toPublicUser);
  }

  async deleteWorker(businessId: string, workerId: string) {
    const result = await User.deleteOne({
      _id: new mongoose.Types.ObjectId(workerId),
      businessId: new mongoose.Types.ObjectId(businessId),
      role: { $in: [ROLES.STAFF, ROLES.MANAGER] },
    });

    if (result.deletedCount === 0) {
      throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Worker not found");
    }

    return { success: true };
  }

  async login(input: LoginInput) {
    const email = input.email.trim().toLowerCase();
    console.log(`[Auth] Attempting login for email: ${email}`);
    
    const user = await User.findOne({ email }).select("+password");
    if (!user || !user.isActive) {
      console.warn(`[Auth] Login failed: User not found or inactive for email: ${email}`);
      throw new ApiError(401, ERROR_CODES.INVALID_CREDENTIALS, "Invalid email or password");
    }

    console.log(`[Auth] User found: ${user._id}. Verifying password...`);
    const ok = await verifyPassword(input.password, user.password as string);
    if (!ok) {
      console.warn(`[Auth] Login failed: Invalid password for email: ${email}`);
      throw new ApiError(401, ERROR_CODES.INVALID_CREDENTIALS, "Invalid email or password");
    }

    console.log(`[Auth] Password verified for ${email}. Generating tokens...`);
    user.lastLogin = new Date();
    await user.save();

    const safe = await User.findById(user._id);
    if (!safe) throw new ApiError(500, ERROR_CODES.INTERNAL_ERROR, "Unexpected error");

    const accessToken = signAccessToken({
      userId: safe._id.toString(),
      businessId: safe.businessId.toString(),
      role: safe.role as AccessTokenPayload["role"],
      email: safe.email,
    });
    const refreshToken = signRefreshToken(safe._id.toString());
    
    console.log(`[Auth] Tokens generated successfully for ${email}`);

    return {
      user: toPublicUser(safe),
      accessToken,
      refreshToken,
    };
  }

  async refresh(refreshToken: string) {
    let userId: string;
    try {
      userId = verifyRefreshToken(refreshToken).userId;
    } catch {
      throw new ApiError(401, ERROR_CODES.INVALID_TOKEN, "Invalid refresh token");
    }
    const user = await User.findById(userId);
    if (!user || !user.isActive) {
      throw new ApiError(401, ERROR_CODES.INVALID_TOKEN, "Invalid refresh token");
    }

    const accessToken = signAccessToken({
      userId: user._id.toString(),
      businessId: user.businessId.toString(),
      role: user.role as AccessTokenPayload["role"],
      email: user.email,
    });
    const newRefresh = signRefreshToken(user._id.toString());

    return {
      user: toPublicUser(user),
      accessToken,
      refreshToken: newRefresh,
    };
  }

  async getProfile(userId: string) {
    const user = await User.findById(userId);
    if (!user || !user.isActive) {
      throw new ApiError(404, ERROR_CODES.NOT_FOUND, "User not found");
    }
    return toPublicUser(user);
  }

  async updateProfile(
    userId: string,
    patch: { firstName?: string; lastName?: string; phone?: string }
  ) {
    const user = await User.findById(userId);
    if (!user || !user.isActive) {
      throw new ApiError(404, ERROR_CODES.NOT_FOUND, "User not found");
    }
    if (patch.firstName !== undefined) user.firstName = patch.firstName.trim();
    if (patch.lastName !== undefined) user.lastName = patch.lastName.trim();
    if (patch.phone !== undefined) user.phone = patch.phone.trim();
    await user.save();
    return toPublicUser(user);
  }
}

export const authService = new AuthService();
