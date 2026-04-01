import type { NOAAValue } from "./forecastTypes";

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
