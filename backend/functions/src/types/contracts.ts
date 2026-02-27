import type { ForecastLocation, ForecastStateOption } from "../data/forecastLocations";
import type { ForecastPoint } from "../domain/forecastTypes";

export type ApiErrorCode =
  | "UNAUTHENTICATED"
  | "FORBIDDEN"
  | "INVALID_ARGUMENT"
  | "NOT_FOUND"
  | "FAILED_PRECONDITION"
  | "INTERNAL";

export type ApiError = {
  error: {
    code: ApiErrorCode;
    message: string;
    details?: unknown;
  };
};

export type LocationsResponse = {
  states: ForecastStateOption[];
  locations: ForecastLocation[];
};

export type ForecastResponse = {
  location: ForecastLocation;
  generatedAt: string;
  forecast: ForecastPoint[];
};

export type AlertRule = {
  id: string;
  locationId: ForecastLocation["id"];
  minSnowInches: number;
  maxRainProbability: number;
  maxWindMph: number;
  lookaheadDays: number;
  enabled: boolean;
  createdAt: string;
  updatedAt: string;
};

export type AlertRulesResponse = {
  rules: AlertRule[];
};

export type PutAlertRuleRequest = {
  locationId: string;
  minSnowInches: number;
  maxRainProbability: number;
  maxWindMph: number;
  lookaheadDays: number;
  enabled: boolean;
};

export type DevicePlatform = "ios" | "android";

export type RegisterDeviceRequest = {
  deviceId: string;
  fcmToken: string;
  platform: DevicePlatform;
};

export type UnregisterDeviceRequest = {
  deviceId?: string;
  fcmToken?: string;
};

export type MatchedDaySummary = {
  dayKey: string;
  snowInches: number;
  rainProbability: number;
  windMph: number;
};

export type AlertInboxResort = {
  locationId: ForecastLocation["id"];
  locationLabel: string;
  timezone: string;
  days: MatchedDaySummary[];
};

export type AlertInboxItem = {
  id: string;
  title: string;
  body: string;
  sentAt: string;
  resorts: AlertInboxResort[];
};

export type AlertsInboxResponse = {
  items: AlertInboxItem[];
  nextCursor: string | null;
};
