import { NextResponse } from "next/server";

export function successJson<T>(
  data: T,
  message?: string,
  status = 200,
  pagination?: Record<string, unknown>
) {
  const body: Record<string, unknown> = {
    success: true,
    data,
    timestamp: new Date().toISOString(),
  };
  if (message) body.message = message;
  if (pagination) body.pagination = pagination;
  return NextResponse.json(body, { status });
}

export function errorJson(
  statusCode: number,
  code: string,
  message: string,
  details?: Record<string, unknown>
) {
  return NextResponse.json(
    {
      success: false,
      message,
      error: {
        code,
        message,
        statusCode,
        ...(details ? { details } : {}),
      },
      timestamp: new Date().toISOString(),
    },
    { status: statusCode }
  );
}
