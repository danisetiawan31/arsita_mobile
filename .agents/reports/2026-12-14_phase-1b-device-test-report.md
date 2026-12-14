# Phase 1b Android Device Test Report

**Date:** 2026-12-14
**App:** `net.rsupdrsitanala.arsita` (`0.1.0+1`, Phase 1b release APK)
**Target Device:** `2201117PG` (`android-arm64`, Android 13 / API 33)

## Build & Install Verification
1. **Release APK (`tool/verify.sh`):** Built `$HOME/.cache/arsita-build/build/app/outputs/flutter-apk/app-release.apk` (21.1 MB) declaring `sdkVersion:'21'`.
2. **Install (`adb install -r`):** Streamed install onto `2201117PG` succeeded (`Success`).
3. **Cold Launch (`am start -W -n net.rsupdrsitanala.arsita/.MainActivity`):** Launched cleanly (`Status: ok`, `LaunchState: COLD`, `TotalTime: 1865` ms, `PID: 18097`).
4. **Logs (`adb logcat -d -s flutter AndroidRuntime FlutterJNI`):** Flutter engine initialized with Impeller (Vulkan); no runtime errors or crashes observed at startup.

## Interactive Device Testing
- The device owner ran interactive Phase 1b testing on the connected Android 13 phone (`2201117PG`) and reported that testing succeeded.

## Scope & Limitations
- Covers **Android 13 (API 33)** only.
- **Android 5.0 (API 21)** runtime checks (including `Settings.Secure.ALLOW_MOCK_LOCATION` on API 21–22) remain unverified pending an API 21 emulator or physical phone.
