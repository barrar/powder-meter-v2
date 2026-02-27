# Powder Meter

Powder Meter is a snow forecast and alerting platform for ski resorts in the Western US.
It combines NOAA forecast data with user-defined alert rules and delivers results in a
cross-platform Flutter app backed by Firebase services.

## What You Can Do

- Browse normalized resort forecasts (snow, rain, wind, temperature, cloud cover)
- Configure alert rules by location and threshold
- Receive alert notifications and review them in an in-app inbox
- Use forecast caching to reduce NOAA API load

## Screenshots

### Forecast Chart

![Forecast chart screenshot](chart.png)

### Alert Rules

![Alert rules screenshot](rules.png)

## Repository Layout

- `flutter-app/` Flutter client for iOS, Android, macOS, and web
- `backend/functions/` Firebase Functions API and scheduled alert evaluator
- `backend/docs/API_CONTRACT.md` request/response contract for `/v1/*` routes
- `backend/docs/OPERATIONS.md` deployment and operations runbook

## Prerequisites

- Flutter SDK (for client development)
- Node.js 24+ and npm (for backend functions)
- Firebase CLI (for local emulators and deploys)

## Quick Start (Local)

1. Install backend dependencies and verify backend code:

```bash
cd backend/functions
npm install
npm run build
npm run lint
npm run test
```

2. Start Firebase emulators:

```bash
cd backend
firebase emulators:start
```

3. In a separate terminal, run the Flutter app:

```bash
cd flutter-app
flutter pub get
flutter run -d macos \
  --dart-define=POWDER_METER_API_BASE_URL=http://127.0.0.1:5001/powder-meter-84ac5/us-central1/api
```

## Backend Notes

Functions environment variables live in `backend/functions/.env` (see `.env.example`):

- `POWDER_METER_REGION` (default `us-central1`)
- `NOAA_USER_AGENT`
- `POWDER_METER_DATABASE_URL`
- `REQUIRE_APP_CHECK` (default `true`; set to `false` only for local/debug fallback)

Deploy backend resources:

```bash
cd backend
firebase deploy --only functions,firestore
```

## Flutter Notes

If `POWDER_METER_API_BASE_URL` is not provided, the app uses the deployed API:
`https://us-central1-powder-meter-84ac5.cloudfunctions.net/api`

## Additional Documentation

- `backend/README.md`
- `flutter-app/README.md`
- `backend/docs/API_CONTRACT.md`
- `backend/docs/OPERATIONS.md`

## License

(c) 2026 Jeremiah Barrar. All rights reserved. No reproduction or distribution allowed.
