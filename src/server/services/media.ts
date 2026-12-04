import "server-only";
import { createHash, randomUUID } from "node:crypto";
import sharp from "sharp";
import { and, eq } from "drizzle-orm";
import { db, schema } from "@/server/db/client";
import { HttpError, type CurrentUser } from "@/server/auth/dal";
import { audit } from "@/server/audit/audit";
import { storage } from "@/server/storage/storage";

export const IMAGE_MIME_TYPES: Record<string, { ext: string; sharpFormat: string }> = {
  "image/jpeg": { ext: "jpg", sharpFormat: "jpeg" },
  "image/png": { ext: "png", sharpFormat: "png" },
  "image/webp": { ext: "webp", sharpFormat: "webp" },
};
export const MAX_UPLOAD_BYTES = 30 * 1024 * 1024;

export const HEIC_HINT =
  "HEIC/HEIF formatı desteklenmiyor. iPhone'da Ayarlar › Kamera › Formatlar › “En Uyumlu” seçeneğini seçin veya fotoğrafı JPEG olarak gönderin.";

export async function createUpload(user: CurrentUser, input: { fileName: string; mimeType: string; sizeBytes: number }) {
  if (/heic|heif/i.test(input.mimeType) || /\.(heic|heif)$/i.test(input.fileName)) {
    throw new HttpError(415, "unsupported_media_type", HEIC_HINT);
  }
  const type = IMAGE_MIME_TYPES[input.mimeType];
  if (!type) throw new HttpError(415, "unsupported_media_type", "Yalnızca JPEG, PNG veya WebP fotoğraf yüklenebilir.");
  if (input.sizeBytes <= 0 || input.sizeBytes > MAX_UPLOAD_BYTES) {
    throw new HttpError(413, "file_too_large", "Dosya en fazla 30 MB olabilir.");
  }
  const now = new Date();
  const key = `${user.companyId}/uploads/${now.getUTCFullYear()}/${String(now.getUTCMonth() + 1).padStart(2, "0")}/${randomUUID()}.${type.ext}`;
  const target = await storage().createUploadTarget(key, input.mimeType);
  return { storageKey: key, upload: target };
}

/**
 * Registers an uploaded object after verifying it really is a decodable image
 * of the declared type. Content is hashed for traceability and de-duplication.
 */
export async function finalizeUpload(
  user: CurrentUser,
  input: { storageKey: string; originalFileName: string; captureMetadata?: Record<string, unknown> },
) {
  if (!input.storageKey.startsWith(`${user.companyId}/uploads/`)) {
    throw new HttpError(403, "forbidden", "Geçersiz dosya anahtarı.");
  }
  let buf: Buffer;
  try {
    buf = await storage().getObject(input.storageKey);
  } catch {
    throw new HttpError(404, "upload_not_found", "Yüklenen dosya bulunamadı. Lütfen tekrar yükleyin.");
  }
  if (buf.length > MAX_UPLOAD_BYTES) throw new HttpError(413, "file_too_large", "Dosya en fazla 30 MB olabilir.");

  let meta: Awaited<ReturnType<ReturnType<typeof sharp>["metadata"]>>;
  try {
    meta = await sharp(buf).metadata();
  } catch {
    throw new HttpError(415, "invalid_image", "Dosya geçerli bir görüntü değil.");
  }
  const mime = Object.entries(IMAGE_MIME_TYPES).find(([, v]) => v.sharpFormat === meta.format)?.[0];
  if (!mime) throw new HttpError(415, "unsupported_media_type", meta.format === "heif" ? HEIC_HINT : "Desteklenmeyen görüntü formatı.");

  const sha256 = createHash("sha256").update(buf).digest("hex");
  const [existing] = await db()
    .select({ id: schema.mediaAssets.id })
    .from(schema.mediaAssets)
    .where(and(eq(schema.mediaAssets.companyId, user.companyId), eq(schema.mediaAssets.sha256, sha256)))
    .limit(1);
  if (existing) return { id: existing.id, deduplicated: true };

  // EXIF orientation 5–8 swaps width/height when displayed.
  const rotated = (meta.orientation ?? 1) >= 5;
  const [asset] = await db()
    .insert(schema.mediaAssets)
    .values({
      companyId: user.companyId,
      storageKey: input.storageKey,
      originalFileName: input.originalFileName.slice(0, 255),
      mimeType: mime,
      sizeBytes: buf.length,
      sha256,
      widthPx: rotated ? meta.height : meta.width,
      heightPx: rotated ? meta.width : meta.height,
      captureMetadata: {
        ...(input.captureMetadata ?? {}),
        hasIccProfile: Boolean(meta.icc),
        exifOrientation: meta.orientation ?? null,
        colorSpace: meta.space ?? null,
      },
      uploadedById: user.id,
    })
    .returning({ id: schema.mediaAssets.id });
  await audit({ action: "media.upload", companyId: user.companyId, userId: user.id, entityType: "media_asset", entityId: asset.id });
  return { id: asset.id, deduplicated: false };
}

export async function getMediaAsset(user: CurrentUser, id: string) {
  const [asset] = await db()
    .select()
    .from(schema.mediaAssets)
    .where(and(eq(schema.mediaAssets.id, id), eq(schema.mediaAssets.companyId, user.companyId)))
    .limit(1);
  if (!asset) throw new HttpError(404, "not_found", "Dosya bulunamadı.");
  return asset;
}

export async function readMedia(user: CurrentUser, id: string) {
  const asset = await getMediaAsset(user, id);
  return { asset, body: await storage().getObject(asset.storageKey) };
}
