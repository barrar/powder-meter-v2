import { logger } from "firebase-functions";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { forecastLocations } from "../data/forecastLocations";
import { refreshForecastCache } from "../domain/refreshForecastCache";

const REQUEST_SPACING_MS = 5000;

const delay = (ms: number) =>
  new Promise<void>((resolve) => setTimeout(resolve, ms));

export const refreshAllForecastCaches = onSchedule(
  {
    schedule: "every 2 hours",
    region: process.env.POWDER_METER_REGION ?? "us-central1",
    retryCount: 2,
    timeoutSeconds: 540,
    memory: "512MiB",
  },
  async () => {
    const runStartedAt = Date.now();
    let refreshedCount = 0;
    const failures: Array<{ locationId: string; error: string }> = [];

    logger.info("All resort forecast cache refresh started", {
      locationCount: forecastLocations.length,
      requestSpacingMs: REQUEST_SPACING_MS,
    });

    for (let index = 0; index < forecastLocations.length; index += 1) {
      const location = forecastLocations[index];
      const position = index + 1;

      logger.info("Forecast cache refresh location started", {
        locationId: location.id,
        position,
        locationCount: forecastLocations.length,
      });

      try {
        await refreshForecastCache(location.id);
        refreshedCount += 1;
        logger.info("Forecast cache refresh location finished", {
          locationId: location.id,
          position,
          locationCount: forecastLocations.length,
        });
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        failures.push({ locationId: location.id, error: message });
        logger.error("Forecast cache refresh location failed", {
          locationId: location.id,
          position,
          locationCount: forecastLocations.length,
          error: message,
        });
      }

      if (index < forecastLocations.length - 1) {
        await delay(REQUEST_SPACING_MS);
      }
    }

    logger.info("All resort forecast cache refresh finished", {
      elapsedMs: Date.now() - runStartedAt,
      locationCount: forecastLocations.length,
      refreshedCount,
      failedCount: failures.length,
      requestSpacingMs: REQUEST_SPACING_MS,
    });

    if (failures.length > 0) {
      throw new Error(
        `Failed refreshing ${failures.length} forecast cache entries.`,
      );
    }
  },
);
