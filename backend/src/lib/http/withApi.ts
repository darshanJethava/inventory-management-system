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

// CORS headers — static CORS is set in next.config.mjs headers(),
// but OPTIONS preflight also needs a 204 response handled here.
function corsHeaders(): HeadersInit {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET,POST,PUT,PATCH,DELETE,OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    "Access-Control-Max-Age": "86400",
  };
}

/**
 * Wraps a Next.js App Router handler with:
 *  – OPTIONS preflight (204) handling
 *  – MongoDB connection (cached, serverless-safe)
 *  – Structured error normalisation (ApiError → JSON, Zod → JSON, unknown → 500)
 *  – CORS headers on every response
 */
export function withApi<T = any>(handler: RouteHandler<T>): RouteHandler<T> {
  return async (req, context) => {
    // Handle preflight
    if (req.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders() });
    }

    try {
      await connectDb();
      const response = await handler(req, context);

      // Attach CORS headers to every response
      const headers = new Headers(response.headers);
      Object.entries(corsHeaders()).forEach(([k, v]) => headers.set(k, v as string));
      return new Response(response.body, { status: response.status, headers });
    } catch (err) {
      const headers = new Headers(corsHeaders());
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
