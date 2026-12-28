import type { Metadata, Viewport } from "next";
import { Inter } from "next/font/google";
import { description, name, siteUrl } from "@/lib/site";
import "./globals.css";

// Apple devices use their own system font. Others download Inter, the closest match.
const font = Inter({ variable: "--font", subsets: ["latin"], preload: false });

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  title: { default: `${name}: check your Mac before you erase it`, template: `%s | ${name}` },
  description,
  openGraph: { siteName: name, type: "website" },
  twitter: { card: "summary_large_image" },
};

export const viewport: Viewport = {
  themeColor: "#ffffff",
  colorScheme: "light",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={font.variable}>
      <body>{children}</body>
    </html>
  );
}
