import "server-only";
import { createHmac, timingSafeEqual } from "node:crypto";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import { GetObjectCommand, PutObjectCommand, S3Client } from "@aws-sdk/client-s3";
import { getSignedUrl } from "@aws-sdk/s3-request-presigner";
import { env, isStorageConfigured } from "@/lib/env";

export interface UploadTarget {
  method: "PUT";
  url: string;
  headers: Record<string, string>;
}

export interface StorageDriver {
  readonly name: "s3" | "local";
  createUploadTarget(key: string, mimeType: string): Promise<UploadTarget>;
  getObject(key: string): Promise<Buffer>;
  putObject(key: string, body: Buffer, mimeType: string): Promise<void>;
}

const UPLOAD_TTL_SECONDS = 15 * 60;

/** Production driver: browser uploads directly to the bucket with a presigned PUT (no body-size limits on our API). */
class S3Driver implements StorageDriver {
  readonly name = "s3" as const;
  private client: S3Client;
  private bucket: string;

  constructor() {
    const e = env();
    this.bucket = e.S3_BUCKET!;
    this.client = new S3Client({
      region: e.S3_REGION || "auto",
      endpoint: e.S3_ENDPOINT,
      forcePathStyle: e.S3_FORCE_PATH_STYLE === "true",
      credentials: { accessKeyId: e.S3_ACCESS_KEY_ID!, secretAccessKey: e.S3_SECRET_ACCESS_KEY! },
    });
  }

  async createUploadTarget(key: string, mimeType: string): Promise<UploadTarget> {
    const url = await getSignedUrl(
      this.client,
      new PutObjectCommand({ Bucket: this.bucket, Key: key, ContentType: mimeType }),
      { expiresIn: UPLOAD_TTL_SECONDS },
    );
    return { method: "PUT", url, headers: { "Content-Type": mimeType } };
  }

  async getObject(key: string): Promise<Buffer> {
    const res = await this.client.send(new GetObjectCommand({ Bucket: this.bucket, Key: key }));
    if (!res.Body) throw new Error("Empty object");
    return Buffer.from(await res.Body.transformToByteArray());
  }

  async putObject(key: string, body: Buffer, mimeType: string) {
    await this.client.send(new PutObjectCommand({ Bucket: this.bucket, Key: key, Body: body, ContentType: mimeType }));
  }
}

/** Development driver: files on local disk, uploads through a short-lived HMAC-signed URL. */
class LocalDriver implements StorageDriver {
  readonly name = "local" as const;
  private root = path.resolve(env().STORAGE_LOCAL_DIR);

  private resolve(key: string) {
    const full = path.resolve(this.root, key);
    if (!full.startsWith(this.root + path.sep)) throw new Error("Invalid storage key");
    return full;
  }

  async createUploadTarget(key: string, mimeType: string): Promise<UploadTarget> {
    const exp = Math.floor(Date.now() / 1000) + UPLOAD_TTL_SECONDS;
    const sig = signLocalUpload(key, exp);
    const qs = new URLSearchParams({ key, exp: String(exp), sig });
    return { method: "PUT", url: `/api/v1/media/local-upload?${qs}`, headers: { "Content-Type": mimeType } };
  }

  async getObject(key: string) {
    return readFile(this.resolve(key));
  }

  async putObject(key: string, body: Buffer) {
    const full = this.resolve(key);
    await mkdir(path.dirname(full), { recursive: true });
    await writeFile(full, body);
  }
}

export function signLocalUpload(key: string, exp: number): string {
  return createHmac("sha256", env().SESSION_SECRET).update(`upload:${key}:${exp}`).digest("hex");
}

export function verifyLocalUpload(key: string, exp: number, sig: string): boolean {
  if (!Number.isFinite(exp) || exp < Date.now() / 1000) return false;
  const expected = Buffer.from(signLocalUpload(key, exp));
  const given = Buffer.from(sig);
  return expected.length === given.length && timingSafeEqual(expected, given);
}

let driver: StorageDriver | null = null;

export class StorageNotConfiguredError extends Error {}

export function storage(): StorageDriver {
  if (!driver) {
    const choice = env().STORAGE_DRIVER;
    if (choice === "s3" || (!choice && isStorageConfigured())) driver = new S3Driver();
    // Local disk is never chosen implicitly in production (serverless disks are ephemeral).
    else if (choice === "local" || env().NODE_ENV !== "production") driver = new LocalDriver();
    else throw new StorageNotConfiguredError("Dosya depolama yapılandırılmamış (S3_* ortam değişkenleri).");
  }
  return driver;
}
