import { DateTime } from "luxon";
import type { AlertRuleDoc } from "../types/firestore";
import type { ForecastPoint } from "./forecastTypes";

export type RuleMatchDay = {
  dayKey: string;
  snowInches: number;
  rainProbability: number;
  windMph: number;
};

type DayAccumulator = {
  snowInches: number;
  rainProbability: number;
  windMph: number;
};

const round2 = (value: number) => Math.round(value * 100) / 100;

const toDayKey = (isoTime: string, timezone: string) => DateTime.fromISO(isoTime, { zone: "utc" }).setZone(timezone).toISODate();

export const summarizeByDay = (forecast: ForecastPoint[], timezone: string): RuleMatchDay[] => {
  const summaries = new Map<string, DayAccumulator>();

  for (const point of forecast) {
    const dayKey = toDayKey(point.startTime, timezone);
    if (!dayKey) continue;

    const current = summaries.get(dayKey) ?? {
      snowInches: 0,
      rainProbability: 0,
      windMph: 0,
    };

    const snow = point.inches ?? 0;
    const rainProbability = point.precipitationType === "rain" ? (point.precipProbability ?? 0) : 0;
    const wind = point.windGustMph ?? point.windMph ?? 0;

    current.snowInches = round2(current.snowInches + snow);
    current.rainProbability = Math.max(current.rainProbability, rainProbability);
    current.windMph = Math.max(current.windMph, wind);

    summaries.set(dayKey, current);
  }

  return [...summaries.entries()]
    .map(([dayKey, values]) => ({
      dayKey,
      snowInches: round2(values.snowInches),
      rainProbability: Math.round(values.rainProbability),
      windMph: round2(values.windMph),
    }))
    .sort((a, b) => a.dayKey.localeCompare(b.dayKey));
};

export const evaluateRuleDays = (
  forecast: ForecastPoint[],
  timezone: string,
  rule: Pick<AlertRuleDoc, "minSnowInches" | "maxRainProbability" | "maxWindMph" | "lookaheadDays">,
  now?: DateTime,
): RuleMatchDay[] => {
  const nowLocal = (now ?? DateTime.utc()).setZone(timezone);
  const startOfDay = nowLocal.startOf("day");
  const endOfLookahead = startOfDay.plus({ days: Math.max(rule.lookaheadDays, 1) - 1 }).endOf("day");

  return summarizeByDay(forecast, timezone).filter((summary) => {
    const day = DateTime.fromISO(summary.dayKey, { zone: timezone });
    if (!day.isValid) return false;

    const inWindow = day >= startOfDay && day <= endOfLookahead;
    if (!inWindow) return false;

    const meetsSnow = summary.snowInches >= rule.minSnowInches;
    const meetsRain = summary.rainProbability <= rule.maxRainProbability;
    const meetsWind = summary.windMph <= rule.maxWindMph;

    return meetsSnow && meetsRain && meetsWind;
  });
};
