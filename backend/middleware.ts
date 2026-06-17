export { proxy as middleware } from "./src/proxy";

export const config = {
  matcher: "/api/:path*",
};
