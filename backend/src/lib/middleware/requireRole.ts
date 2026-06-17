import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import type { AccessTokenPayload } from "@/lib/utils/jwt";
import type { Role } from "@/lib/constants/roles";

export function requireRole(user: AccessTokenPayload, ...allowed: Role[]) {
  if (!allowed.length) return;
  if (!allowed.includes(user.role as Role)) {
    throw new ApiError(403, ERROR_CODES.FORBIDDEN, "Insufficient permissions");
  }
}
