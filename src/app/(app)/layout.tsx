import { requireUser } from "@/server/auth/dal";
import { getMessages } from "@/i18n";
import { SidebarNav } from "@/components/layout/sidebar";
import { navSections } from "@/components/layout/nav-items";
import { LogoutButton } from "@/components/layout/logout-button";

const ROLE_LABELS: Record<string, string> = {
  admin: "Yönetici",
  lab_manager: "Laboratuvar Sorumlusu",
  operator: "Operatör",
  viewer: "İzleyici",
};

export default async function AppLayout({ children }: LayoutProps<"/">) {
  const user = await requireUser();
  const m = getMessages(user.locale);
  return (
    <div className="flex min-h-screen">
      <aside className="sticky top-0 hidden h-screen w-60 shrink-0 flex-col bg-sidebar md:flex">
        <div className="flex h-14 items-center gap-2.5 border-b border-white/10 px-5">
          <div className="grid size-7 grid-cols-2 gap-0.5 overflow-hidden rounded">
            <span className="bg-[#7a3b1f]" />
            <span className="bg-[#c9a227]" />
            <span className="bg-[#3b6aa0]" />
            <span className="bg-[#2b2b2b]" />
          </div>
          <div className="leading-tight">
            <div className="text-sm font-semibold text-white">{m.app.name}</div>
            <div className="text-[10px] text-sidebar-foreground/70">Renk Laboratuvarı</div>
          </div>
        </div>
        <SidebarNav sections={navSections(m)} />
      </aside>
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="sticky top-0 z-10 flex h-14 items-center justify-between border-b bg-card/95 px-4 backdrop-blur md:px-8">
          <details className="md:hidden">
            <summary className="cursor-pointer text-sm font-medium">{m.app.name} ☰</summary>
            <div className="absolute left-0 right-0 top-14 bg-sidebar">
              <SidebarNav sections={navSections(m)} />
            </div>
          </details>
          <div className="hidden text-sm text-muted-foreground md:block">{m.app.tagline}</div>
          <div className="flex items-center gap-3">
            <div className="text-right leading-tight">
              <div className="text-sm font-medium">{user.name}</div>
              <div className="text-xs text-muted-foreground">{ROLE_LABELS[user.role] ?? user.role}</div>
            </div>
            <LogoutButton label={m.auth.logout} />
          </div>
        </header>
        <main className="flex-1 px-4 py-6 md:px-8">{children}</main>
      </div>
    </div>
  );
}
