import { api } from "@/lib/api-client";

const ALLOWED = ["image/jpeg", "image/png", "image/webp"];

/** Uploads an image file: request target → PUT bytes → register. Returns the media asset id. */
export async function uploadPhoto(file: File, captureMetadata?: Record<string, unknown>): Promise<string> {
  if (/heic|heif/i.test(file.type) || /\.(heic|heif)$/i.test(file.name)) {
    throw new Error("HEIC formatı desteklenmiyor. iPhone'da Ayarlar › Kamera › Formatlar › “En Uyumlu” seçin.");
  }
  if (!ALLOWED.includes(file.type)) throw new Error("Yalnızca JPEG, PNG veya WebP yüklenebilir.");
  const { storageKey, upload } = await api<{ storageKey: string; upload: { url: string; method: string; headers: Record<string, string> } }>(
    "/api/v1/media/uploads",
    { body: { fileName: file.name, mimeType: file.type, sizeBytes: file.size } },
  );
  const put = await fetch(upload.url, { method: upload.method, headers: upload.headers, body: file });
  if (!put.ok) throw new Error("Dosya yüklenemedi.");
  const asset = await api<{ id: string }>("/api/v1/media", {
    body: {
      storageKey,
      originalFileName: file.name,
      captureMetadata: { ...captureMetadata, lastModified: new Date(file.lastModified).toISOString() },
    },
  });
  return asset.id;
}
