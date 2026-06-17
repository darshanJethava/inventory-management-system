import type { NextRequest } from "next/server";
import { successJson } from "@/lib/utils/apiResponse";
import { withApi } from "@/lib/http/withApi";
import { refreshSchema } from "@/lib/validation/authSchemas";
import { authService } from "@/lib/services/authService";

export const POST = withApi(async (req: NextRequest) => {
  const body = refreshSchema.parse(await req.json());
  const result = await authService.refresh(body.refreshToken);
  return successJson(result, "Token refreshed");
});
