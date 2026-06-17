import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Inventory API",
  description: "Inventory management REST API",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
