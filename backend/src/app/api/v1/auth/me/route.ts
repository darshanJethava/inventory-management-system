import type { NextRequest } from "next/server";
import { successJson } from "@/lib/utils/apiResponse";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { updateMeSchema } from "@/lib/validation/authSchemas";
import { authService } from "@/lib/services/authService";

export const GET = withApi(async (req: NextRequest) => {
  const auth = authenticateRequest(req);
  const user = await authService.getProfile(auth.userId);
  return successJson(user, "Profile retrieved");
});

export const PUT = withApi(async (req: NextRequest) => {
  const auth = authenticateRequest(req);
  const body = updateMeSchema.parse(await req.json());
  const user = await authService.updateProfile(auth.userId, body);
  return successJson(user, "Profile updated");
});
