"use client";

import { useRef, useState } from "react";
import { cn } from "@/lib/utils";

export interface Roi {
  x: number;
  y: number;
  w: number;
  h: number;
}

type Mode = "sample" | "reference";

/**
 * Draw rectangles on a photo: the sample area (flat, glare-free part of the
 * card / customer sample) and optionally a neutral reference card area.
 * Coordinates are normalised to the displayed (EXIF-oriented) image.
 */
export function RoiPicker({
  src,
  sample,
  reference,
  mode,
  onChange,
}: {
  src: string;
  sample: Roi | null;
  reference: Roi | null;
  mode: Mode;
  onChange: (mode: Mode, roi: Roi) => void;
}) {
  const box = useRef<HTMLDivElement>(null);
  const [drag, setDrag] = useState<{ x0: number; y0: number; x1: number; y1: number } | null>(null);

  const pos = (e: React.PointerEvent) => {
    const r = box.current!.getBoundingClientRect();
    return {
      x: Math.min(1, Math.max(0, (e.clientX - r.left) / r.width)),
      y: Math.min(1, Math.max(0, (e.clientY - r.top) / r.height)),
    };
  };
  const toRoi = (d: { x0: number; y0: number; x1: number; y1: number }): Roi => ({
    x: Math.min(d.x0, d.x1),
    y: Math.min(d.y0, d.y1),
    w: Math.abs(d.x1 - d.x0),
    h: Math.abs(d.y1 - d.y0),
  });

  const live = drag ? toRoi(drag) : null;
  const shown = {
    sample: mode === "sample" && live ? live : sample,
    reference: mode === "reference" && live ? live : reference,
  };

  return (
    <div
      ref={box}
      className="relative w-full touch-none select-none overflow-hidden rounded-md border bg-muted"
      onPointerDown={(e) => {
        (e.target as Element).setPointerCapture?.(e.pointerId);
        const p = pos(e);
        setDrag({ x0: p.x, y0: p.y, x1: p.x, y1: p.y });
      }}
      onPointerMove={(e) => {
        if (!drag) return;
        const p = pos(e);
        setDrag({ ...drag, x1: p.x, y1: p.y });
      }}
      onPointerUp={() => {
        if (drag) {
          const roi = toRoi(drag);
          if (roi.w > 0.01 && roi.h > 0.01) onChange(mode, roi);
        }
        setDrag(null);
      }}
      style={{ cursor: "crosshair" }}
    >
      {/* eslint-disable-next-line @next/next/no-img-element -- private authenticated image, natural size needed */}
      <img src={src} alt="Analiz edilecek fotoğraf" className="block h-auto w-full" draggable={false} />
      {shown.sample && <RoiBox roi={shown.sample} className="border-emerald-400 bg-emerald-400/15" label="Numune" />}
      {shown.reference && <RoiBox roi={shown.reference} className="border-sky-400 bg-sky-400/15" label="Referans" />}
    </div>
  );
}

function RoiBox({ roi, className, label }: { roi: Roi; className: string; label: string }) {
  return (
    <div
      className={cn("pointer-events-none absolute border-2", className)}
      style={{ left: `${roi.x * 100}%`, top: `${roi.y * 100}%`, width: `${roi.w * 100}%`, height: `${roi.h * 100}%` }}
    >
      <span className="absolute -top-5 left-0 rounded bg-black/70 px-1 text-[10px] text-white">{label}</span>
    </div>
  );
}
