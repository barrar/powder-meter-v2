import { FieldValue, Timestamp } from "firebase-admin/firestore";
import type { AlertRule, AlertRulesResponse, PutAlertRuleRequest } from "../types/contracts";
import type { AlertInboxDoc, AlertRuleDoc, DeviceDoc, NotificationLedgerDoc } from "../types/firestore";
import { adminDb } from "../utils/firebase";
import { ApiHttpError } from "../utils/httpErrors";

const MAX_RULES_PER_USER = 5;

const toIsoString = (value: Timestamp | undefined) => value?.toDate().toISOString() ?? new Date(0).toISOString();

export const ensureUserDocument = async (uid: string) => {
  const ref = adminDb.doc(`users/${uid}`);
  const snapshot = await ref.get();
  if (snapshot.exists) {
    await ref.set(
      {
        lastActiveAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
    return;
  }

  await ref.set({
    uid,
    createdAt: FieldValue.serverTimestamp(),
    lastActiveAt: FieldValue.serverTimestamp(),
  });
};

export const getAlertRulesForUser = async (uid: string): Promise<AlertRulesResponse> => {
  await ensureUserDocument(uid);
  const snapshot = await adminDb.collection(`users/${uid}/alertRules`).orderBy("updatedAt", "desc").get();

  const rules: AlertRule[] = snapshot.docs.map((doc) => {
    const data = doc.data() as AlertRuleDoc;
    return {
      id: doc.id,
      locationId: data.locationId as AlertRule["locationId"],
      minSnowInches: data.minSnowInches,
      maxRainProbability: data.maxRainProbability,
      maxWindMph: data.maxWindMph,
      lookaheadDays: data.lookaheadDays,
      enabled: data.enabled,
      createdAt: toIsoString(data.createdAt),
      updatedAt: toIsoString(data.updatedAt),
    };
  });

  return { rules };
};

export const upsertAlertRule = async (uid: string, ruleId: string, payload: PutAlertRuleRequest): Promise<AlertRule> => {
  await ensureUserDocument(uid);

  const ruleCollection = adminDb.collection(`users/${uid}/alertRules`);
  const ruleRef = ruleCollection.doc(ruleId);

  const allRules = await ruleCollection.get();
  if (!ruleRef.parent.path.endsWith(`users/${uid}/alertRules`)) {
    throw new ApiHttpError(400, "INVALID_ARGUMENT", "Invalid alert rule path.");
  }

  const existingRuleSnapshot = await ruleRef.get();
  const existingEnabled = new Set<string>();

  for (const ruleDoc of allRules.docs) {
    const data = ruleDoc.data() as AlertRuleDoc;
    if (data.enabled) existingEnabled.add(ruleDoc.id);
    if (ruleDoc.id !== ruleId && data.locationId === payload.locationId) {
      throw new ApiHttpError(409, "FAILED_PRECONDITION", "Each resort can only have one rule.");
    }
  }

  if (!existingRuleSnapshot.exists && allRules.size >= MAX_RULES_PER_USER) {
    throw new ApiHttpError(409, "FAILED_PRECONDITION", "Maximum of 5 rules per user.");
  }

  if (payload.enabled && !existingEnabled.has(ruleId) && existingEnabled.size >= MAX_RULES_PER_USER) {
    throw new ApiHttpError(409, "FAILED_PRECONDITION", "Maximum of 5 enabled rules per user.");
  }

  const now = FieldValue.serverTimestamp();
  if (!existingRuleSnapshot.exists) {
    await ruleRef.set({
      ...payload,
      createdAt: now,
      updatedAt: now,
    });
  } else {
    await ruleRef.set(
      {
        ...payload,
        updatedAt: now,
      },
      { merge: true },
    );
  }

  const savedSnapshot = await ruleRef.get();
  const saved = savedSnapshot.data() as AlertRuleDoc;

  return {
    id: savedSnapshot.id,
    locationId: saved.locationId as AlertRule["locationId"],
    minSnowInches: saved.minSnowInches,
    maxRainProbability: saved.maxRainProbability,
    maxWindMph: saved.maxWindMph,
    lookaheadDays: saved.lookaheadDays,
    enabled: saved.enabled,
    createdAt: toIsoString(saved.createdAt),
    updatedAt: toIsoString(saved.updatedAt),
  };
};

export const registerDevice = async (
  uid: string,
  payload: {
    deviceId: string;
    fcmToken: string;
    platform: "ios" | "android";
  },
) => {
  await ensureUserDocument(uid);

  const now = FieldValue.serverTimestamp();
  const ref = adminDb.doc(`users/${uid}/devices/${payload.deviceId}`);
  const existing = await ref.get();

  const data: Partial<DeviceDoc> = {
    deviceId: payload.deviceId,
    fcmToken: payload.fcmToken,
    platform: payload.platform,
    enabled: true,
    updatedAt: now as never,
  };

  if (!existing.exists) {
    data.createdAt = now as never;
  }

  await ref.set(data, { merge: true });
};

export const unregisterDevice = async (
  uid: string,
  payload: {
    deviceId?: string;
    fcmToken?: string;
  },
) => {
  await ensureUserDocument(uid);

  if (payload.deviceId) {
    await adminDb.doc(`users/${uid}/devices/${payload.deviceId}`).set(
      {
        enabled: false,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
    return;
  }

  if (!payload.fcmToken) return;

  const snapshot = await adminDb
    .collection(`users/${uid}/devices`)
    .where("fcmToken", "==", payload.fcmToken)
    .where("enabled", "==", true)
    .get();

  await Promise.all(
    snapshot.docs.map((doc) =>
      doc.ref.set(
        {
          enabled: false,
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      ),
    ),
  );
};

export const getInbox = async (uid: string, limit: number, cursor?: string) => {
  await ensureUserDocument(uid);

  let query = adminDb.collection(`users/${uid}/alertInbox`).orderBy("sentAt", "desc").limit(limit);

  if (cursor) {
    const cursorDate = new Date(cursor);
    if (Number.isNaN(cursorDate.getTime())) {
      throw new ApiHttpError(400, "INVALID_ARGUMENT", "Invalid cursor value.");
    }
    query = query.startAfter(Timestamp.fromDate(cursorDate));
  }

  const snapshot = await query.get();
  const items = snapshot.docs.map((doc) => {
    const data = doc.data() as AlertInboxDoc;
    return {
      id: doc.id,
      title: data.title,
      body: data.body,
      sentAt: toIsoString(data.sentAt),
      resorts: data.resorts,
    };
  });

  const nextCursor = items.length === limit ? items[items.length - 1]?.sentAt ?? null : null;

  return { items, nextCursor };
};

export type EnabledRuleContext = {
  uid: string;
  ruleId: string;
  rule: AlertRuleDoc;
};

export const listEnabledRules = async (): Promise<EnabledRuleContext[]> => {
  const snapshot = await adminDb.collectionGroup("alertRules").where("enabled", "==", true).get();

  return snapshot.docs
    .map((doc) => {
      const segments = doc.ref.path.split("/");
      const uid = segments[1];
      if (!uid) return null;
      return {
        uid,
        ruleId: doc.id,
        rule: doc.data() as AlertRuleDoc,
      } satisfies EnabledRuleContext;
    })
    .filter((item): item is EnabledRuleContext => item != null);
};

export const wasDayAlreadyNotified = async (uid: string, locationId: string, forecastDayKey: string) => {
  const ref = adminDb.doc(`users/${uid}/notificationLedger/${locationId}_${forecastDayKey}`);
  const snapshot = await ref.get();
  return snapshot.exists;
};

export const writeLedgerEntries = async (
  uid: string,
  entries: Array<{ ruleId: string; locationId: string; forecastDayKey: string; sentAt: Date }>,
) => {
  if (!entries.length) return;

  const batch = adminDb.batch();
  entries.forEach((entry) => {
    const ref = adminDb.doc(`users/${uid}/notificationLedger/${entry.locationId}_${entry.forecastDayKey}`);
    const payload: NotificationLedgerDoc = {
      ruleId: entry.ruleId,
      locationId: entry.locationId,
      forecastDayKey: entry.forecastDayKey,
      sentAt: Timestamp.fromDate(entry.sentAt),
    };
    batch.set(ref, payload, { merge: true });
  });

  await batch.commit();
};

export const writeInboxItem = async (
  uid: string,
  item: {
    title: string;
    body: string;
    sentAt: Date;
    resorts: AlertInboxDoc["resorts"];
  },
) => {
  const ref = adminDb.collection(`users/${uid}/alertInbox`).doc();
  const payload: AlertInboxDoc = {
    title: item.title,
    body: item.body,
    sentAt: Timestamp.fromDate(item.sentAt),
    resorts: item.resorts,
  };
  await ref.set(payload);
};

export const listActiveMobileDeviceTokens = async (uid: string) => {
  const snapshot = await adminDb
    .collection(`users/${uid}/devices`)
    .where("enabled", "==", true)
    .where("platform", "in", ["ios", "android"])
    .get();

  return snapshot.docs
    .map((doc) => (doc.data() as DeviceDoc).fcmToken)
    .filter((token): token is string => Boolean(token));
};

export const listRecentInboxSends = async (uid: string, limit = 10) => {
  const snapshot = await adminDb.collection(`users/${uid}/alertInbox`).orderBy("sentAt", "desc").limit(limit).get();
  return snapshot.docs.map((doc) => (doc.data() as AlertInboxDoc).sentAt.toDate());
};
