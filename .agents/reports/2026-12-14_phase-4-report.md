# Phase 4 Report — QR Attendance (Core Feature)

Date: 2026-12-14

## What changed

- Added domain models in `lib/domain/models/attendance.dart` and replaced `submitSimulatedPresence` on `AttendanceRepository` with `today()`, `history()`, and `submitScan()` (`RemoteAttendanceRepository` and updated `DemoAttendanceRepository`).
- Added `LiveQrCaptureService` fed by `MobileScannerPreview.onDetect` (stops camera on first non-empty QR value, keeping `SimulatedQrCaptureService` + `SIMULASI` badge for demo mode).
- Extended `SubmitAttendanceUseCase` with camera warm-up location reuse (`<= 10 s` monotonic age), per-QR-read UUID `scan_id`, exact coordinates/`is_mock`/`provider: 'gps'`, single identical resend within `15 s` on network/timeout failure, cancellation guard, and `AttendanceSubmitUncertain`.
- Implemented `HomeViewModel`, `DailyQuotes`, and `HomeScreen` (scan button states `Mulai Scan` / `Scan Lagi` / `Scan Lagi (N dtk)` / `Presensi Lengkap` for 1-shift `sudah pulang`, status card, `Jam Masuk` / `Jam Pulang` tiles including yesterday's open check-in + `"Shift malam dari ..."`, daily quote, and refresh on open, resume, pull-down, and scan return).
- Restyled `ScanScreen` and extended `ScanViewModel` to handle `auto_closed`, `QR_USED`/`QR_INACTIVE` auto-reopen, `INVALID_QR` rescan, `OUTSIDE_RADIUS`/`LOCATION_INACTIVE`/`GPS_BLOCKED`, `SCAN_COOLDOWN`, `MIN_WORK` (hours + minutes), uncertain timeout, and location rejection.
- Added `_RouteViewModelHost` in `lib/routing/router.dart` so route-scoped ViewModels stay stable across `GoRouter` rebuilds, and fixed `aapt` `SIGPIPE` handling under `pipefail` in `tool/verify.sh`.

## What was verified and how

- `dart format --output=none --set-exit-if-changed lib test testing`: passed (115 files).
- `tool/flutterw analyze`: 0 issues.
- `TZ=America/New_York tool/flutterw test`: all `201` tests passed (including `LiveQrCaptureService`, `RemoteAttendanceRepository`, `SubmitAttendanceUseCase`, `HomeViewModel`, `HomeScreen`, `ScanViewModel`, `ScanScreen`, and `320x568` at `1.3x` text scale overflow tests).
- `tool/verify.sh`: passed (release APK 34.4 MB, `minSdk 21`, `INTERNET` permission, no private IPs in tracked/unignored files).

## What needs a human

- Build and test on a real phone + Android 5/6 phone with a valid QR token against the test server (check-in, 30 s cooldown, < 3 h check-out refusal, outside radius, expired QR, fake GPS, indoor timing).
- Supply valid `env/dev.json` credentials to run `tool/api_smoke.sh` and build the profile APK with `--dart-define-from-file=env/dev.json`.
