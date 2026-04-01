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

## Scheduler Behavior
- `evaluateAlerts` runs every 3 hours.
- Evaluates enabled rules.
- Applies per-user pacing:
  - max 2 sends per day
  - min 6h between sends
- Dedupes by user + location + forecast day key.
- `refreshAllForecastCaches` runs every hour.
- Refreshes only cache entries missing data or expiring within the next hour.
- Uses NOAA `Expires` headers to avoid unnecessary refreshes, with a max of 20 API requests per run.
- Waits 10 seconds between NOAA requests and waits 30 seconds before retrying failed requests.
- Publishes normalized forecast snapshots to `public/v1/forecastByLocation/{locationId}`.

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
