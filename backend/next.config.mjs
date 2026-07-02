import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  poweredByHeader: false,
  // Required for Vercel monorepo deployments with Turbopack.
  // Vercel sets outputFileTracingRoot to the repo root (/vercel/path0),
  // so we must match it here to avoid middleware.js.nft.json ENOENT errors.
  outputFileTracingRoot: path.join(__dirname, '..'),
};

export default nextConfig;
