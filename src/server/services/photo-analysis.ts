import "server-only";
import sharp from "sharp";
import {
  estimateRegionColor,
  IMAGE_COLOR_ENGINE_VERSION,
  WARNING_LABELS_TR,
  type ReferenceMode,
  type Roi,
} from "@/modules/image-color";
import { HttpError, type CurrentUser } from "@/server/auth/dal";
import { readMedia } from "./media";

export interface PhotoAnalysisInput {
  mediaAssetId: string;
  sampleRoi: Roi;
  reference: ReferenceMode;
}

/**
 * Decodes the stored photo (EXIF orientation applied, embedded ICC profile –
 * e.g. Display P3 – converted to sRGB by libvips) and runs the pure estimator.
 */
export async function analyzePhoto(user: CurrentUser, input: PhotoAnalysisInput) {
  const { body } = await readMedia(user, input.mediaAssetId);
  const { data, info } = await sharp(body).rotate().toColourspace("srgb").removeAlpha().raw().toBuffer({ resolveWithObject: true });
  try {
    const estimate = estimateRegionColor(
      { data: new Uint8Array(data.buffer, data.byteOffset, data.byteLength), width: info.width, height: info.height, channels: info.channels },
      input.sampleRoi,
      { reference: input.reference },
    );
    return {
      ...estimate,
      warningMessages: estimate.warnings.map((w) => WARNING_LABELS_TR[w]),
      dataKind: "image_estimate" as const,
      disclaimer:
        "Fotoğraftan elde edilen görsel tahmindir; spektrofotometre ölçümü değildir. Yalnızca aynı çekim düzeninde çekilmiş fotoğraflarla karşılaştırılmalıdır.",
      engine: { name: "image-color", version: IMAGE_COLOR_ENGINE_VERSION },
    };
  } catch (err) {
    if (err instanceof Error) throw new HttpError(422, "analysis_failed", err.message);
    throw err;
  }
}
