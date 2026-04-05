import { logger } from "firebase-functions";
import { adminRtdb } from "../utils/firebase";
import type { ForecastPoint } from "../domain/forecastTypes";

const DEFAULT_CACHE_TTL_SECONDS = 4 * 60 * 60;
const CACHE_COLLECTION = "system/noaaCache/entries";
const PUBLIC_FORECAST_COLLECTION = "public/v1/forecastByLocation";

type CachedPayload = {
  data: unknown;
  cachedAtMs: number;
  expiresAtMs?: number | null;
};

type PublicForecastPayload = {
  locationId: string;
  generatedAt: string;
  forecast: ForecastPoint[];
};

export type CacheReadOptions = {
  allowStale?: boolean;
  maxAgeSeconds?: number;
};

export type CacheReadResult<T> = {
  data: T;
  cachedAtMs: number;
  expiresAtMs: number | null;
  ageMs: number;
  isStale: boolean;
};

export type CacheWriteOptions = {
  expiresAtMs?: number | null;
};

const toDocId = (key: string) => key.replace(/[^A-Za-z0-9_-]/g, "_");

export const readCache = async <T>(
  key: string,
  options: CacheReadOptions = {},
): Promise<CacheReadResult<T> | null> => {
  const { allowStale = false, maxAgeSeconds = DEFAULT_CACHE_TTL_SECONDS } = options;

  try {
    const docId = toDocId(key);
    const snapshot = await adminRtdb.ref(`${CACHE_COLLECTION}/${docId}`).get();
    if (!snapshot.exists()) return null;

    const parsed = snapshot.val() as CachedPayload | null;
    if (!parsed || parsed.cachedAtMs == null) return null;

    const expiresAtMs =
      typeof parsed.expiresAtMs === "number" && Number.isFinite(parsed.expiresAtMs) ? parsed.expiresAtMs : null;
    const nowMs = Date.now();
    const ageMs = nowMs - parsed.cachedAtMs;
    const isStale = expiresAtMs != null ? nowMs >= expiresAtMs : ageMs >= maxAgeSeconds * 1000;
    if (isStale && !allowStale) return null;

    return {
      data: parsed.data as T,
      cachedAtMs: parsed.cachedAtMs,
      expiresAtMs,
      ageMs,
      isStale,
    };
  } catch (error) {
    logger.warn("RTDB cache read failed", { key, error });
    return null;
  }
};

export const writeCache = async (key: string, data: unknown, options: CacheWriteOptions = {}) => {
  try {
    const docId = toDocId(key);
    const payload: CachedPayload = {
      data,
      cachedAtMs: Date.now(),
      expiresAtMs: options.expiresAtMs ?? null,
    };
    await adminRtdb.ref(`${CACHE_COLLECTION}/${docId}`).set(payload);
  } catch (error) {
    logger.warn("RTDB cache write failed", { key, error });
  }
};

export const writePublicForecastSnapshot = async (payload: PublicForecastPayload) => {
  await adminRtdb.ref(`${PUBLIC_FORECAST_COLLECTION}/${payload.locationId}`).set(payload);
};
