import { beforeEach, describe, expect, it, vi } from "vitest";
import { getForecastLocation } from "../data/forecastLocations";
import type { RuleMatchDay } from "../domain/ruleEvaluation";

const {
  loggerInfoMock,
  loggerWarnMock,
  loggerErrorMock,
  onScheduleMock,
  getForecastFromCacheMock,
  evaluateRuleDaysMock,
  sendPushMock,
  listActiveMobileDeviceTokensMock,
  listEnabledRulesMock,
  listRecentInboxSendsMock,
  wasDayAlreadyNotifiedMock,
  writeInboxItemMock,
  writeLedgerEntriesMock,
} = vi.hoisted(() => ({
  loggerInfoMock: vi.fn(),
  loggerWarnMock: vi.fn(),
  loggerErrorMock: vi.fn(),
  onScheduleMock: vi.fn((_options: unknown, handler: unknown) => handler),
  getForecastFromCacheMock: vi.fn(),
  evaluateRuleDaysMock: vi.fn(),
  sendPushMock: vi.fn(),
  listActiveMobileDeviceTokensMock: vi.fn(),
  listEnabledRulesMock: vi.fn(),
  listRecentInboxSendsMock: vi.fn(),
  wasDayAlreadyNotifiedMock: vi.fn(),
  writeInboxItemMock: vi.fn(),
  writeLedgerEntriesMock: vi.fn(),
}));

vi.mock("firebase-functions/v2/scheduler", () => ({
  onSchedule: onScheduleMock,
}));

vi.mock("firebase-functions", () => ({
  logger: {
    info: loggerInfoMock,
    warn: loggerWarnMock,
    error: loggerErrorMock,
  },
}));

vi.mock("../domain/getForecast", () => ({
  getForecastFromCache: getForecastFromCacheMock,
}));

vi.mock("../domain/ruleEvaluation", () => ({
  evaluateRuleDays: evaluateRuleDaysMock,
}));

vi.mock("../integrations/fcm", () => ({
  sendPush: sendPushMock,
}));

vi.mock("../domain/userStore", () => ({
  listActiveMobileDeviceTokens: listActiveMobileDeviceTokensMock,
  listEnabledRules: listEnabledRulesMock,
  listRecentInboxSends: listRecentInboxSendsMock,
  wasDayAlreadyNotified: wasDayAlreadyNotifiedMock,
  writeInboxItem: writeInboxItemMock,
  writeLedgerEntries: writeLedgerEntriesMock,
}));

import { evaluateAlerts } from "./evaluateAlerts";

const buildRule = (locationId: string) => ({
  locationId,
  minSnowInches: 6,
  maxRainProbability: 20,
  maxWindMph: 20,
  lookaheadDays: 7,
  enabled: true,
});

describe("evaluateAlerts", () => {
  beforeEach(() => {
    vi.clearAllMocks();

    listEnabledRulesMock.mockResolvedValue([
      {
        uid: "user-1",
        ruleId: "rule-bachelor",
        rule: buildRule("bachelor"),
      },
      {
        uid: "user-1",
        ruleId: "rule-timberline",
        rule: buildRule("timberline"),
      },
    ]);

    getForecastFromCacheMock.mockImplementation(async (locationId: string) => {
      if (locationId === "bachelor") return null;
      if (locationId === "timberline") {
        return {
          location: getForecastLocation("timberline"),
          forecast: [],
          cache: {
            cachedAtMs: Date.now(),
            expiresAtMs: null,
            ageMs: 1000,
            isStale: false,
          },
        };
      }
      return null;
    });

    const matchedDays: RuleMatchDay[] = [
      {
        dayKey: "2099-01-02",
        snowInches: 12,
        rainProbability: 10,
        windMph: 15,
      },
    ];
    evaluateRuleDaysMock.mockReturnValue(matchedDays);

    listRecentInboxSendsMock.mockResolvedValue([]);
    wasDayAlreadyNotifiedMock.mockResolvedValue(false);
    listActiveMobileDeviceTokensMock.mockResolvedValue([]);
    sendPushMock.mockResolvedValue({ successCount: 0, failureCount: 0 });
    writeInboxItemMock.mockResolvedValue(undefined);
    writeLedgerEntriesMock.mockResolvedValue(undefined);
  });

  it("skips only missing-cache locations and still processes remaining rules", async () => {
    await (evaluateAlerts as unknown as () => Promise<void>)();

    expect(getForecastFromCacheMock).toHaveBeenCalledWith("bachelor", { allowStale: true });
    expect(getForecastFromCacheMock).toHaveBeenCalledWith("timberline", { allowStale: true });

    expect(loggerWarnMock).toHaveBeenCalledWith("Alert location skipped due to missing forecast cache", {
      locationId: "bachelor",
    });

    expect(writeInboxItemMock).toHaveBeenCalledTimes(1);
    expect(writeInboxItemMock.mock.calls[0]?.[1]).toMatchObject({
      resorts: [
        {
          locationId: "timberline",
        },
      ],
    });
    expect(writeLedgerEntriesMock).toHaveBeenCalledTimes(1);
  });
});
