import type { ForecastLocationId } from "../data/forecastLocations";
import { getForecastLocation } from "../data/forecastLocations";
import { fetchGridpointData } from "../integrations/noaaApi";
import { writeCache, writePublicForecastSnapshot } from "../integrations/rtdbCache";
import { buildForecastCacheKey } from "./forecastCacheKey";
import { getForecastFromCache } from "./getForecast";

export const refreshForecastCache = async (locationId: ForecastLocationId) => {
  const location = getForecastLocation(locationId);
  const { data, expiresAtMs } = await fetchGridpointData(location);
  const cacheKey = buildForecastCacheKey(location);
  await writeCache(cacheKey, data, { expiresAtMs });

  const cachedForecast = await getForecastFromCache(location.id, { allowStale: true });
  if (!cachedForecast) {
    throw new Error(`Forecast cache unavailable after refresh for location ${location.id}.`);
  }

  await writePublicForecastSnapshot({
    locationId: location.id,
    generatedAt: new Date().toISOString(),
    forecast: cachedForecast.forecast,
  });

  return { locationId: location.id, expiresAtMs };
};
