"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Beaker,
  Bot,
  FileBarChart,
  FlaskConical,
  LayoutDashboard,
  Palette,
  Pipette,
  ScrollText,
  Settings,
  Sheet,
  type LucideIcon,
} from "lucide-react";
import { cn } from "@/lib/utils";
import type { NavIcon, NavItem } from "./nav-items";

const ICONS: Record<NavIcon, LucideIcon> = {
  dashboard: LayoutDashboard,
  quickEntry: Sheet,
  colors: Palette,
  pigments: Beaker,
  formulations: ScrollText,
  matching: Pipette,
  assistant: Bot,
  trials: FlaskConical,
  reports: FileBarChart,
  settings: Settings,
};

export function SidebarNav({ sections }: { sections: { title: string | null; items: NavItem[] }[] }) {
  const pathname = usePathname();
  return (
    <nav className="flex flex-1 flex-col gap-5 overflow-y-auto px-3 py-4">
      {sections.map((s, i) => (
        <div key={i} className="flex flex-col gap-0.5">
          {s.title && (
            <div className="px-3 pb-1 text-[11px] font-semibold uppercase tracking-wider text-sidebar-foreground/50">
              {s.title}
            </div>
          )}
          {s.items.map((item) => {
            const Icon = ICONS[item.icon];
            const active = item.href === "/" ? pathname === "/" : pathname.startsWith(item.href);
            return (
              <Link
                key={item.href}
                href={item.href}
                aria-current={active ? "page" : undefined}
                className={cn(
                  "flex items-center gap-3 rounded-md px-3 py-2 text-sm transition-colors",
                  active
                    ? "bg-sidebar-active font-medium text-white"
                    : "text-sidebar-foreground hover:bg-sidebar-active/60 hover:text-white",
                )}
              >
                <Icon className="size-4 shrink-0" />
                <span className="truncate">{item.label}</span>
              </Link>
            );
          })}
        </div>
      ))}
    </nav>
  );
}
