import { z } from "zod";
import { forecastLocations } from "../data/forecastLocations";

const locationIds = forecastLocations.map((location) => location.id);

export const alertRuleDefaults = {
  minSnowInches: 6,
  maxRainProbability: 20,
  maxWindMph: 20,
  lookaheadDays: 7,
  enabled: true,
} as const;

export const putAlertRuleSchema = z.object({
  locationId: z.enum(locationIds as [string, ...string[]]),
  minSnowInches: z.number().min(0).max(60),
  maxRainProbability: z.number().min(0).max(100),
  maxWindMph: z.number().min(0).max(120),
  lookaheadDays: z.number().int().min(1).max(7),
  enabled: z.boolean(),
});

export const registerDeviceSchema = z.object({
  deviceId: z.string().min(1).max(200),
  fcmToken: z.string().min(20),
  platform: z.enum(["ios", "android"]),
});

export const unregisterDeviceSchema = z
  .object({
    deviceId: z.string().min(1).max(200).optional(),
    fcmToken: z.string().min(20).optional(),
  })
  .refine((value) => Boolean(value.deviceId || value.fcmToken), {
    message: "Either deviceId or fcmToken must be provided.",
  });

export const forecastQuerySchema = z.object({
  locationId: z.string().optional(),
});

export const inboxQuerySchema = z.object({
  cursor: z.string().optional(),
  limit: z.coerce.number().int().min(1).max(50).optional(),
});
