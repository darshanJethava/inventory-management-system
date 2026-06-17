import jwt from "jsonwebtoken";
import { getEnv } from "@/lib/config/env";
import type { Role } from "@/lib/constants/roles";

export type AccessTokenPayload = {
  userId: string;
  businessId: string;
  role: Role;
  email: string;
};

export function signAccessToken(payload: AccessTokenPayload): string {
  const env = getEnv();
  return jwt.sign(payload, env.JWT_SECRET, {
    expiresIn: env.JWT_EXPIRES_IN as jwt.SignOptions["expiresIn"],
  });
}

export function signRefreshToken(userId: string): string {
  const env = getEnv();
  return jwt.sign({ userId, type: "refresh" }, env.JWT_REFRESH_SECRET, {
    expiresIn: env.JWT_REFRESH_EXPIRES_IN as jwt.SignOptions["expiresIn"],
  });
}

export function verifyAccessToken(token: string): AccessTokenPayload {
  const env = getEnv();
  const decoded = jwt.verify(token, env.JWT_SECRET) as AccessTokenPayload & jwt.JwtPayload;
  return {
    userId: decoded.userId,
    businessId: decoded.businessId,
    role: decoded.role,
    email: decoded.email,
  };
}

export function verifyRefreshToken(token: string): { userId: string } {
  const env = getEnv();
  const decoded = jwt.verify(token, env.JWT_REFRESH_SECRET) as jwt.JwtPayload & {
    userId: string;
    type?: string;
  };
  if (decoded.type !== "refresh") {
    throw new Error("Invalid refresh token");
  }
  return { userId: decoded.userId };
}
