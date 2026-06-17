import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { authService } from "@/lib/services/authService";
import { updateWorkerSchema } from "@/lib/validation/workerSchemas";
import { successJson } from "@/lib/utils/apiResponse";
import User from "@/lib/database/models/User";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";

type Context = {
  params: Promise<{ id: string }>;
};

export const GET = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.MANAGER);

  const { id } = await params;
  const worker = await User.findOne({
    _id: id,
    businessId: user.businessId,
  }).select("-password");

  if (!worker) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Worker not found");
  }

  return successJson(worker);
});

export const PUT = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER); // Only owner can edit workers

  const { id } = await params;
  const body = await req.json();
  const input = updateWorkerSchema.parse(body);

  const worker = await User.findOne({
    _id: id,
    businessId: user.businessId,
    role: { $in: [ROLES.STAFF, ROLES.MANAGER] },
  });

  if (!worker) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Worker not found");
  }

  if (input.firstName !== undefined) worker.firstName = input.firstName;
  if (input.lastName !== undefined) worker.lastName = input.lastName;
  if (input.email !== undefined) worker.email = input.email;
  if (input.phone !== undefined) worker.phone = input.phone;
  if (input.role !== undefined) worker.role = input.role;
  if (input.isActive !== undefined) worker.isActive = input.isActive;

  await worker.save();

  const workerObj = worker.toObject();
  const { password, ...workerWithoutPassword } = workerObj;

  return successJson(workerWithoutPassword, "Worker updated successfully");
});

export const DELETE = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER);

  const { id } = await params;
  await authService.deleteWorker(user.businessId.toString(), id);
  return successJson({ message: "Worker deleted successfully" });
});
