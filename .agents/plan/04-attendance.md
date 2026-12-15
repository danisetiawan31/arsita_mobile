# Phase 4: QR attendance (core feature)

Goal: an employee scans the QR and the attendance is recorded.

Before you start: phase 3b, and a way to get a valid QR for the test server (ask the Rust team; without it
the scan cannot be accepted). Read `../Design/02-beranda/home.md`, `camera-scanner.md`, and the scan
section of `../docs/api-contract.md`. Keep the gate and submit check of phase 1c.

## Home

- [x] `AttendanceRepository`: `today()`, `history(from, to)`, `submitScan(ScanSubmission)`; remote and fake.
      Replace `submitSimulatedPresence`
- [x] Scan button, status card, Jam Masuk / Jam Pulang tiles, daily quote, night-shift line
      ("Shift malam dari ...", when `open_since` is an earlier date)
- [x] The tile times come from today's history records (include yesterday's open check-in)
- [x] Daily quote after check-in: a small local list chosen by greeting and shift
- [x] Refresh on open, resume, pull down and after a scan. Loading, error and offline states

| Button | When |
| --- | --- |
| Mulai Scan | Default |
| Scan Lagi | After a failed or stopped attempt |
| Scan Lagi (N dtk) | Cooldown from `retry_after_seconds` |
| Presensi Lengkap (disabled) | `sudah pulang` **and** today has only one shift. With two or more, stay enabled: the server decides |

## Scanning

- [x] `QrCaptureService`: real implementation fed by the preview's `onDetect`; first non-empty value wins,
      then the camera stops. The simulator stays for demo mode, still labelled `SIMULASI`
- [x] Full-screen camera UI as in the design: top card, frame with corners and laser, "Kembali".
      Respect "remove animations"
- [x] **Start locating when the camera opens.** At QR read, use that sample if received at most 10 s ago,
      otherwise take a new one. Always judge it with `CheckLocationUseCase` and report it to
      `IntegrityRepository`, so a fake GPS found during warm-up blocks at once
- [x] Body: QR text unchanged; `scan_id` a new UUID **per QR read**; coordinates and accuracy exactly as
      measured; `is_mock` from the fix; `provider` as the contract says
- [x] Network failure or timeout: resend the **identical** body once, only within 15 s of the QR read.
      Never store it for later
- [x] One submit per QR read; leaving the screen or losing focus before submit cancels
- [x] Feedback card: sending, success (1.15 s), failure (1.7 s); success sound and vibration (a short
      system sound is enough; no audio package without approval)

| Result | Behaviour |
| --- | --- |
| Success | Server message, refresh home, start the cooldown |
| `auto_closed: true` | Say the old shift was closed and they must scan **again** to check in. Not "checked in" |
| `QR_USED`, `QR_INACTIVE` | Message, reopen the camera |
| `INVALID_QR` | Message, allow rescan |
| `OUTSIDE_RADIUS`, `LOCATION_INACTIVE`, `GPS_BLOCKED` | Message, stop |
| `SCAN_COOLDOWN` | Countdown |
| `MIN_WORK` | Message with the time left (hours and minutes) |
| Timeout after the resend | "Status presensi belum pasti": refresh home and let the tiles show the truth |
| Location rejected on the phone | Nothing is sent (as in 1c) |

## Tests

One per row above, with a fake repository and injected camera and clock. Plus: the identical resend reuses
`scan_id`; no resend after 15 s; a fake GPS during warm-up never submits; cancel never submits.

## Accept

`tool/verify.sh` passes. Human, real QR, on a current phone **and** an Android 5/6 phone: check in, scan
again within 30 s, check out before 3 h (refused), stand outside the radius, show an expired QR, start a
fake GPS app, scan indoors and time it.
