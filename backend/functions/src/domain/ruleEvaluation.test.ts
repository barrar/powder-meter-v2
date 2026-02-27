import { describe, expect, it } from "vitest";
import { DateTime } from "luxon";
import { evaluateRuleDays, summarizeByDay } from "./ruleEvaluation";
import type { ForecastPoint } from "./forecastTypes";

const buildPoint = (overrides: Partial<ForecastPoint>): ForecastPoint => ({
  time: "2026-01-01T09:00:00.000Z",
  startTime: "2026-01-01T09:00:00.000Z",
  endTime: "2026-01-01T12:00:00.000Z",
  inches: 2,
  precipInches: 2,
  precipProbability: 10,
  temperatureF: 24,
  windMph: 10,
  windGustMph: 12,
  cloudCover: 50,
  precipitationType: "snow",
  hasFreshPowder: true,
  isBluebird: false,
  alert: null,
  ...overrides,
});

describe("summarizeByDay", () => {
  it("aggregates snow totals and keeps max rain/wind", () => {
    const forecast: ForecastPoint[] = [
      buildPoint({ startTime: "2026-01-02T09:00:00.000Z", inches: 3, windGustMph: 18, precipProbability: 15 }),
      buildPoint({ startTime: "2026-01-02T18:00:00.000Z", inches: 2, windGustMph: 30, precipitationType: "rain", precipProbability: 55 }),
    ];

    const result = summarizeByDay(forecast, "America/Los_Angeles");
    expect(result).toHaveLength(1);
    expect(result[0]).toEqual({
      dayKey: "2026-01-02",
      snowInches: 5,
      rainProbability: 55,
      windMph: 30,
    });
  });
});

describe("evaluateRuleDays", () => {
  it("returns only days that satisfy all thresholds and lookahead", () => {
    const forecast: ForecastPoint[] = [
      buildPoint({ startTime: "2026-01-02T09:00:00.000Z", inches: 4, windGustMph: 18, precipProbability: 10 }),
      buildPoint({ startTime: "2026-01-02T18:00:00.000Z", inches: 3, windGustMph: 19, precipProbability: 15 }),
      buildPoint({ startTime: "2026-01-03T09:00:00.000Z", inches: 8, windGustMph: 28, precipProbability: 5 }),
    ];

    const matches = evaluateRuleDays(
      forecast,
      "America/Los_Angeles",
      {
        minSnowInches: 6,
        maxRainProbability: 20,
        maxWindMph: 20,
        lookaheadDays: 7,
      },
      DateTime.fromISO("2026-01-01T00:00:00.000Z"),
    );

    expect(matches).toHaveLength(1);
    expect(matches[0]?.dayKey).toBe("2026-01-02");
  });

  it("filters out days outside lookahead", () => {
    const forecast: ForecastPoint[] = [
      buildPoint({ startTime: "2026-01-10T09:00:00.000Z", inches: 10, windGustMph: 12, precipProbability: 0 }),
    ];

    const matches = evaluateRuleDays(
      forecast,
      "America/Los_Angeles",
      {
        minSnowInches: 6,
        maxRainProbability: 20,
        maxWindMph: 20,
        lookaheadDays: 3,
      },
      DateTime.fromISO("2026-01-01T00:00:00.000Z"),
    );

    expect(matches).toHaveLength(0);
  });
});
