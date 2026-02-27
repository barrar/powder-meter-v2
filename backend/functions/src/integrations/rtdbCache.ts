import { getAdminRtdb } from "../utils/firebase";

const CACHE_TTL_SECONDS = 4 * 60 * 60;
const CACHE_COLLECTION = "system/noaaCache/entries";

type CachedPayload = {
  data: unknown;
  cachedAtMs: number;
};

const toDocId = (key: string) => key.replace(/[^A-Za-z0-9_-]/g, "_");

export const readCache = async <T>(key: string): Promise<T | null> => {
  try {
    const docId = toDocId(key);
    const snapshot = await getAdminRtdb().ref(`${CACHE_COLLECTION}/${docId}`).get();
    if (!snapshot.exists()) return null;

    const parsed = snapshot.val() as CachedPayload | null;
    if (!parsed || parsed.cachedAtMs == null) return null;

    const ageSeconds = (Date.now() - parsed.cachedAtMs) / 1000;
    if (ageSeconds >= CACHE_TTL_SECONDS) return null;

    return parsed.data as T;
  } catch (error) {
    console.warn("RTDB cache read failed", { key, error });
    return null;
  }
};

export const writeCache = async (key: string, data: unknown) => {
  try {
    const docId = toDocId(key);
    const payload: CachedPayload = {
      data,
      cachedAtMs: Date.now(),
    };
    await getAdminRtdb().ref(`${CACHE_COLLECTION}/${docId}`).set(payload);
  } catch (error) {
    console.warn("RTDB cache write failed", { key, error });
  }
};
