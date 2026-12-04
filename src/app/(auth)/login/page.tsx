import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getCurrentUser } from "@/server/auth/dal";
import { getMessages } from "@/i18n";
import { LoginForm } from "./login-form";

export const metadata: Metadata = { title: "Giriş" };

export default async function LoginPage() {
  if (await getCurrentUser()) redirect("/");
  const m = getMessages();
  return (
    <main className="flex min-h-screen items-center justify-center bg-sidebar p-6">
      <div className="w-full max-w-sm">
        <div className="mb-6 flex items-center gap-3 text-white">
          <LogoMark />
          <div>
            <div className="text-lg font-semibold">{m.app.name}</div>
            <div className="text-xs text-sidebar-foreground">{m.app.tagline}</div>
          </div>
        </div>
        <div className="rounded-lg border border-white/10 bg-card p-6 shadow-lg">
          <h1 className="text-lg font-semibold">{m.auth.title}</h1>
          <p className="mb-5 mt-1 text-sm text-muted-foreground">{m.auth.subtitle}</p>
          <LoginForm m={m.auth} />
        </div>
      </div>
    </main>
  );
}

function LogoMark() {
  return (
    <div className="grid size-9 grid-cols-2 gap-0.5 overflow-hidden rounded-md">
      <span className="bg-[#7a3b1f]" />
      <span className="bg-[#c9a227]" />
      <span className="bg-[#1e3a5f]" />
      <span className="bg-[#2b2b2b]" />
    </div>
  );
}
