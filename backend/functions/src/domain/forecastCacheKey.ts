import type { ForecastLocation } from "../data/forecastLocations";

export const buildForecastCacheKey = (location: ForecastLocation) =>
  `weather-grid:${location.gridpoints.office}:${location.gridpoints.x},${location.gridpoints.y}`;
