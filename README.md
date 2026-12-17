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

| Forecast | Alert Rules |
| --- | --- |
| <img src="screenshot_forecast.png" alt="Powder Meter forecast screen" width="420"> | <img src="screenshot_rules.png" alt="Powder Meter alert rules screen" width="420"> |

## Get the App

[Download Powder Meter on Google Play](https://play.google.com/store/apps/details?id=com.nobrakes.android.powdermeter)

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
cp config/firebase.env.example config/firebase.dev.env
# Fill config/firebase.dev.env with values from your Firebase project.
flutter pub get
flutter run -d macos --dart-define-from-file=config/firebase.dev.env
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

Provide Firebase client configuration through `config/firebase.dev.env` for local runs
or through your CI secret injection for release builds.

## Additional Documentation

- `backend/README.md`
- `flutter-app/README.md`
- `backend/docs/API_CONTRACT.md`
- `backend/docs/OPERATIONS.md`

## License

The MIT License (MIT)
Copyright © 2026 Jeremiah Barrar

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the “Software”), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
