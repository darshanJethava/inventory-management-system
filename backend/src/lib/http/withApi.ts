import type { NextRequest } from "next/server";
import { ZodError } from "zod";
import { connectDb } from "@/lib/database/mongoose";
import { ApiError } from "@/lib/utils/apiError";
import { errorJson } from "@/lib/utils/apiResponse";
import { ERROR_CODES } from "@/lib/constants/errorCodes";

type RouteContext<T = any> = {
  params: Promise<T>;
};

type RouteHandler<T = any> = (req: NextRequest, context: RouteContext<T>) => Promise<Response>;

/**
 * Wraps a Next.js App Router handler with:
 *  – MongoDB connection (cached, serverless-safe)
 *  – Structured error normalisation (ApiError → JSON, Zod → JSON, unknown → 500)
 *
 * CORS is handled by src/proxy.ts (Edge) — no duplication here.
 */
export function withApi<T = any>(handler: RouteHandler<T>): RouteHandler<T> {
  return async (req, context) => {
    try {
      await connectDb();
      return await handler(req, context);
    } catch (err) {
      if (err instanceof SyntaxError) {
        return errorJson(400, ERROR_CODES.VALIDATION_ERROR, "Invalid JSON body");
      }
      if (err instanceof ApiError) {
        return errorJson(err.statusCode, err.code, err.message, err.details);
      }
      if (err instanceof ZodError) {
        return errorJson(400, ERROR_CODES.VALIDATION_ERROR, "Validation failed", {
          issues: err.flatten(),
        });
      }
      console.error("[api:unhandled]", err);
      return errorJson(
        500,
        ERROR_CODES.INTERNAL_ERROR,
        process.env.NODE_ENV === "production" ? "Internal server error" : String(err)
      );
    }
  };
}
