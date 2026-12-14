# ARSITA Mobile

Flutter app for Android 5.0 (API 21) and newer, with iOS planned later.

**Open `lib/main.dart` to start working on your app.**

## Setup

1. Flutter **3.32.8**, next to any newer version you have:

       git clone -b 3.32.8 https://github.com/flutter/flutter.git ~/develop/flutter-3.32.8

2. JDK 17 and the Android SDK (platform 36, NDK 27.0.12077973).
3. `tool/flutterw doctor`

`.vscode/settings.json` points the IDE (including Antigravity) at this SDK. Check the Flutter version it
shows before running anything from the IDE.

## Daily commands

    tool/flutterw pub get
    tool/flutterw run          # on a connected phone or emulator
    tool/flutterw test
    tool/verify.sh             # format, analyze, test, release APK, API 21 check

Do not use the plain `flutter` command if it is newer than 3.32: it would drop Android 5.0.

The development plan and the rules for AI agents are in [`.agents/`](.agents/plan/README.md).

Official docs: https://docs.flutter.dev
