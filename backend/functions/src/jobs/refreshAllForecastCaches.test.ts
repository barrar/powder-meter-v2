import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { forecastLocations } from "../data/forecastLocations";

const { onScheduleMock, refreshForecastCacheMock, loggerInfoMock, loggerErrorMock } = vi.hoisted(() => ({
  onScheduleMock: vi.fn((_options: unknown, handler: unknown) => handler),
  refreshForecastCacheMock: vi.fn(),
  loggerInfoMock: vi.fn(),
  loggerErrorMock: vi.fn(),
}));

vi.mock("firebase-functions/v2/scheduler", () => ({
  onSchedule: onScheduleMock,
}));

vi.mock("firebase-functions", () => ({
  logger: {
    info: loggerInfoMock,
    error: loggerErrorMock,
  },
}));

vi.mock("../domain/refreshForecastCache", () => ({
  refreshForecastCache: refreshForecastCacheMock,
}));

import { refreshAllForecastCaches } from "./refreshAllForecastCaches";

describe("refreshAllForecastCaches", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    refreshForecastCacheMock.mockResolvedValue({ locationId: "bachelor" });
    vi.spyOn(globalThis, "setTimeout").mockImplementation(((fn: (...args: unknown[]) => void) => {
      fn();
      return 0 as unknown as NodeJS.Timeout;
    }) as typeof setTimeout);
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  it("refreshes every configured resort in one run", async () => {
    await (refreshAllForecastCaches as unknown as () => Promise<void>)();

    expect(refreshForecastCacheMock).toHaveBeenCalledTimes(forecastLocations.length);
    const calledIds = refreshForecastCacheMock.mock.calls.map((args) => args[0]);
    expect(calledIds).toEqual(forecastLocations.map((location) => location.id));
  });
});
