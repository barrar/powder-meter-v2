# Powder Meter Backend Operations

## Required GCP/Firebase Services
- Cloud Functions (2nd gen)
- Firestore (Native mode)
- Cloud Scheduler
- Cloud Logging
- Firebase Authentication
- Firebase Cloud Messaging
- Firebase Realtime Database
- Firebase Hosting

## Environment Variables (Functions)
- `POWDER_METER_REGION` (default `us-central1`)
- `NOAA_USER_AGENT` (default `(powdermeter.com, contact@powdermeter.com)`)
- `POWDER_METER_DATABASE_URL` (required for RTDB NOAA cache path: `system/noaaCache/entries/*`)
- `REQUIRE_APP_CHECK=true|false` (defaults to `true`)

## Scheduler Behavior
- `evaluateAlerts` runs every 3 hours.
- Evaluates enabled rules.
- Applies per-user pacing:
  - max 2 sends per day
  - min 6h between sends
- Dedupes by user + location + forecast day key.
- `refreshMtBachelorForecastCache` runs every 4 hours.
- Refreshes NOAA cache entries for Mt. Bachelor (`bachelor`).

## Logging Signals
- `Alert job started`
- `Alert sent`
- `Alert job finished`

Track:
- evaluated rules
- sent count
- rate-limited user count
- deduped day count
- push success/failure counts

## Deployment (once Firebase CLI is installed)
```bash
cd backend/functions
npm install
npm run build

cd ..
firebase deploy --only functions,firestore

cd ..
firebase deploy --only hosting --project powder-meter-84ac5 --config firebase.hosting.json
```
