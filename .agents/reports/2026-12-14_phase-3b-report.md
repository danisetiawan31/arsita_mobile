# Phase 3b Report — Sign-In and Session

Date: 2026-12-14

## What changed

- Added `flutter_secure_storage: 9.2.4` (`encryptedSharedPreferences: false` for API 21) and `lib/data/services/secure_store.dart`.
- Added `getAndroidId` on the existing `device_signals` `MethodChannel` in `MainActivity.kt` and `lib/data/services/device_id_service.dart` (Android `ANDROID_ID` with UUID fallback in `SecureStore`, plus non-release `--dart-define=DEVICE_ID` override).
- Added `SessionRepository` (`RemoteSessionRepository` + `DemoSessionRepository`), `ProfileRepository` (`RemoteProfileRepository` + `DemoProfileRepository`), and `EmployeeProfile`.
- Updated `lib/routing/router.dart` (`refreshListenable` merging `IntegrityRepository` and `SessionRepository`, redirect order integrity -> session -> route, `/restoring` and `/login`, and `/akun` `AccountOverlay` with `Konfirmasi Logout`).
- Created `lib/ui/login/view_models/login_viewmodel.dart` and `login_screen.dart` (6-digit keypad auto-submit, `HapticFeedback`, `INVALID_PIN` dot clearing, `PIN_LIMIT` countdown, `DEVICE_MISMATCH` with device ID display).
- Added `< 24 h` session expiry reminder and offline notice on `HomeScreen`.

## What was verified and how

- `tool/verify.sh`: passed (`178` tests passing, 0 analyzer issues, release APK 34.2 MB, `minSdk 21`).
- Unit and widget tests covered `DeviceIdService`, `RemoteSessionRepository`, `RemoteProfileRepository`, `LoginViewModel`, `LoginScreen`, `AccountOverlay` logout flow, and all gate x session router combinations.

## What needs a human

- Test login, kill/reopen persistence, logout, and wrong PIN on a real phone against the test server using `env/dev.json`.
- Real Android 5.0 (API 21) secure storage runtime verification.
