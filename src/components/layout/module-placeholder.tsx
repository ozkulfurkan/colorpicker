import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { PageHeader } from "./page-header";

/**
 * Honest placeholder for modules scheduled in later phases. Shows what will be
 * built – never fake data.
 */
export function ModulePlaceholder({
  title,
  subtitle,
  phase,
  features,
}: {
  title: string;
  subtitle: string;
  phase: string;
  features: string[];
}) {
  return (
    <>
      <PageHeader title={title} subtitle={subtitle} />
      <Card className="max-w-3xl">
        <CardHeader>
          <div className="flex items-center gap-2">
            <CardTitle>Planlanan özellikler</CardTitle>
            <Badge variant="muted">{phase}</Badge>
          </div>
          <CardDescription>Bu modül {phase} kapsamında geliştirilecek. Şu an gösterilecek veri yok.</CardDescription>
        </CardHeader>
        <CardContent>
          <ul className="grid gap-2 text-sm sm:grid-cols-2">
            {features.map((f) => (
              <li key={f} className="flex items-start gap-2">
                <span className="mt-1.5 size-1.5 shrink-0 rounded-full bg-primary/60" />
                {f}
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </>
  );
}
