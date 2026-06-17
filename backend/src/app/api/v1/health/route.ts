import { NextResponse } from "next/server";
import { connectDb } from "@/lib/database/mongoose";

/**
 * GET /api/v1/health
 *
 * Lightweight liveness + DB warmup endpoint.
 * Called at Flutter app startup (before the user taps login) so that the
 * MongoDB Atlas connection is already warm when the real login request arrives.
 * This eliminates the cold-start penalty (~5–12 s) that caused login timeouts.
 */
export const dynamic = "force-dynamic"; // Never cache this route

export async function GET() {
  const start = Date.now();

  let dbStatus: "ok" | "error" = "ok";
  let dbMessage: string | undefined;

  try {
    await connectDb();
  } catch (e) {
    dbStatus = "error";
    dbMessage =
      process.env.NODE_ENV === "production"
        ? "Database unavailable"
        : String(e);
  }

  return NextResponse.json(
    {
      success: true,
      status: "ok",
      db: dbStatus,
      ...(dbMessage ? { dbMessage } : {}),
      latencyMs: Date.now() - start,
      timestamp: new Date().toISOString(),
    },
    {
      status: 200,
      headers: {
        // Allow any origin (this is a public health endpoint)
        "Access-Control-Allow-Origin": "*",
        // Don't let CDNs or proxies cache it
        "Cache-Control": "no-store",
      },
    }
  );
}
