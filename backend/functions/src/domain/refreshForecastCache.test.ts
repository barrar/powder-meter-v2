import { beforeEach, describe, expect, it, vi } from "vitest";
import type { NOAAGridpointResponse } from "./noaaGridpointTypes";
import { getForecastLocation } from "../data/forecastLocations";

const { fetchGridpointDataMock, writeCacheMock, writePublicForecastSnapshotMock, getForecastFromCacheMock } = vi.hoisted(() => ({
  fetchGridpointDataMock: vi.fn(),
  writeCacheMock: vi.fn(),
  writePublicForecastSnapshotMock: vi.fn(),
  getForecastFromCacheMock: vi.fn(),
}));

vi.mock("../integrations/noaaApi", () => ({
  fetchGridpointData: fetchGridpointDataMock,
}));

vi.mock("../integrations/rtdbCache", () => ({
  writeCache: writeCacheMock,
  writePublicForecastSnapshot: writePublicForecastSnapshotMock,
}));

vi.mock("./getForecast", () => ({
  getForecastFromCache: getForecastFromCacheMock,
}));

import { refreshForecastCache } from "./refreshForecastCache";

describe("refreshForecastCache", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    getForecastFromCacheMock.mockResolvedValue({
      location: getForecastLocation("bachelor"),
      forecast: [],
      cache: {
        cachedAtMs: Date.now(),
        expiresAtMs: null,
        ageMs: 0,
        isStale: false,
      },
    });
  });

  it("fetches NOAA data and writes forecast cache for the requested location", async () => {
    const payload: NOAAGridpointResponse = {
      properties: {
        snowfallAmount: {
          values: [{ validTime: "2099-01-01T00:00:00+00:00/PT6H", value: 10 }],
        },
      },
    };
    const expiresAtMs = Date.now() + 45 * 60 * 1000;
    fetchGridpointDataMock.mockResolvedValueOnce({ data: payload, expiresAtMs });

    const result = await refreshForecastCache("bachelor");

    expect(fetchGridpointDataMock).toHaveBeenCalledTimes(1);
    expect(fetchGridpointDataMock.mock.calls[0]?.[0]).toMatchObject({
      id: "bachelor",
      gridpoints: { office: "PDT", x: 23, y: 39 },
    });
    expect(writeCacheMock).toHaveBeenCalledWith("weather-grid:PDT:23,39", payload, { expiresAtMs });
    expect(getForecastFromCacheMock).toHaveBeenCalledWith("bachelor", {
      allowStale: true,
    });
    expect(writePublicForecastSnapshotMock).toHaveBeenCalledWith(
      expect.objectContaining({
        locationId: "bachelor",
        forecast: [],
      }),
    );
    expect(result).toEqual({ locationId: "bachelor", expiresAtMs });
  });
});
