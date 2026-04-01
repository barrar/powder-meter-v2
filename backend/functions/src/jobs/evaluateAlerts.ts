import { logger } from "firebase-functions";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { DateTime } from "luxon";
import { getForecastLocation } from "../data/forecastLocations";
import { getForecastFromCache } from "../domain/getForecast";
import { evaluateRuleDays, type RuleMatchDay } from "../domain/ruleEvaluation";
import {
  listActiveMobileDeviceTokens,
  listEnabledRules,
  listRecentInboxSends,
  wasDayAlreadyNotified,
  writeInboxItem,
  writeLedgerEntries,
} from "../domain/userStore";
import { sendPush } from "../integrations/fcm";

const SIX_HOURS_MS = 6 * 60 * 60 * 1000;
const DAILY_SEND_CAP = 2;

type CandidateMatch = {
  uid: string;
  ruleId: string;
  locationId: string;
  locationLabel: string;
  timezone: string;
  days: RuleMatchDay[];
};

const dayKeyToWeekday = (dayKey: string, timezone: string) => {
  const day = DateTime.fromISO(dayKey, { zone: timezone });
  return day.isValid ? day.toFormat("ccc") : dayKey;
};

const summarizeBody = (
  resorts: Array<{
    locationLabel: string;
    timezone: string;
    days: RuleMatchDay[];
  }>,
) =>
  resorts
    .slice(0, 3)
    .map((resort) => {
      const dayLabels = resort.days
        .slice(0, 3)
        .map((day) => dayKeyToWeekday(day.dayKey, resort.timezone));
      return `${resort.locationLabel}: ${dayLabels.join(", ")}`;
    })
    .join(" • ");

const canSendNow = async (uid: string, timezone: string, now: Date) => {
  const recent = await listRecentInboxSends(uid, 20);
  if (!recent.length) return true;

  const latest = recent[0];
  if (now.getTime() - latest.getTime() < SIX_HOURS_MS) {
    return false;
  }

  const localDayKey = DateTime.fromJSDate(now, { zone: timezone }).toISODate();
  if (!localDayKey) return true;

  const sendsToday = recent.filter((sentAt) => {
    const sentDay = DateTime.fromJSDate(sentAt, { zone: timezone }).toISODate();
    return sentDay === localDayKey;
  }).length;

  return sendsToday < DAILY_SEND_CAP;
};

const dedupeDays = async (candidate: CandidateMatch) => {
  const results = await Promise.all(
    candidate.days.map(async (day) => {
      const alreadySent = await wasDayAlreadyNotified(
        candidate.uid,
        candidate.locationId,
        day.dayKey,
      );
      return { day, alreadySent };
    }),
  );

  return results.filter((item) => !item.alreadySent).map((item) => item.day);
};

const buildAggregatedResorts = (matches: CandidateMatch[]) => {
  const byLocation = new Map<string, CandidateMatch>();

  for (const match of matches) {
    const existing = byLocation.get(match.locationId);
    if (!existing) {
      byLocation.set(match.locationId, {
        ...match,
        days: [...match.days],
      });
      continue;
    }

    const dayMap = new Map(existing.days.map((day) => [day.dayKey, day]));
    for (const day of match.days) {
      dayMap.set(day.dayKey, day);
    }
    existing.days = [...dayMap.values()].sort((a, b) =>
      a.dayKey.localeCompare(b.dayKey),
    );
  }

  return [...byLocation.values()];
};

type CachedLocationForecast = Awaited<ReturnType<typeof getForecastFromCache>>;

export const evaluateAlerts = onSchedule(
  {
    schedule: "every 3 hours",
    region: process.env.POWDER_METER_REGION ?? "us-central1",
    retryCount: 2,
    timeoutSeconds: 540,
    memory: "512MiB",
  },
  async () => {
    const runStartedAt = Date.now();
    const now = new Date();

    const enabledRules = await listEnabledRules();
    logger.info("Alert job started", { enabledRules: enabledRules.length });

    const locationForecastMap = new Map<
      string,
      Promise<CachedLocationForecast>
    >();

    for (const context of enabledRules) {
      if (!locationForecastMap.has(context.rule.locationId)) {
        locationForecastMap.set(
          context.rule.locationId,
          getForecastFromCache(context.rule.locationId, { allowStale: true }),
        );
      }
    }

    const candidatesByUser = new Map<string, CandidateMatch[]>();
    let evaluatedRules = 0;
    let skippedForMissingCache = 0;
    const missingCacheLocations = new Set<string>();

    for (const context of enabledRules) {
      evaluatedRules += 1;
      const location = getForecastLocation(context.rule.locationId);
      const forecastPromise = locationForecastMap.get(location.id);
      if (!forecastPromise) continue;

      const cachedForecast = await forecastPromise;
      if (!cachedForecast) {
        skippedForMissingCache += 1;
        if (!missingCacheLocations.has(location.id)) {
          missingCacheLocations.add(location.id);
          logger.warn("Alert location skipped due to missing forecast cache", {
            locationId: location.id,
          });
        }
        continue;
      }

      const matchedDays = evaluateRuleDays(
        cachedForecast.forecast,
        location.timeZoneId,
        context.rule,
      );

      if (!matchedDays.length) continue;

      const candidate: CandidateMatch = {
        uid: context.uid,
        ruleId: context.ruleId,
        locationId: location.id,
        locationLabel: location.label,
        timezone: location.timeZoneId,
        days: matchedDays,
      };

      const unseenDays = await dedupeDays(candidate);
      if (!unseenDays.length) continue;

      const existing = candidatesByUser.get(context.uid) ?? [];
      existing.push({ ...candidate, days: unseenDays });
      candidatesByUser.set(context.uid, existing);
    }

    let sentCount = 0;
    let skippedForRateLimit = 0;
    let dedupedDayCount = 0;

    for (const [uid, matches] of candidatesByUser.entries()) {
      for (const match of matches) {
        dedupedDayCount += match.days.length;
      }

      const aggregatedResorts = buildAggregatedResorts(matches);
      if (!aggregatedResorts.length) continue;

      const notifyTimezone = aggregatedResorts[0]?.timezone ?? "UTC";
      const allowed = await canSendNow(uid, notifyTimezone, now);
      if (!allowed) {
        skippedForRateLimit += 1;
        continue;
      }

      const title =
        aggregatedResorts.length === 1
          ? `Powder alert for ${aggregatedResorts[0].locationLabel}`
          : `Powder alerts for ${aggregatedResorts.length} resorts`;

      const body = `${summarizeBody(aggregatedResorts)}. Open Powder Meter to view full forecast.`;

      await writeInboxItem(uid, {
        title,
        body,
        sentAt: now,
        resorts: aggregatedResorts.map((resort) => ({
          locationId: resort.locationId,
          locationLabel: resort.locationLabel,
          timezone: resort.timezone,
          days: resort.days,
        })),
      });

      const tokens = await listActiveMobileDeviceTokens(uid);
      const sendResult = await sendPush(
        tokens,
        {
          notification: {
            title,
            body,
          },
        },
        {
          target: "alerts_inbox",
        },
      );

      await writeLedgerEntries(
        uid,
        matches.flatMap((match) =>
          match.days.map((day) => ({
            ruleId: match.ruleId,
            locationId: match.locationId,
            forecastDayKey: day.dayKey,
            sentAt: now,
          })),
        ),
      );

      sentCount += 1;

      logger.info("Alert sent", {
        uid,
        resorts: aggregatedResorts.length,
        matchingDays: matches.reduce(
          (count, match) => count + match.days.length,
          0,
        ),
        pushSuccessCount: sendResult.successCount,
        pushFailureCount: sendResult.failureCount,
      });
    }

    logger.info("Alert job finished", {
      elapsedMs: Date.now() - runStartedAt,
      evaluatedRules,
      candidateUsers: candidatesByUser.size,
      sentCount,
      skippedForRateLimit,
      skippedForMissingCache,
      missingCacheLocations: [...missingCacheLocations],
      dedupedDayCount,
    });
  },
);
