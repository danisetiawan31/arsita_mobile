# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

The project rules are shared with other agents and live in `.agents/`. Paths inside the imported files
(`plan/`, `docs/`) are relative to `.agents/`.

@.agents/AGENTS.md
@.agents/rules/flutter-code.md
@.agents/rules/android-compatibility.md

## Commands

    tool/flutterw pub get
    tool/flutterw run                                   # connected phone or emulator
    tool/flutterw analyze
    tool/flutterw test
    tool/flutterw test test/utils/result_test.dart      # one file
    tool/flutterw test test/utils/result_test.dart --plain-name 'ok wraps value'   # one test
    ~/develop/flutter-3.32.8/bin/dart format lib test testing
    tool/verify.sh                                      # format check, analyze, test, release APK, API 21 check

- `tool/verify.sh` checks formatting in `lib/` and `test/` only, not `testing/`.
- When the repo is on NTFS, `tool/verify.sh` builds a copy in `~/.cache/arsita-build`, so the release APK
  is there and not in this repo's `build/`.
- Release builds are still signed with the debug key (phase 7 replaces it).

## Architecture

**Composition.** `lib/main.dart` forwards to `main_development.dart`, which installs
`providersDevelopment` from `lib/config/dependencies.dart`. All wiring is there. `providersRemote` is a
stub until the API exists: it has no attendance or QR providers. `AppConfig.useFakeRepositories` turns on
the DEMO banner and the scan simulator route (`/scan`). The location check route is on in debug or demo.
View models are built in the route builders in `lib/routing/router.dart`, not provided globally.

**Location integrity gate (anti fake GPS).** This crosses every layer:

- `IntegrityRepository` holds `checking | allowed | blocked`. It is the router's `refreshListenable`, and
  the `redirect` forces `/checking` or `/blocked` from it, so screens do not navigate for the gate.
- It is fed by launch, resume and "Periksa ulang" (`VerifyIntegrityUseCase`) and by each attendance submit
  (`SubmitAttendanceUseCase`).
- Only mock-location signals block. Other failures (GPS off, permission, timeout) let the user into the
  app at launch or resume, but never unblock an already blocked one. Submitting always needs a fresh check
  with an ok verdict.
- The accept/reject policy is the pure `CheckLocationUseCase.evaluate`.
- Fix age uses a monotonic clock (`receivedAtMonotonic`), never the phone's wall clock.
- `LocationService` runs one GPS session at a time and concurrent callers share it. Resume checks pass
  `allowPermissionRequest: false` so they never reopen a permission dialog.
- Developer options, ADB and the Android 5.x mock switch come from a `MethodChannel` in `MainActivity.kt`,
  read by `DeviceSignalsService`. A signal can be `null` (unknown).

**Lifecycle.** `lib/app.dart` owns the only `AppLifecycleListener`. Other code that needs focus state reads
`AppForegroundNotifier`, as the scan screen does to cancel a capture.

**QR scanning is simulated.** The camera preview is real, but `SimulatedQrCaptureService` emits a fake
token and real barcodes are ignored. Submissions stay in memory.

**Tests.** Shared fakes are in `testing/fakes/` (outside `test/`). Platform access is injectable
(`GeolocatorAdapter`, `MethodChannel`, clock, camera preview builder), so tests need no device.

`.agents/Design/` documents the target UI and `.agents/docs/api-contract.md` the server.
`.agents/rules/ui-design.md` applies to UI work.
