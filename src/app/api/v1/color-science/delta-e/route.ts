import { NextResponse } from "next/server";
import { z } from "zod";
import { COLOR_SCIENCE_ENGINE_VERSION, deltaE2000Breakdown, deltaE76, describeDeltaE00 } from "@/modules/color-science";
import { requireApiUser } from "@/server/auth/dal";
import { parseJson, route } from "@/server/http/handler";

const LabSchema = z.object({
  L: z.number().min(0).max(100),
  a: z.number().min(-200).max(200),
  b: z.number().min(-200).max(200),
});

const Body = z.object({
  reference: LabSchema,
  sample: LabSchema,
  weights: z
    .object({ kL: z.number().positive(), kC: z.number().positive(), kH: z.number().positive() })
    .partial()
    .optional(),
});

/**
 * Deterministic colour-difference calculation. Independent of the AI layer and
 * callable by ERP/external systems.
 */
export const POST = route(async (req) => {
  await requireApiUser("data:read");
  const { reference, sample, weights } = await parseJson(req, Body);
  const de = deltaE2000Breakdown(reference, sample, weights);
  return NextResponse.json({
    data: {
      deltaE00: de.dE,
      components: { dL: de.dL, dC: de.dC, dH: de.dH },
      deltaE76: deltaE76(reference, sample),
      interpretation: describeDeltaE00(de.dE),
      engine: { name: "color-science", version: COLOR_SCIENCE_ENGINE_VERSION },
      dataKind: "mathematical_calculation",
    },
  });
});
