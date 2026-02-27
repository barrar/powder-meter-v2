import type { DevicePlatform } from "./contracts";

export type UserDoc = {
  uid: string;
  createdAt: FirebaseFirestore.Timestamp;
  lastActiveAt: FirebaseFirestore.Timestamp;
};

export type DeviceDoc = {
  deviceId: string;
  fcmToken: string;
  platform: DevicePlatform;
  enabled: boolean;
  createdAt: FirebaseFirestore.Timestamp;
  updatedAt: FirebaseFirestore.Timestamp;
};

export type AlertRuleDoc = {
  locationId: string;
  minSnowInches: number;
  maxRainProbability: number;
  maxWindMph: number;
  lookaheadDays: number;
  enabled: boolean;
  createdAt: FirebaseFirestore.Timestamp;
  updatedAt: FirebaseFirestore.Timestamp;
};

export type NotificationLedgerDoc = {
  ruleId: string;
  locationId: string;
  forecastDayKey: string;
  sentAt: FirebaseFirestore.Timestamp;
};

export type AlertInboxResortDoc = {
  locationId: string;
  locationLabel: string;
  timezone: string;
  days: Array<{
    dayKey: string;
    snowInches: number;
    rainProbability: number;
    windMph: number;
  }>;
};

export type AlertInboxDoc = {
  title: string;
  body: string;
  sentAt: FirebaseFirestore.Timestamp;
  resorts: AlertInboxResortDoc[];
};
