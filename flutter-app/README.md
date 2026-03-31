# Powder Meter Flutter App

Cross-platform client for Powder Meter on iOS, Android, macOS, and web.

## Stack
- Flutter + Riverpod + Dio
- Firebase Auth (anonymous)
- Firebase Analytics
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
cp config/firebase.env.example config/firebase.dev.env
# Fill config/firebase.dev.env with real values.
flutter run -d macos --dart-define-from-file=config/firebase.dev.env
```

Default API endpoint is deployed backend:
`https://us-central1-powder-meter-84ac5.cloudfunctions.net/api`

To use local Firebase emulators instead, override:
```bash
flutter run -d macos \
  --dart-define-from-file=config/firebase.dev.env \
  --dart-define=POWDER_METER_API_BASE_URL=http://127.0.0.1:5001/powder-meter-84ac5/us-central1/api
```

## Required Dart Defines
Set these in `config/firebase.dev.env` (or your CI secret file) and pass them with `--dart-define-from-file`.

Required for all platforms:
- `FIREBASE_PROJECT_ID`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_STORAGE_BUCKET`

Required for web:
- `FIREBASE_WEB_API_KEY`
- `FIREBASE_WEB_APP_ID`
- `FIREBASE_AUTH_DOMAIN`
- `FIREBASE_APPCHECK_RECAPTCHA_SITE_KEY`

Required for Android:
- `FIREBASE_ANDROID_API_KEY`
- `FIREBASE_ANDROID_APP_ID`

Required for iOS/macOS:
- `FIREBASE_IOS_API_KEY`
- `FIREBASE_IOS_APP_ID`
- `FIREBASE_IOS_BUNDLE_ID`

Optional:
- `FIREBASE_DATABASE_URL`
- `FIREBASE_MEASUREMENT_ID` (recommended for web analytics)
- `FIREBASE_APPCHECK_WEB_PROVIDER` (`enterprise` default, or `v3`)
- `FIREBASE_APPCHECK_ANDROID_PROVIDER` (`debug` in debug builds, `play_integrity` otherwise)
- `FIREBASE_APPCHECK_ANDROID_DEBUG_TOKEN` (used only when Android provider is `debug`)
- `FIREBASE_APPCHECK_APPLE_PROVIDER` (`debug` in debug builds, `app_attest_with_device_check_fallback` otherwise)
- `FIREBASE_APPCHECK_APPLE_DEBUG_TOKEN` (used only when Apple provider is `debug`)

Example (web):
```bash
flutter run -d chrome \
  --dart-define-from-file=config/firebase.dev.env
```

## Native Firebase Files (Not Tracked)
- `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` are intentionally ignored by git.
- Use `android/app/google-services.json.example` and `ios/Runner/GoogleService-Info.plist.example` as templates only.
- Source real files from a secure local secret manager or CI secret injection.

## Notes
- Push registration runs only on iOS/Android.
- macOS/web use in-app inbox for alerts.
- API requests include `X-Firebase-AppCheck` when a token is available.
- Backend App Check enforcement is enabled by default (`REQUIRE_APP_CHECK=true`).
- `FIREBASE_APPCHECK_WEB_PROVIDER` supports `enterprise` (default) and `v3`.
- Android production builds default to the Play Integrity App Check provider.
- Apple production builds default to App Attest with Device Check fallback.
- Local web runs (`localhost` / `127.0.0.1`) enable App Check debug token mode automatically; register the printed token in Firebase Console > App Check > Manage debug tokens.
