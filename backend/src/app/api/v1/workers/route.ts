import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { authService } from "@/lib/services/authService";
import { createWorkerSchema } from "@/lib/validation/authSchemas";
import { successJson } from "@/lib/utils/apiResponse";

export const GET = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER);

  const workers = await authService.getWorkers(user.businessId);
  return successJson(workers);
});

export const POST = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER);

  const body = await req.json();
  const input = createWorkerSchema.parse(body);

  // successJson(data, message?, status?, pagination?)
  const worker = await authService.createWorker(user.userId, user.businessId, input);
  return successJson(worker, "Worker created", 201);
});
