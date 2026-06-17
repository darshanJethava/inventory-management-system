import type { NextRequest } from "next/server";
import { successJson } from "@/lib/utils/apiResponse";
import { withApi } from "@/lib/http/withApi";
import { registerOwnerSchema } from "@/lib/validation/authSchemas";
import { authService } from "@/lib/services/authService";

export const POST = withApi(async (req: NextRequest) => {
  const body = registerOwnerSchema.parse(await req.json());
  const result = await authService.registerOwner(body);
  return successJson(result, "Registration successful", 201);
});
