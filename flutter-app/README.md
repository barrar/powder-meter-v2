# Powder Meter Flutter App

Cross-platform client for Powder Meter on iOS, Android, macOS, and web.

## Stack
- Flutter + Riverpod + Dio
- Firebase Auth (anonymous)
- Firebase Messaging (iOS/Android)
- Firebase App Check
- Backend API from `../backend`

## Structure
- `lib/app` app shell, routes, and theme
- `lib/features/forecast` forecast UI and chart logic
- `lib/features/alerts` alert rule editor + inbox
- `lib/features/locations` state/resort selection state
- `lib/data` API client and providers
- `lib/domain` DTOs and entities
- `lib/services` Firebase bootstrap + notifications

## Local Run
```bash
cd flutter-app
flutter pub get
flutter run -d macos
```

Default API endpoint is deployed backend:
`https://us-central1-powder-meter-84ac5.cloudfunctions.net/api`

To use local Firebase emulators instead, override:
```bash
flutter run -d macos \
  --dart-define=POWDER_METER_API_BASE_URL=http://127.0.0.1:5001/powder-meter-84ac5/us-central1/api
```

## Required Dart Defines
At minimum provide Firebase values for each platform you run:
- `FIREBASE_PROJECT_ID`
- `FIREBASE_MESSAGING_SENDER_ID`
- Platform-specific API key + app ID values

Example (web):
```bash
flutter run -d chrome \
  --dart-define=POWDER_METER_API_BASE_URL=https://us-central1-powder-meter-84ac5.cloudfunctions.net/api \
  --dart-define=FIREBASE_PROJECT_ID=powder-meter-84ac5 \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=<sender-id> \
  --dart-define=FIREBASE_WEB_API_KEY=<api-key> \
  --dart-define=FIREBASE_WEB_APP_ID=<app-id> \
  --dart-define=FIREBASE_AUTH_DOMAIN=powder-meter-84ac5.firebaseapp.com \
  --dart-define=FIREBASE_STORAGE_BUCKET=powder-meter-84ac5.firebasestorage.app \
  --dart-define=FIREBASE_APPCHECK_RECAPTCHA_SITE_KEY=<app-check-site-key> \
  --dart-define=FIREBASE_APPCHECK_WEB_PROVIDER=enterprise
```

## Notes
- Push registration runs only on iOS/Android.
- macOS/web use in-app inbox for alerts.
- API requests include `X-Firebase-AppCheck` when a token is available.
- Backend App Check enforcement is enabled by default (`REQUIRE_APP_CHECK=true`).
- `FIREBASE_APPCHECK_WEB_PROVIDER` supports `enterprise` (default) and `v3`.
- Local web runs (`localhost` / `127.0.0.1`) enable App Check debug token mode automatically; register the printed token in Firebase Console > App Check > Manage debug tokens.
