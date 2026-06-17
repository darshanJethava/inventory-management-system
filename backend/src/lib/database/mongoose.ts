import mongoose from "mongoose";
import { getEnv } from "@/lib/config/env";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";

// ─── Serverless-safe connection cache ────────────────────────────────────────
// In serverless environments (Vercel), each cold start gets a fresh Node.js
// module scope, but warm invocations share the same global. We pin the cache
// to `global` so warm lambdas skip reconnection (saves ~300 ms per request).

interface MongooseCache {
  conn: typeof mongoose | null;
  promise: Promise<typeof mongoose> | null;
}

declare global {
  // eslint-disable-next-line no-var
  var __mongoCache: MongooseCache | undefined;
}

// Always persist on global so every lambda invocation can reuse an open socket.
global.__mongoCache = global.__mongoCache ?? { conn: null, promise: null };
const cache: MongooseCache = global.__mongoCache;

// ─── Connection options ───────────────────────────────────────────────────────
const CONNECT_OPTIONS: mongoose.ConnectOptions = {
  bufferCommands: false,           // fail immediately if not connected
  serverSelectionTimeoutMS: 10_000,
  socketTimeoutMS: 45_000,
  connectTimeoutMS: 10_000,
  maxPoolSize: 10,                 // keep open for warm lambda reuse
  minPoolSize: 1,
  retryWrites: true,
  family: 4,                       // Force IPv4 to bypass DNS SRV ECONNREFUSED
};

// ─── Helper: classify Atlas-specific failures ─────────────────────────────────
function isAtlasNetworkError(e: unknown): boolean {
  const msg = String(e);
  return (
    msg.includes("ECONNREFUSED") ||
    msg.includes("querySrv") ||
    msg.includes("ETIMEOUT") ||
    msg.includes("ENOTFOUND") ||
    msg.includes("MongoServerSelectionError") ||
    msg.includes("MongoNetworkError")
  );
}

function buildUserMessage(e: unknown): string {
  if (process.env.NODE_ENV === "production") {
    return "Database connection failed. Please try again.";
  }
  if (isAtlasNetworkError(e)) {
    return (
      "Cannot reach MongoDB Atlas. Checklist:\n" +
      "  1. Network Access → Add IP 0.0.0.0/0 (or your machine IP).\n" +
      "  2. Cluster is not paused (free-tier pauses after 60 days idle).\n" +
      "  3. MONGODB_URI in .env.local is correct.\n" +
      `Raw error: ${String(e)}`
    );
  }
  return `Database connection failed: ${String(e)}`;
}

// ─── Public API ───────────────────────────────────────────────────────────────

/**
 * Returns a cached Mongoose connection. Safe to call on every request —
 * subsequent calls within the same warm lambda are instant (cache hit).
 */
export async function connectDb(): Promise<typeof mongoose> {
  // 1. Env validation (fast fail before any network I/O)
  let mongoUri: string;
  try {
    mongoUri = getEnv().MONGODB_URI;
  } catch (err) {
    throw new ApiError(
      500,
      ERROR_CODES.INTERNAL_ERROR,
      process.env.NODE_ENV === "production"
        ? "Server configuration error"
        : `Missing/invalid environment: ${String(err)}`
    );
  }

  // 2. Return warm connection immediately
  if (cache.conn) return cache.conn;

  // 3. Reuse in-flight connection promise (handles concurrent cold starts)
  if (!cache.promise) {
    cache.promise = mongoose.connect(mongoUri, CONNECT_OPTIONS);
  }

  // 4. Await — only one caller actually waits; the rest piggyback
  try {
    cache.conn = await cache.promise;
    return cache.conn;
  } catch (e) {
    // Reset so the next request gets a clean retry
    cache.conn = null;
    cache.promise = null;
    throw new ApiError(500, ERROR_CODES.INTERNAL_ERROR, buildUserMessage(e));
  }
}
