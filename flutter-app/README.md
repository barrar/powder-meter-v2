# Powder Meter Flutter App

The web app shows resort forecasts, weather warnings, and bluebird windows.
Android and iOS also support alert rules, push notifications, and inbox history.

## Stack
- Flutter + Riverpod
- Firebase Auth (anonymous)
- Cloud Firestore (native alert rules, inbox, devices)
- Firebase Realtime Database (forecast snapshots)
- Firebase Analytics
- Firebase Messaging (iOS/Android)
- Firebase App Check (native apps)

## Structure
- `lib/app` app shell, routes, and theme
- `lib/features/forecast` forecast UI and chart logic
- `lib/features/alerts` alert rule editor + inbox
- `lib/features/locations` state/resort selection state
- `lib/data` Firebase providers + static locations payload
- `lib/domain` DTOs and entities
- `lib/services` Firebase bootstrap + notifications

## App icons

Edit [the transparent SVG](assets/icons/powder-meter.svg) to change the snowflake.
Keep its 48 × 48 viewBox and single stroked path so Android notifications can use
the same geometry. The web build bundles this SVG as the browser icon.

From `flutter-app`, run the following command with [uv](https://docs.astral.sh/uv/).

```bash
uv run tool/generate_icons.py
```

The script renders the web PNG fallback, install icons, Android launcher
images and iOS icon catalog directly from the SVG. It also writes Android's
white notification vector. The iOS, Apple touch and maskable web icons have
white backgrounds. Android supplies a separate background for adaptive icons.

## Local Run
```bash
cd flutter-app
flutter pub get
cp -n config/firebase.env.example config/firebase.dev.env
# Fill config/firebase.dev.env with real values.
flutter run -d chrome --dart-define-from-file=config/firebase.dev.env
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
- `FIREBASE_APPCHECK_ANDROID_PROVIDER` (`debug` in debug builds, `play_integrity` otherwise)
- `FIREBASE_APPCHECK_ANDROID_DEBUG_TOKEN` (used only when Android provider is `debug`)
- `FIREBASE_APPCHECK_APPLE_PROVIDER` (`debug` in debug builds, `app_attest_with_device_check_fallback` otherwise)
- `FIREBASE_APPCHECK_APPLE_DEBUG_TOKEN` (used only when Apple provider is `debug`)

## Local web build

The web app signs in anonymously and reads forecast snapshots from Realtime
Database. It skips App Check and reCAPTCHA, including on localhost. No site key
or debug token is required. If App Check enforcement is enabled for Auth or
Realtime Database, these requests will need a supported web provider. Keep
the Firebase rules and enforcement settings intact.

From `flutter-app/`, build and serve the app at http://localhost:3000.

```bash
flutter build web --debug --no-web-resources-cdn \
  --dart-define-from-file=config/firebase.dev.env --output=build/local-web
python3 -m http.server 3000 --bind 127.0.0.1 --directory build/local-web
```

The debug build stays separate from the Hosting directory (`build/web`).
To test web navigation, run `flutter test --platform chrome`.

## Native Firebase Files (Not Tracked)
- `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` are intentionally ignored by git.
- Use `android/app/google-services.json.example` and `ios/Runner/GoogleService-Info.plist.example` as templates only.
- Source real files from a secure local secret manager or CI secret injection.

## Notes
- Push registration runs only on iOS/Android.
- macOS uses the in-app inbox for alerts.
- Android production builds default to the Play Integrity App Check provider.
- Apple production builds default to App Attest with Device Check fallback.
