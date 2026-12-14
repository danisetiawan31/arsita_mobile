# Android Device Test Report

**Date:** 2026-12-14
**App:** `net.rsupdrsitanala.arsita` (`0.1.0+1`, release APK)
**Target Device:** `2201117PG` (`android-arm64`, Android 13 / API 33)

## Build Metadata Verified (`aapt dump badging`)
- Package: `net.rsupdrsitanala.arsita` (`versionCode='1'`, `versionName='0.1.0'`)
- `sdkVersion`: `'21'`
- `targetSdkVersion`: `'36'`
- `application-label`: `'ARSITA'`
- Launchable activity: `net.rsupdrsitanala.arsita.MainActivity`

## Test Execution & Observations
1. **Install (`adb install -r`):** Streamed install of `$HOME/.cache/arsita-build/build/app/outputs/flutter-apk/app-release.apk` succeeded (`Success`).
2. **Launch (`am start -W -n net.rsupdrsitanala.arsita/.MainActivity`):** Cold launch succeeded (`Status: ok`, `LaunchState: COLD`, `TotalTime: 2103` ms).
3. **Process & Window State:**
   - App process remained active (`PID: 9592`).
   - `dumpsys window` confirmed `net.rsupdrsitanala.arsita/net.rsupdrsitanala.arsita.MainActivity` held window focus.
4. **Logs (`adb logcat -d -s flutter AndroidRuntime FlutterJNI`):**
   - Flutter engine initialized with the Impeller Vulkan backend; no runtime exceptions or crashes observed.
5. **Visual Verification (device screenshot):**
   - Top status bar safe area respected.
   - Amber `DEMO` banner (`DEMO  Data simulasi aktif`) rendered clearly at the top.
   - Material 3 dark theme active, matching system dark mode.
   - `ARSITA` app bar and `Beranda ARSITA` (`Kerangka awal aplikasi siap digunakan.`) placeholder screen rendered cleanly.

## Scope & Limitations
- This test verifies installation, cold start, and Phase 1 UI rendering on **Android 13 (API 33)**.
- Compatibility on **Android 5.0 (API 21)** runtime (real API 21 phone or emulator) remains unverified.
