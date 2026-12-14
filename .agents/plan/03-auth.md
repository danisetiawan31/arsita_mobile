# Phase 3: sign-in

Before you start: phase 1.

The web app signs in with a PIN and locks an account to one device. Confirm both with the Rust team.

- [ ] Add `flutter_secure_storage: 9.2.4` (10.x needs API 23); leave `encryptedSharedPreferences` off
- [ ] `AuthRepository` (abstract) with a fake; token in secure storage; unreadable storage = signed out
- [ ] Device ID: random UUID, created once, kept in secure storage
- [ ] Set `android:allowBackup="false"` so a backup cannot clone a session or device ID
- [ ] Router redirect on session state; sign-out; session-expired handling
- [ ] Sign-in screen with loading, wrong-PIN and offline states
- [ ] When phase 2 is done and the endpoints exist: real repositories for sign-in and session, tested against staging

Accept: the session survives a restart and ends on sign-out; repository, view model and widget tests;
an integration test on API 21 (secure storage behaves differently there).
