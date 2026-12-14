# Phase 1c: fake GPS gate and QR presence simulator

Goal: (A) someone using a fake GPS cannot get into the app menu, and (B) a simulated QR scan re-checks
the location at submit time and refuses a mocked one.

Before you start: phase 1b, committed. No backend or real QR code is needed.

Do the parts in order. After each, run `tool/verify.sh` and report before going on.

## Part 0: fix two problems in phase 1b

- [x] Never request location permission on app resume, only when a screen first opens or the user taps.
      Today `onResume` can re-open the dialog that was just denied
- [x] The 30-second rule compares fix time with the phone clock. Test a clock running 2 minutes ahead;
      if good fixes become "stale", stop depending on the wall clock

## Part A: startup gate

On launch the app shows "Memeriksa perangkat...", takes a location fix, then opens the menu or a
full-screen warning.

| Result | At launch or resume | While already blocked |
| --- | --- | --- |
| Mocked fix, or Android 5.x mock switch on | **Block** | Stay blocked |
| Valid fix | Allow | Unblock |
| Location off, permission denied, approximate only, no fix, error | Allow (unverified) | **Stay blocked** |

- The last row lets an honest employee indoors reach history and profile; attendance is still refused
  at submit. "Stay blocked" stops someone escaping the warning by turning location off.
- This replaces the phase 1b rule that only attendance is blocked.
- A mock app can only be detected while it is feeding location. An installed but idle one cannot.

Design:
- `data/repositories/integrity/integrity_repository.dart`: a `ChangeNotifier` holding
  `checking | allowed | blocked` and applying the table. Startup, resume and submit all report to it
- `go_router` `redirect` + `refreshListenable` on it. Routes `/checking` (initial), `/blocked`, `/`, `/scan`
- Make `/scan` a child route and open it with `context.go`, so the redirect covers it
- One `AppLifecycleListener` at app level. Resume checks run silently, with no splash
- One location session at a time; a second caller waits for it
- At launch, give up after 6 seconds and allow (unverified)
- Explain why location is needed before the first system permission dialog

Warning screen (`ui/location_gate/`):
- Title: `Lokasi tiruan terdeteksi`
- Text: `Jangan gunakan aplikasi Fake GPS atau lokasi tiruan apa pun. Matikan aplikasi tersebut, lalu tekan Periksa ulang.`
- Android 5.x switch: also say to turn off "Izinkan lokasi tiruan" in Developer Options
- Button `Periksa ulang`; show progress, and say why if it is still blocked. No way to the menu

- [x] Integrity repository with a unit test for every cell of the table
- [x] Checking and warning screens, redirect, resume check
- [x] Widget tests: blocked at launch; blocked while on `/scan`; back cannot leave the warning;
      denied permission after a block stays blocked

## Part B: QR presence simulator

Home button `Scan QR` → camera opens → 1.5 s "Memindai QR..." → `QR dikenali` → submits by itself →
"Memeriksa lokasi..." → result.

- Add `mobile_scanner: 7.0.1` (tested at API 21; newer breaks it). Ignore real barcodes in this phase
- `CAMERA` permission in the manifest. In iOS `Info.plist` add `NSCameraUsageDescription` and
  `NSLocationWhenInUseUsageDescription`
- `data/services/qr_capture/`: an interface and a simulated version that emits a fake token.
  The 1.5 s starts when the camera preview is running, not when the button is tapped
- `AttendanceRepository` (abstract) with a fake that keeps nothing outside memory
- `SubmitAttendanceUseCase`: a **new** location check at submit (never the launch result), report it to
  the integrity repository, and call the attendance repository **only if the verdict is ok**

| At submit | Result |
| --- | --- |
| Valid fix | `Presensi simulasi berhasil (tidak tersimpan di server)` |
| Mocked | Nothing is submitted; the warning screen takes over |
| Location off, denied, approximate, no fix | Nothing is submitted; show how to fix it, allow retry |

- [x] Camera denied or unavailable: message and settings button, no simulated result
- [x] Leaving the screen or losing focus during the delay cancels it; one submit per scan
- [x] Inject the camera preview and the delay, so widget tests need no camera and no waiting
- [x] Simulator only in demo builds, clearly labelled `SIMULASI`
- [x] Tests: mocked at submit never calls the attendance repository; cancel does not submit

## Accept

`tool/verify.sh` passes and the APK still declares API 21. Human, on a real phone:

| Test | Expected |
| --- | --- |
| Launch with fake GPS running | Warning, no menu |
| Stop it, tap Periksa ulang | Menu |
| Start fake GPS while the menu is open, leave and return | Warning |
| Start it during the 1.5 s scan (floating button) | Submit refused, warning |
| Blocked, then turn location off and tap Periksa ulang | Still blocked |
| Force close and reopen with fake GPS running | Warning |
| Normal scan | Simulated success |
| Deny location, then deny camera | Clear messages, no repeating dialog |

Also run these on Android 5.0 before calling the phase done on API 21.

## Not covered

Rooted phones or modified apps can hide the mock flag, and this check lives on the phone. The Rust
server must still make the final decision (`../docs/api-requirements.md`).
