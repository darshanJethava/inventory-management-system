import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";

const localOriginRegex = /^(https?:\/\/)(localhost|127\.0\.0\.1)(:\d+)?$/;
const lanOriginRegex =
  /^(https?:\/\/)(10\.(?:\d{1,3}\.){2}\d{1,3}|192\.168\.\d{1,3}\.\d{1,3}|172\.(?:1[6-9]|2\d|3[0-1])\.\d{1,3}\.\d{1,3})(:\d+)?$/;

function parseAllowedOrigins(): string[] {
  const raw = process.env.ALLOWED_ORIGINS;
  if (!raw) return [];
  return raw
    .split(",")
    .map((origin) => origin.trim())
    .filter(Boolean);
}

function isAllowedOrigin(origin: string | null): boolean {
  if (!origin) return true; // allow non-browser (mobile) requests
  if (process.env.NODE_ENV !== "production") return true; // allow everything in dev
  if (process.env.CORS_ALLOW_ALL === "true") return true;

  if (localOriginRegex.test(origin) || lanOriginRegex.test(origin)) {
    return true;
  }

  const allowed = parseAllowedOrigins();
  return allowed.includes(origin);
}

function corsHeaders(origin: string | null): HeadersInit {
  const resolvedOrigin = origin && isAllowedOrigin(origin) ? origin : "*";

  return {
    "Access-Control-Allow-Origin": resolvedOrigin,
    "Access-Control-Allow-Methods": "GET,POST,PUT,PATCH,DELETE,OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    "Access-Control-Max-Age": "86400",
  };
}

export function proxy(request: NextRequest) {
  const origin = request.headers.get("origin");
  const headers = corsHeaders(origin);

  if (request.method === "OPTIONS") {
    return new NextResponse(null, { status: 204, headers });
  }

  const response = NextResponse.next();
  Object.entries(headers).forEach(([key, value]) => {
    response.headers.set(key, value);
  });

  return response;
}

export const config = {
  matcher: "/api/:path*",
};
