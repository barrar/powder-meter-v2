import { logger } from "firebase-functions";
import { onSchedule } from "firebase-functions/v2/scheduler";
import type { ForecastLocationId } from "../data/forecastLocations";
import { forecastLocations } from "../data/forecastLocations";
import { buildForecastCacheKey } from "../domain/forecastCacheKey";
import { refreshForecastCache } from "../domain/refreshForecastCache";
import { readCache } from "../integrations/rtdbCache";

const REQUEST_SPACING_MS = 10_000;
const FAILED_REQUEST_RETRY_DELAY_MS = 30_000;
const MAX_API_REQUESTS_PER_RUN = 20;
const REFRESH_LOOKAHEAD_MS = 60 * 60 * 1000;

const delay = (ms: number) =>
  new Promise<void>((resolve) => setTimeout(resolve, ms));

type RefreshCandidateReason = "missingCache" | "missingExpiresHeader" | "expiresWithinHour";

type RefreshCandidate = {
  locationId: ForecastLocationId;
  reason: RefreshCandidateReason;
  cachedAtMs: number | null;
  expiresAtMs: number | null;
};

const getRefreshCandidates = async (refreshWindowEndsAtMs: number): Promise<RefreshCandidate[]> => {
  const candidates = await Promise.all(
    forecastLocations.map(async (location): Promise<RefreshCandidate | null> => {
      const cache = await readCache(buildForecastCacheKey(location), { allowStale: true });
      if (!cache) {
        return {
          locationId: location.id,
          reason: "missingCache",
          cachedAtMs: null,
          expiresAtMs: null,
        };
      }
      if (cache.expiresAtMs == null) {
        return {
          locationId: location.id,
          reason: "missingExpiresHeader",
          cachedAtMs: cache.cachedAtMs,
          expiresAtMs: null,
        };
      }
      if (cache.expiresAtMs <= refreshWindowEndsAtMs) {
        return {
          locationId: location.id,
          reason: "expiresWithinHour",
          cachedAtMs: cache.cachedAtMs,
          expiresAtMs: cache.expiresAtMs,
        };
      }
      return null;
    }),
  );

  return candidates
    .filter((candidate): candidate is RefreshCandidate => candidate != null)
    .sort((left, right) => {
      const leftCachedAt = left.cachedAtMs ?? Number.NEGATIVE_INFINITY;
      const rightCachedAt = right.cachedAtMs ?? Number.NEGATIVE_INFINITY;
      if (leftCachedAt !== rightCachedAt) {
        return leftCachedAt - rightCachedAt;
      }

      const leftExpiry = left.expiresAtMs ?? Number.NEGATIVE_INFINITY;
      const rightExpiry = right.expiresAtMs ?? Number.NEGATIVE_INFINITY;
      if (leftExpiry !== rightExpiry) {
        return leftExpiry - rightExpiry;
      }
      return left.locationId.localeCompare(right.locationId);
    });
};

export const refreshAllForecastCaches = onSchedule(
  {
    schedule: "every 60 minutes",
    region: process.env.POWDER_METER_REGION ?? "us-central1",
    retryCount: 0,
    timeoutSeconds: 540,
    memory: "512MiB",
  },
  async () => {
    const runStartedAt = Date.now();
    const refreshWindowEndsAtMs = runStartedAt + REFRESH_LOOKAHEAD_MS;
    const refreshCandidates = await getRefreshCandidates(refreshWindowEndsAtMs);

    let refreshedCount = 0;
    let requestCount = 0;
    let skippedDueToRequestLimit = 0;
    let lastRequestFinishedAtMs: number | null = null;
    const failures: Array<{ locationId: string; attemptCount: number; error: string }> = [];

    logger.info("All resort forecast cache refresh started", {
      locationCount: forecastLocations.length,
      refreshCandidateCount: refreshCandidates.length,
      refreshLookaheadMs: REFRESH_LOOKAHEAD_MS,
      requestSpacingMs: REQUEST_SPACING_MS,
      failedRequestRetryDelayMs: FAILED_REQUEST_RETRY_DELAY_MS,
      maxApiRequestsPerRun: MAX_API_REQUESTS_PER_RUN,
    });

    const runRefreshAttempt = async (
      candidate: RefreshCandidate,
      attempt: number,
      delayAfterPreviousRequestMs: number,
    ) => {
      if (lastRequestFinishedAtMs != null) {
        const elapsedMs = Date.now() - lastRequestFinishedAtMs;
        if (elapsedMs < delayAfterPreviousRequestMs) {
          await delay(delayAfterPreviousRequestMs - elapsedMs);
        }
      }

      requestCount += 1;

      logger.info("Forecast cache refresh API request started", {
        locationId: candidate.locationId,
        reason: candidate.reason,
        cachedAtMs: candidate.cachedAtMs,
        expiresAtMs: candidate.expiresAtMs,
        attempt,
        requestCount,
        maxApiRequestsPerRun: MAX_API_REQUESTS_PER_RUN,
      });

      try {
        await refreshForecastCache(candidate.locationId);
        logger.info("Forecast cache refresh API request finished", {
          locationId: candidate.locationId,
          reason: candidate.reason,
          cachedAtMs: candidate.cachedAtMs,
          expiresAtMs: candidate.expiresAtMs,
          attempt,
          requestCount,
          maxApiRequestsPerRun: MAX_API_REQUESTS_PER_RUN,
        });
        return { success: true as const };
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        logger.error("Forecast cache refresh API request failed", {
          locationId: candidate.locationId,
          reason: candidate.reason,
          cachedAtMs: candidate.cachedAtMs,
          expiresAtMs: candidate.expiresAtMs,
          attempt,
          requestCount,
          maxApiRequestsPerRun: MAX_API_REQUESTS_PER_RUN,
          error: message,
        });
        return { success: false as const, error: message };
      } finally {
        lastRequestFinishedAtMs = Date.now();
      }
    };

    for (const candidate of refreshCandidates) {
      if (requestCount >= MAX_API_REQUESTS_PER_RUN) {
        skippedDueToRequestLimit += 1;
        continue;
      }

      const firstAttempt = await runRefreshAttempt(candidate, 1, REQUEST_SPACING_MS);
      if (firstAttempt.success) {
        refreshedCount += 1;
        continue;
      }

      if (requestCount >= MAX_API_REQUESTS_PER_RUN) {
        failures.push({
          locationId: candidate.locationId,
          attemptCount: 1,
          error: firstAttempt.error,
        });
        continue;
      }

      const retryAttempt = await runRefreshAttempt(candidate, 2, FAILED_REQUEST_RETRY_DELAY_MS);
      if (retryAttempt.success) {
        refreshedCount += 1;
        continue;
      }

      failures.push({
        locationId: candidate.locationId,
        attemptCount: 2,
        error: retryAttempt.error,
      });
    }

    if (refreshCandidates.length > 0 && requestCount >= MAX_API_REQUESTS_PER_RUN) {
      logger.info("Forecast cache refresh request limit reached", {
        refreshCandidateCount: refreshCandidates.length,
        requestCount,
        maxApiRequestsPerRun: MAX_API_REQUESTS_PER_RUN,
        skippedDueToRequestLimit,
      });
    }

    logger.info("All resort forecast cache refresh finished", {
      elapsedMs: Date.now() - runStartedAt,
      locationCount: forecastLocations.length,
      refreshCandidateCount: refreshCandidates.length,
      requestSpacingMs: REQUEST_SPACING_MS,
      failedRequestRetryDelayMs: FAILED_REQUEST_RETRY_DELAY_MS,
      maxApiRequestsPerRun: MAX_API_REQUESTS_PER_RUN,
      requestCount,
      refreshedCount,
      skippedDueToRequestLimit,
      failedCount: failures.length,
    });

    if (failures.length > 0) {
      throw new Error(
        `Failed refreshing ${failures.length} forecast cache entries after retries.`,
      );
    }
  },
);
