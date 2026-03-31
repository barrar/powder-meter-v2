import { logger } from "firebase-functions";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { refreshForecastCache } from "../domain/getForecast";

const MT_BACHELOR_LOCATION_ID = "bachelor";

export const refreshMtBachelorForecastCache = onSchedule(
  {
    schedule: "every 4 hours",
    region: process.env.POWDER_METER_REGION ?? "us-central1",
    retryCount: 2,
    timeoutSeconds: 540,
    memory: "1GiB",
  },
  async () => {
    const runStartedAt = Date.now();
    logger.info("Mt. Bachelor forecast cache refresh started");

    await refreshForecastCache(MT_BACHELOR_LOCATION_ID);

    logger.info("Mt. Bachelor forecast cache refresh finished", {
      elapsedMs: Date.now() - runStartedAt,
      locationId: MT_BACHELOR_LOCATION_ID,
    });
  },
);
