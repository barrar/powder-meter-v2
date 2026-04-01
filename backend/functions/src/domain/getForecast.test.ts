import { beforeEach, describe, expect, it, vi } from "vitest";
import type { CacheReadResult } from "../integrations/rtdbCache";
import type { NOAAGridpointResponse } from "./noaaGridpointTypes";

const { readCacheMock } = vi.hoisted(() => ({
  readCacheMock: vi.fn(),
}));

vi.mock("../integrations/rtdbCache", () => ({
  readCache: readCacheMock,
}));

import { getForecastFromCache } from "./getForecast";

const sampleGridpointData: NOAAGridpointResponse = {
  properties: {
    snowfallAmount: {
      values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: 25.4 }],
    },
    quantitativePrecipitation: {
      values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: 25.4 }],
    },
    probabilityOfPrecipitation: {
      values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: 70 }],
    },
    temperature: {
      values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: -2 }],
    },
    windSpeed: {
      values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: 20 }],
    },
    windGust: {
      values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: 30 }],
    },
    skyCover: {
      values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: 40 }],
    },
  },
};

const buildCacheEntry = (
  data: NOAAGridpointResponse,
  overrides: Partial<CacheReadResult<NOAAGridpointResponse>> = {},
): CacheReadResult<NOAAGridpointResponse> => ({
  data,
  cachedAtMs: 1_700_000_000_000,
  expiresAtMs: null,
  ageMs: 1000,
  isStale: false,
  ...overrides,
});

describe("getForecastFromCache", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it("returns null when cache is missing and does not fetch NOAA", async () => {
    readCacheMock.mockResolvedValueOnce(null);

    const result = await getForecastFromCache("bachelor", { allowStale: true });

    expect(result).toBeNull();
    expect(readCacheMock).toHaveBeenCalledTimes(1);
    expect(readCacheMock).toHaveBeenCalledWith("weather-grid:PDT:23,39", {
      allowStale: true,
    });
  });

  it("accepts stale cache entries when allowStale is true", async () => {
    readCacheMock.mockResolvedValueOnce(
      buildCacheEntry(sampleGridpointData, {
        ageMs: 5 * 60 * 60 * 1000,
        isStale: true,
      }),
    );

    const result = await getForecastFromCache("bachelor", { allowStale: true });

    expect(result).not.toBeNull();
    expect(result?.cache).toEqual({
      cachedAtMs: 1_700_000_000_000,
      expiresAtMs: null,
      ageMs: 5 * 60 * 60 * 1000,
      isStale: true,
    });
    expect(result?.forecast).toHaveLength(1);
    expect(result?.forecast[0]).toMatchObject({
      precipitationType: "snow",
      hasFreshPowder: true,
    });
  });
});
