# Phase 1b: location integrity (anti fake GPS)

Goal: an employee using a fake GPS app cannot record attendance from somewhere else.

Before you start: phase 1 (done). No backend, sign-in or QR scanner is needed for this phase.

## What is and is not possible

| Idea | Verdict |
| --- | --- |
| Reject a fix that Android marks as mocked | **Main defence.** `isFromMockProvider()` (before Android 12) and `isMock()`; `geolocator` exposes it as `Position.isMocked` |
| Block the app while Developer Options is on | **Not reliable.** Honest users keep it on, and Android 17 is reported to answer "off" to ordinary apps whatever the real state |
| Ignore the mock and read the real position | **Not possible.** A mock provider replaces the real one; there is no real fix left to read |

No app-side check is final: a rooted phone or a modified APK can lie. The server decides.

## Policy (product owner can change these before the phase starts)

| Signal | Default action |
| --- | --- |
| Fix is mocked | **Block attendance**, explain, report to the server when it exists |
| Android 5.x "Allow mock locations" switch is on | Block attendance (readable on API 21-22 only) |
| Only approximate location granted, location off, permission denied, no fresh fix | Block attendance, say how to fix it |
| Developer Options or USB debugging on | Record and send to the server; do not block |

**Changed in phase 1c:** a mocked fix now also blocks the whole app.

"Block attendance" means check-in, check-out and location-bound SIMRS approval. The rest of the app
stays usable. The rules live in one pure Dart class, so a switch (for example "block on Developer
Options") is a one-line change, and can later come from the server.

## Design

```
ui/location_check/            temporary screen to try this on real phones
domain/models/                LocationFix, DeviceSignals, LocationVerdict (ok | rejected + reason)
domain/use_cases/             CheckLocationUseCase: the policy table above, pure Dart
data/repositories/location/   LocationRepository + fake
data/services/                LocationService (geolocator), DeviceSignalsService (platform channel)
android/.../MainActivity.kt   one read-only method on a MethodChannel
```

A MethodChannel is enough for one method (https://docs.flutter.dev/platform-integration/platform-channels
recommends Pigeon if it grows). Do not add root or "anti-mock" plugins: most are unmaintained or need
a newer Android.

## Tasks

- [x] Add `geolocator: 14.0.2` (pinned, see `../docs/compatibility.md`)
- [x] Manifest: `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`. No background location
- [x] `LocationService`: permission flow, service-off check, precise-accuracy check
      (`getLocationAccuracy`), and a **new** fix each time (never `getLastKnownPosition`)
- [x] Sample several fixes over a short window; reject if **any** is mocked
- [x] Reject a fix older than 30 seconds; give up after a time limit with a clear message
- [x] `DeviceSignalsService` returns, each nullable when unknown: `developerOptions`, `adbEnabled`
      (`Settings.Global`; on API 37+ report a "0" as unknown), `mockLocationSwitch`
      (`Settings.Secure.ALLOW_MOCK_LOCATION`, API 21-22 only), `sdkInt`
- [x] `CheckLocationUseCase` with a unit test for every row of the policy table and every failure
- [x] Indonesian messages that say what to switch off, without accusing the employee
- [x] Check screen: verdict, reason, accuracy and signals. Reachable in debug/demo builds only
- [x] Re-check when the app returns to the foreground

## Accept

- `tool/verify.sh` passes and the APK still declares API 21
- Human, on the Android 13 phone and on Android 5.0:

| Test | Expected |
| --- | --- |
| Normal use | Accepted |
| Fake GPS app active | Rejected: mocked |
| Fake GPS stopped, check again | Accepted, with a new fix (no leftover mocked one) |
| Developer Options on, no fake GPS | Accepted, signal recorded |
| Android 5.0 with "Allow mock locations" on | Rejected |
| Approximate location only (Android 12+) | Rejected with instructions |
| Location off, permission denied | Clear message, no crash |

On an emulator, `adb emu geo fix <longitude> <latitude>` acts as a normal position; a fake GPS app
installed on it acts as the mock.

## What this does not stop

Rooted phones that hide the mock flag, modified APKs, hardware GPS spoofers, and a colleague relaying
the kiosk QR to someone faking their position. Those need the server checks in
`../docs/api-requirements.md` and a human reviewing flagged records.

## Later, only if cheating continues

**Play Integrity API** (detects modified apps and untrusted devices; verified by the server). It needs
Play distribution, and library 1.5.0 raised its minimum to Android 6 (API 23); 1.4.0 supports API 21.
Sources: https://developer.android.com/google/play/integrity/reference/com/google/android/play/core/release-notes
