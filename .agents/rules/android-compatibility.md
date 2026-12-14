---
trigger: glob
description: Keep the app installable on Android 5.0 (API 21)
globs: pubspec.yaml, pubspec.lock, android/**
---

# API 21 rules

- Read `.agents/docs/compatibility.md` before touching dependencies or Gradle files.
- `minSdk = 21` stays. `compileSdk` and `targetSdk` stay 36 or higher (Google Play).
- Never run a bare `flutter pub add <plugin>` for a plugin with native code: the newest version often
  needs API 23 or 24. Add an explicit version, then run `tool/verify.sh`.
- A plugin's own `minSdk` can lie: its Android libraries may need more. Only a successful build proves it.
- Guard newer Android behaviour at runtime, and test it on an API 21 emulator.
