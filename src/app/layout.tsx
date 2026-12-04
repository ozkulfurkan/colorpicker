import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: { default: "ColorLab", template: "%s · ColorLab" },
  description: "Endüstriyel renk formülasyon ve pigment eşleştirme platformu",
  robots: { index: false, follow: false },
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="tr" className="h-full antialiased">
      <body className="min-h-full">{children}</body>
    </html>
  );
}
