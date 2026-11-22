import type { Metadata } from "next";
import "./globals.css";
import "./analytics.css";

export const metadata: Metadata = {
  title: "Clops GTM — Your always-on go-to-market team",
  description: "Turn your website into a clear go-to-market plan, market intelligence, and competitor monitoring.",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
