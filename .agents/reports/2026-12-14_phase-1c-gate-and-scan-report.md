# Phase 1c: Fake GPS Gate and QR Presence Simulator Report

**Date:** 2026-12-14
**Phase:** [Phase 1c: fake GPS gate and QR presence simulator](../plan/01c-gate-and-scan-simulator.md)
**SDK:** Flutter 3.32.8 / Dart 3.8.1

## Summary

Phase 1c resolved two Phase 1b reliability issues (Part 0), added a startup and silent-resume integrity gate enforcing full-screen blocking when mocked location is detected (Part A), and built a camera-backed QR presence simulator that re-verifies location at submit time (Part B).

## Changes Implemented

### Part 0: Phase 1b Fixes
- **Permission prompting:** Added `allowPermissionRequest` (`true` on screen open/user tap, `false` on silent resume checks) in `LocationService`, `LocationRepository`, `CheckLocationUseCase`, and `LocationCheckViewModel` so `onResume` never re-opens a recently denied system permission dialog.
- **Wall-clock independence:** Replaced `DateTime.now()` vs `LocationFix.timestamp` staleness checks with monotonic `Stopwatch` elapsed time (`LocationFix.receivedAtMonotonic`), preventing good fixes from being marked stale when the phone wall clock is ahead.

### Part A: Startup & Resume Gate
- `lib/data/repositories/integrity/integrity_repository.dart`: `IntegrityRepository` (`ChangeNotifier`) managing `checking | allowed | blocked` across startup, silent resume, blocked re-check, and attendance submit.
- `lib/domain/use_cases/verify_integrity_use_case.dart`: `VerifyIntegrityUseCase` with a 6-second launch timeout, silent resume checks (`allowPermissionRequest: false`), and blocked-screen re-checks.
- `lib/data/services/location_service.dart`: Single-flight session serialization (`_inFlightSession`) so concurrent callers wait on one location session, plus `needsPermissionExplanation()`.
- `lib/ui/location_gate/`: `LocationGateViewModel`, `CheckingScreen` (`Memeriksa perangkat...` and pre-prompt permission explanation), and `LocationBlockedScreen` (`Lokasi tiruan terdeteksi`, `Periksa ulang`, Android 5.x Developer Options hint, and `PopScope(canPop: false)`).
- `lib/routing/router.dart`, `lib/routing/routes.dart`, `lib/app.dart`: `go_router` `redirect` + `refreshListenable` over `/checking`, `/blocked`, `/`, `/scan` (child of `/`), and one app-level `AppLifecycleListener` updating `AppForegroundNotifier`.

### Part B: QR Presence Simulator
- Pinned `mobile_scanner: 7.0.1` in `pubspec.yaml` and updated `pubspec.lock`.
- Added `android.permission.CAMERA` to `android/app/src/main/AndroidManifest.xml`.
- Added `NSCameraUsageDescription` and `NSLocationWhenInUseUsageDescription` in `ios/Runner/Info.plist`.
- `lib/data/services/qr_capture/`: `QrCaptureService` and `SimulatedQrCaptureService` (emits a fake token 1.5s after preview starts; ignores real barcodes; cancels on focus loss or navigation away).
- `lib/data/repositories/attendance/attendance_repository.dart`, `lib/config/demo_attendance_repository.dart`, and `testing/fakes/fake_attendance_repository.dart` (in-memory only).
- `lib/domain/use_cases/submit_attendance_use_case.dart`: Runs a fresh location check at submit, reports to `IntegrityRepository`, and calls `AttendanceRepository` only when the verdict is ok.
- `lib/ui/scan/`: `ScanViewModel`, `buildMobileScannerPreview`, and `ScanScreen` (demo-only, labelled `SIMULASI`, handles camera permission/unavailability, location retry, and focus cancellation).

### Tests Added / Updated (`test/`)
- `test/data/repositories/integrity/integrity_repository_test.dart`
- `test/domain/use_cases/verify_integrity_use_case_test.dart`
- `test/ui/location_gate/location_gate_test.dart`
- `test/data/services/qr_capture/simulated_qr_capture_service_test.dart`
- `test/domain/use_cases/submit_attendance_use_case_test.dart`
- `test/ui/scan/scan_viewmodel_test.dart`
- `test/ui/scan/scan_screen_test.dart`
- Updated `test/data/services/location_service_test.dart`, `test/domain/use_cases/check_location_use_case_test.dart`, `test/app_test.dart`, `test/routing/router_test.dart`, and `test/ui/location_check/location_check_screen_test.dart`.

## Automated Verification (`tool/verify.sh`)
- **After Part 0:** Passed (`59/59` tests, `No issues found!`, 21.1 MB APK, `sdkVersion:'21'`).
- **After Part A:** Passed (`105/105` tests, `No issues found!`, 21.1 MB APK, `sdkVersion:'21'`).
- **After Part B:** Passed (`120/120` tests, `No issues found!`, 32.1 MB APK, `sdkVersion:'21'`).

## Unverified / Remaining Items
- **Android 5.0 (API 21) runtime:** `mobile_scanner: 7.0.1` camera preview, GPS/mock-switch gating, and all Accept tests remain unverified on an API 21 device or emulator.
- **iOS runtime:** `Info.plist` keys were added, not built or run on iOS.
