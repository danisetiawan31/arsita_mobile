# Phase 1b: Location Integrity (Anti Fake GPS) Report

**Date:** 2026-12-14
**Phase:** [Phase 1b: location integrity](../plan/01b-location-integrity.md)
**SDK:** Flutter 3.32.8 / Dart 3.8.1

## Summary

Phase 1b implemented client-side location integrity checks against fake GPS apps, stale fixes, approximate-only location, and disabled GPS/permissions, along with read-only Android device signals (`developerOptions`, `adbEnabled`, `mockLocationSwitch`, `sdkInt`) and a debug/demo diagnostic screen (`LocationCheckScreen`).

## Changes Implemented

### Dependencies & Android Native (`pubspec.yaml`, `android/`)
- Pinned `geolocator: 14.0.2` in `pubspec.yaml` and updated `pubspec.lock`.
- Added `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION` in `android/app/src/main/AndroidManifest.xml` (no background location permission).
- Implemented `MethodChannel` (`net.rsupdrsitanala.arsita/device_signals`, method `getDeviceSignals`) in `android/app/src/main/kotlin/net/rsupdrsitanala/arsita/MainActivity.kt`:
  - Reads `Settings.Global.DEVELOPMENT_SETTINGS_ENABLED` and `Settings.Global.ADB_ENABLED` (reports `0` as `null`/unknown on API 37+).
  - Reads `Settings.Secure.ALLOW_MOCK_LOCATION` on API 21–22 only (`null` on API 23+).
  - Returns `Build.VERSION.SDK_INT`.

### Domain Models & Policy (`lib/domain/`)
- `lib/domain/models/location_fix.dart`: Immutable `LocationFix` (`latitude`, `longitude`, `accuracyMeters`, `timestamp`, `isMocked`, `sampleCount`).
- `lib/domain/models/device_signals.dart`: Immutable `DeviceSignals` with nullable fields and `DeviceSignals.unknown()`.
- `lib/domain/models/location_verdict.dart`: `LocationFailureReason`, `LocationRejectionReason`, `LocationCheckSample`, and sealed `LocationVerdict` (`LocationVerdictOk` | `LocationVerdictRejected`).
- `lib/domain/use_cases/check_location_use_case.dart`: Pure-Dart `CheckLocationUseCase` implementing the policy table (rejecting mocked fixes, API 21–22 `mockLocationSwitch`, fixes older than 30 seconds, and GPS/permission/accuracy failures with non-accusatory Indonesian guidance, while recording `developerOptions` and `adbEnabled` without blocking).

### Services & Repositories (`lib/data/`, `testing/fakes/`)
- `lib/data/services/location_service.dart`: `LocationService` wrapping `geolocator` (`isLocationServiceEnabled`, permission checks/requests, `getLocationAccuracy`, and windowed multi-sampling via `getPositionStream` — never `getLastKnownPosition`).
- `lib/data/services/device_signals_service.dart`: `DeviceSignalsService` wrapping the `MethodChannel`.
- `lib/data/repositories/location/location_repository.dart`, `location_repository_impl.dart`, and `testing/fakes/fake_location_repository.dart`.

### UI, Routing, & DI (`lib/`)
- `lib/ui/location_check/view_models/location_check_viewmodel.dart`: `LocationCheckViewModel` exposing `Command0` actions (`checkLocation`, `openAppSettings`, `openLocationSettings`).
- `lib/ui/location_check/widgets/location_check_screen.dart`: Diagnostic screen showing verdict, Indonesian guidance, accuracy/coordinates, sample count, device signals, settings shortcuts, and automatic foreground-resume re-checking via `AppLifecycleListener`.
- Wired in `lib/config/dependencies.dart`, `lib/routing/routes.dart`, `lib/routing/router.dart`, `lib/app.dart`, and `lib/ui/home/widgets/home_screen.dart` so `/location-check` is reachable only in debug/demo builds (`kDebugMode || useFakeRepositories`).

### Tests (`test/`)
- `test/domain/use_cases/check_location_use_case_test.dart`
- `test/data/services/device_signals_service_test.dart`
- `test/data/services/location_service_test.dart`
- `test/data/repositories/location/location_repository_impl_test.dart`
- `test/ui/location_check/location_check_viewmodel_test.dart`
- `test/ui/location_check/location_check_screen_test.dart`
- Updated `test/routing/router_test.dart` (verifying `/location-check` enabled vs disabled).

## Automated Verification (`tool/verify.sh`)

Ran `bash tool/verify.sh` after all code and test edits (exit code 0):
- `dart format`: 35 files (`lib`, `test`) and 1 file (`testing`) formatted, 0 changed.
- `tool/flutterw analyze`: `No issues found!`.
- `tool/flutterw test`: 58/58 tests passed.
- `tool/flutterw build apk --release`: Built `app-release.apk` (21.1 MB) on `$HOME/.cache/arsita-build`; `aapt dump badging` confirmed `sdkVersion:'21'`.

## Unverified / Remaining Items
- **Android 5.0 (API 21) runtime:** Installing, GPS/geolocator sampling, and reading `Settings.Secure.ALLOW_MOCK_LOCATION` on an API 21–22 device or emulator remain unverified.
- **Android 17 (API 37+) `0`-as-unknown behavior:** Checked by code inspection in `MainActivity.kt` and mocked `MethodChannel` unit tests only.
- **Git commit:** Phase 1b changes remain uncommitted for human review per `.agents/AGENTS.md`.
