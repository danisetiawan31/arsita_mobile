# Phase 2 Report — API Foundation

Date: 2026-12-14

## What changed

- Added `http: 1.7.0`, `uuid: 4.7.0`, and `intl: any` in `pubspec.yaml`.
- Added `env/dev.example.json` (`API_BASE_URL`, `DEVICE_ID`, `TEST_PIN` empty); `env/*.json` remains ignored by `.gitignore`.
- Moved `AppConfig` to `lib/config/app_config.dart` reading `API_BASE_URL` and `DEVICE_ID` via `String.fromEnvironment`, refusing non-HTTPS URLs in release builds and showing `ErrorView` when missing/invalid instead of crashing.
- Added `lib/utils/wib_time.dart` (`WibTime` UTC+7 ISO parser/formatter and monotonic `ServerClock` synced from HTTP `Date` headers).
- Added `lib/data/services/api/api_exception.dart`, `api_client.dart` (10 s timeout, no auto-retry, auth header injection, single `onSessionLost` callback for `SESSION_EXPIRED` and `DEVICE_MISMATCH`, no credential/body logging), and strict contract DTOs under `lib/data/services/api/models/`.
- Wired `lib/main.dart` to `providersRemote` while keeping `lib/main_development.dart` on `providersDevelopment`.
- Added `INTERNET` permission and `android:allowBackup="false"` in `android/app/src/main/AndroidManifest.xml`, and `android:usesCleartextTraffic="true"` in `debug` and `profile` manifests only so local HTTP test servers work in non-release builds while release builds stay HTTPS-only.
- Created `tool/api_smoke.sh` and updated `tool/verify.sh` to format `testing/`, pass `ARSITA_ENV_FILE` when set, verify `INTERNET` and `minSdk 21`, and fail on private IPv4 addresses in tracked/unignored files.

## What was verified and how

- `dart format --output=none --set-exit-if-changed lib test testing`: passed.
- `tool/flutterw analyze`: 0 issues.
- `TZ=America/New_York tool/flutterw test`: all tests passed (including `MockClient` tests for DTOs, error shapes, headers, offline, timeout, HTML response, `onSessionLost`, and `WibTime`/`ServerClock`).
- `tool/verify.sh`: passed (release APK 31.6 MB, `minSdk 21`, `INTERNET` permission declared).
- `tool/api_smoke.sh` against the test server using `env/dev.json`: passed HTTP 200 on `/health`, `/ready`, `/v1/login`, `/v1/session`, `/v1/me`, `/v1/schedule`, `/v1/schedule/today`, `/v1/locations`, `/v1/attendance/summary`, `/v1/attendance/history`, `/v1/leave/types`, `/v1/leave`, and `DELETE /v1/session` (all with `Date` headers). Updated `.agents/docs/api-contract.md` with observed shapes/values (`open_since`/`last_scan` ISO strings, nullable `scheduled_end`, `type: "auto"`, shift `1`/`2`/`3`/`null`).

## What needs a human

- Verify HTTPS production URL connectivity on a real Android 5.0 (API 21) device once available.
