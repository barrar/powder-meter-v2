# Powder Meter Backend (Firebase + GCP)

Server side for Powder Meter scheduled forecast refresh and alert delivery jobs.

## Components
- Cloud Functions v2 (`functions/src`)
- Firestore (`firestore.rules`, `firestore.indexes.json`)
- Cloud Scheduler job (`evaluateAlerts`, every 3 hours)
- Cloud Scheduler job (`refreshAllForecastCaches`, every 2 hours with 5-second spacing between NOAA requests)
- Firebase Realtime Database cache for NOAA gridpoint data (4h TTL)
- Firebase Realtime Database public forecast snapshots at `public/v1/forecastByLocation/*`
- Firebase Hosting for Flutter web (`../flutter-app/build/web`)

## Setup
1. Install dependencies:
```bash
cd backend/functions
npm install
```

2. Build and test:
```bash
npm run build
npm run test
```

3. Deploy (after Firebase CLI auth/project setup):
```bash
cd ..
firebase use powder-meter-84ac5
firebase deploy --only functions,firestore
cd ..
firebase deploy --only hosting --project powder-meter-84ac5 --config firebase.hosting.json
```

## Important Environment Variables
- `POWDER_METER_REGION` (default `us-central1`)
- `NOAA_USER_AGENT`
- `POWDER_METER_DATABASE_URL` (required for RTDB cache usage)

See:
- `docs/API_CONTRACT.md`
- `docs/OPERATIONS.md`
