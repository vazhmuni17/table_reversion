import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: {
    default: "DiniBee",
    template: "%s | DiniBee",
  },
  description: "DiniBee Table Booking & Dining Platform",
  icons: { icon: "/dinibee-favicon.png", shortcut: "/dinibee-favicon.png" },
  openGraph: {
    title: "DiniBee",
    description: "DiniBee Table Booking & Dining Platform",
    siteName: "DiniBee",
    images: [{ url: "/dinibee-logo.png" }],
  },
  other: { "codex-preview": "development" },
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en" suppressHydrationWarning><body>{children}</body></html>;
}
