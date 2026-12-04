import type { Messages } from "@/i18n/tr";

export type NavIcon =
  | "dashboard"
  | "quickEntry"
  | "colors"
  | "pigments"
  | "formulations"
  | "matching"
  | "assistant"
  | "trials"
  | "reports"
  | "settings";

export interface NavItem {
  href: string;
  label: string;
  icon: NavIcon;
}

export function navSections(m: Messages): { title: string | null; items: NavItem[] }[] {
  return [
    { title: null, items: [{ href: "/", label: m.nav.dashboard, icon: "dashboard" }] },
    {
      title: m.nav.sectionData,
      items: [
        { href: "/quick-entry", label: m.nav.quickEntry, icon: "quickEntry" },
        { href: "/colors", label: m.nav.colors, icon: "colors" },
        { href: "/pigments", label: m.nav.pigments, icon: "pigments" },
        { href: "/formulations", label: m.nav.formulations, icon: "formulations" },
      ],
    },
    {
      title: m.nav.sectionLab,
      items: [
        { href: "/matching", label: m.nav.matching, icon: "matching" },
        { href: "/assistant", label: m.nav.assistant, icon: "assistant" },
        { href: "/trials", label: m.nav.trials, icon: "trials" },
      ],
    },
    {
      title: m.nav.sectionSystem,
      items: [
        { href: "/reports", label: m.nav.reports, icon: "reports" },
        { href: "/settings", label: m.nav.settings, icon: "settings" },
      ],
    },
  ];
}
