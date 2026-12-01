import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  output: "standalone",
  devIndicators: false,
  serverExternalPackages: ["exceljs", "pdf-lib", "bcryptjs", "@aws-sdk/client-s3"],
  images: {
    unoptimized: true,
  },
};

export default nextConfig;
