import { Timestamp } from "firebase-admin/firestore";
import type { AlertInboxDoc, AlertRuleDoc, DeviceDoc, NotificationLedgerDoc } from "../types/firestore";
import { adminDb } from "../utils/firebase";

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
