import type { Metadata } from "next";
import { Beaker, FlaskConical, Inbox, Palette, ScrollText, ShieldCheck } from "lucide-react";
import { requireUser } from "@/server/auth/dal";
import { getDashboardSummary } from "@/server/services/dashboard";
import { fmt, getMessages } from "@/i18n";
import { PageHeader } from "@/components/layout/page-header";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { formatDateTime, formatNumber } from "@/lib/utils";

export const metadata: Metadata = { title: "Gösterge Paneli" };

export default async function DashboardPage() {
  const user = await requireUser();
  const m = getMessages(user.locale);
  const s = await getDashboardSummary(user.companyId);
  const isEmpty = s.colors + s.pigments + s.formulations === 0;

  const stats = [
    { label: m.dashboard.totalColors, value: s.colors, icon: Palette },
    { label: m.dashboard.totalPigments, value: s.pigments, icon: Beaker },
    { label: m.dashboard.totalFormulations, value: s.formulations, icon: ScrollText },
    { label: m.dashboard.totalRequests, value: s.colorRequests, icon: Inbox },
    { label: m.dashboard.pendingTrials, value: s.pendingTrials, icon: FlaskConical },
    { label: m.dashboard.approvedFormulations, value: s.approvedFormulationVersions, icon: ShieldCheck },
  ];

  return (
    <>
      <PageHeader title={m.dashboard.title} subtitle={m.dashboard.subtitle} />

      {s.demoRecords > 0 && (
        <div className="mb-4 rounded-md border border-warning/30 bg-warning/10 px-4 py-2 text-sm text-warning">
          {fmt(m.dashboard.demoWarning, { n: s.demoRecords })}
        </div>
      )}

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3 2xl:grid-cols-6">
        {stats.map(({ label, value, icon: Icon }) => (
          <Card key={label}>
            <CardContent className="flex items-center justify-between p-5">
              <div>
                <div className="text-xs font-medium text-muted-foreground">{label}</div>
                <div className="mt-1 text-2xl font-semibold">{formatNumber(value)}</div>
              </div>
              <div className="rounded-md bg-accent p-2 text-accent-foreground">
                <Icon className="size-5" />
              </div>
            </CardContent>
          </Card>
        ))}
      </div>

      <div className="mt-6 grid gap-4 lg:grid-cols-3">
        {isEmpty && (
          <Card className="lg:col-span-2">
            <CardHeader>
              <CardTitle>{m.dashboard.emptyTitle}</CardTitle>
            </CardHeader>
            <CardContent className="text-sm text-muted-foreground">{m.dashboard.emptyBody}</CardContent>
          </Card>
        )}
        <Card className={isEmpty ? "" : "lg:col-span-3"}>
          <CardHeader>
            <CardTitle>{m.dashboard.recentActivity}</CardTitle>
          </CardHeader>
          <CardContent>
            {s.recentActivity.length === 0 ? (
              <p className="text-sm text-muted-foreground">{m.dashboard.noActivity}</p>
            ) : (
              <ul className="divide-y text-sm">
                {s.recentActivity.map((a) => (
                  <li key={a.id} className="flex items-center justify-between gap-3 py-2">
                    <span>
                      {m.activity[a.action] ?? a.action}
                      {a.userName && <span className="text-muted-foreground"> · {a.userName}</span>}
                    </span>
                    <span className="shrink-0 text-xs text-muted-foreground">{formatDateTime(a.createdAt)}</span>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>
      </div>
    </>
  );
}
