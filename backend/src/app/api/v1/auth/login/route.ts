import type { NextRequest } from "next/server";
import { successJson } from "@/lib/utils/apiResponse";
import { withApi } from "@/lib/http/withApi";
import { loginSchema } from "@/lib/validation/authSchemas";
import { authService } from "@/lib/services/authService";

export const POST = withApi(async (req: NextRequest) => {
  const body = loginSchema.parse(await req.json());
  const result = await authService.login(body);
  return successJson(result, "Login successful");
});
