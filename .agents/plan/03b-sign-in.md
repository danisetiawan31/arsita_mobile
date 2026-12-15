# Phase 3b: sign-in and session

Goal: PIN login that survives restarts and ends cleanly.

Before you start: phase 3. Read `../Design/01-login/pin-login.md` and `05-akun/logout.md`
(ignore `platform-gate.md`).

## Tasks

- [x] Add `flutter_secure_storage: 9.2.4` (10.x needs API 23); leave `encryptedSharedPreferences` off
- [x] `data/services/secure_store.dart`: token and expiry. Unreadable storage means signed out, not a crash
- [x] `data/services/device_id_service.dart` (decision D1): `ANDROID_ID` through the existing
      `MethodChannel`; if empty, a UUID kept in secure storage. Always 1–100 ASCII without spaces.
      `--dart-define=DEVICE_ID` overrides it **in non-release builds only**, so test accounts already
      bound to their own ID work
- [x] `data/repositories/session/`: `SessionRepository extends ChangeNotifier`
      (`unknown | signedOut | signedIn`), remote and fake. Sign-out calls `DELETE /v1/session` but clears
      local data even when that fails. It is the `onSessionLost` target
- [x] `data/repositories/profile/`: `/v1/me`, cached in memory, cleared on sign-out
- [x] Router: `/login`; redirect order is integrity gate, then session. `refreshListenable` merges both
- [x] On start: stored token past expiry → login. Otherwise `GET /v1/session`; offline keeps the user in
      with an offline notice
- [x] `ui/login/`: background, logo, card, six dots, keypad as in the design. The sixth digit submits.
      Vibrate on key press with `HapticFeedback`
- [x] Logout confirmation dialog, reachable from the Akun overlay
- [x] Session reminder on home when less than 24 h remain

| Login result | Screen |
| --- | --- |
| Success | "Login Berhasil", then home |
| `INVALID_PIN` | Server message; **clear the dots** (the web keeps them; that is a nuisance) |
| `PIN_LIMIT` | Keypad disabled with a countdown |
| `DEVICE_MISMATCH` | Explain the binding; "hubungi SDM"; show the device ID so SDM can check it |
| `READ_ONLY`, `UNAVAILABLE`, offline, timeout | Message and try again |

## Tests

Repository (success, each error, restore, expiry, unreadable storage, failed remote logout), view model,
widget (six digits submit once; keys ignored while sending), router (every combination of gate and session).

## Accept

`tool/verify.sh` passes. Human, on a phone against the test server: log in, kill and reopen, log out,
wrong PIN. Do not test the 5-failure lock on a shared account without telling its owner.
