import type { NextRequest } from "next/server";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import { verifyAccessToken, type AccessTokenPayload } from "@/lib/utils/jwt";

export function getBearerToken(req: NextRequest): string | null {
  const header = req.headers.get("authorization");
  if (!header?.startsWith("Bearer ")) return null;
  return header.slice(7).trim() || null;
}

export function authenticateRequest(req: NextRequest): AccessTokenPayload {
  const token = getBearerToken(req);
  if (!token) {
    throw new ApiError(401, ERROR_CODES.UNAUTHORIZED, "No token provided");
  }
  try {
    return verifyAccessToken(token);
  } catch {
    throw new ApiError(401, ERROR_CODES.INVALID_TOKEN, "Invalid or expired token");
  }
}
