"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";

export function AiTestButton() {
  const [state, setState] = useState<{ pending: boolean; msg?: string; error?: boolean }>({ pending: false });
  return (
    <div className="flex flex-col gap-2 border-t pt-3">
      <Button
        variant="outline"
        size="sm"
        className="self-start"
        disabled={state.pending}
        onClick={async () => {
          setState({ pending: true });
          const res = await fetch("/api/v1/ai/test", { method: "POST" });
          const body = await res.json().catch(() => null);
          if (res.ok) setState({ pending: false, msg: `${body.data.model}: ${body.data.reply}` });
          else setState({ pending: false, error: true, msg: body?.error?.message ?? "AI testi başarısız." });
        }}
      >
        {state.pending ? "Test ediliyor…" : "AI bağlantısını test et"}
      </Button>
      {state.msg && <p className={state.error ? "text-sm text-destructive" : "text-sm text-success"}>{state.msg}</p>}
    </div>
  );
}
