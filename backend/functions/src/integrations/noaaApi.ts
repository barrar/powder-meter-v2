import type { ForecastLocation } from "../data/forecastLocations";
import type { NOAAValue } from "../domain/forecastTypes";
import { ApiHttpError } from "../utils/httpErrors";

const NOAA_USER_AGENT = process.env.NOAA_USER_AGENT ?? "(powdermeter.com, contact@powdermeter.com)";

export type NOAAGridpointResponse = {
  properties?: {
    snowfallAmount?: { values?: NOAAValue[] };
    quantitativePrecipitation?: { values?: NOAAValue[] };
    probabilityOfPrecipitation?: { values?: NOAAValue[] };
    temperature?: { values?: NOAAValue[] };
    windSpeed?: { values?: NOAAValue[] };
    windGust?: { values?: NOAAValue[] };
    skyCover?: { values?: NOAAValue[] };
  };
};

export const fetchGridpointData = async (location: ForecastLocation): Promise<NOAAGridpointResponse> => {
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

  return (await response.json()) as NOAAGridpointResponse;
};
