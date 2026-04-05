import { getApps, initializeApp } from "firebase-admin/app";
import { getAppCheck } from "firebase-admin/app-check";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { getDatabase } from "firebase-admin/database";

const resolveDatabaseUrl = () => {
  if (process.env.POWDER_METER_DATABASE_URL) {
    return process.env.POWDER_METER_DATABASE_URL;
  }

  const projectId = process.env.GCLOUD_PROJECT ?? process.env.PROJECT_ID;
  if (!projectId) {
    throw new Error("Set POWDER_METER_DATABASE_URL, GCLOUD_PROJECT, or PROJECT_ID before initializing Firebase.");
  }

  return `https://${projectId}-default-rtdb.firebaseio.com`;
};

const app =
  getApps()[0] ??
  initializeApp({
    databaseURL: resolveDatabaseUrl(),
  });

export const adminAuth = getAuth(app);
export const adminDb = getFirestore(app);
export const adminMessaging = getMessaging(app);
export const adminAppCheck = getAppCheck(app);
export const adminRtdb = getDatabase(app);
