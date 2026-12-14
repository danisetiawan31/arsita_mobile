# Phase 1c Android Device Test Report

**Date:** 2026-12-14
**App:** `net.rsupdrsitanala.arsita` (`0.1.0+1`, Phase 1c debug build)
**Target Device:** `2201117PG` (`android-arm64`, Android 13 / API 33)

## Build & Runtime Observations
1. **Build & Install (`flutter run -d`):** `assembleDebug` succeeded (`177.6s`) and `app-debug.apk` installed onto `2201117PG` (`6.6s`).
2. **Startup & Services:**
   - Flutter engine initialized with Impeller (Vulkan).
   - `FlutterGeolocator` attached and started position updates on launch.
   - `CameraX` and `mobile_scanner` (`libbarhopper_v3.so`) initialized cleanly when opening `Scan QR`.
3. **Debug-mode Log Note:**
   - A Flutter framework debug assertion (`mouse_tracker.dart:224: '(event is PointerAddedEvent) == (lastEvent is PointerRemovedEvent)'`) appeared in the debug log during pointer/focus transitions (debug-only assert; does not trigger in release builds).
4. **Interactive Accept Testing:**
   - The device owner ran the Phase 1c test scenarios on `2201117PG` and reported that Phase 1c behaved properly.

## Scope & Limitations
- Verified on **Android 13 (API 33)** only.
- **Android 5.0 (API 21)** runtime tests (including `mobile_scanner: 7.0.1` camera preview and `ALLOW_MOCK_LOCATION` gating) remain unverified pending an API 21 device or emulator.
