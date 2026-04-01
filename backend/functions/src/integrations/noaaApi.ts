import type { ForecastLocation } from "../data/forecastLocations";
import type { NOAAGridpointResponse } from "../domain/noaaGridpointTypes";
import { ApiHttpError } from "../utils/httpErrors";

const NOAA_USER_AGENT = process.env.NOAA_USER_AGENT ?? "(powdermeter.com, contact@powdermeter.com)";

export type NOAAGridpointFetchResult = {
  data: NOAAGridpointResponse;
  expiresAtMs: number | null;
};

const parseExpiresHeader = (expiresHeader: string | null): number | null => {
  if (!expiresHeader) return null;

  const parsed = Date.parse(expiresHeader);
  if (Number.isNaN(parsed)) return null;
  return parsed;
};

export const fetchGridpointData = async (location: ForecastLocation): Promise<NOAAGridpointFetchResult> => {
  const url = `https://api.weather.gov/gridpoints/${location.gridpoints.office}/${location.gridpoints.x},${location.gridpoints.y}`;

  let response: Response;
  try {
    response = await fetch(url, {
      headers: {
        "user-agent": NOAA_USER_AGENT,
      },
      cache: "no-store",
    });
  } catch (error) {
    throw new ApiHttpError(502, "INTERNAL", "Failed to reach NOAA weather service.", {
      locationId: location.id,
      cause: error instanceof Error ? error.message : String(error),
    });
  }

  if (!response.ok) {
    throw new ApiHttpError(502, "INTERNAL", `NOAA responded with ${response.status}.`, {
      locationId: location.id,
      status: response.status,
      statusText: response.statusText,
    });
  }

  return {
    data: (await response.json()) as NOAAGridpointResponse,
    expiresAtMs: parseExpiresHeader(response.headers.get("expires")),
  };
};
