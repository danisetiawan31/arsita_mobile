# Phase 1: App Foundation Report

**Date:** 2026-12-14
**Phase:** [Phase 1: app foundation](../plan/01-foundation.md)
**SDK:** Flutter 3.32.8 / Dart 3.8.1

## Summary

Phase 1 established the application skeleton following the official Flutter MVVM architecture (`ui/`, `domain/models/`, `data/`, `routing/`, `config/`, `utils/`) with Indonesian UI text, Material 3 light/dark theming, a visible `DEMO` banner for fake-repository builds, and automated tests.

## Changes Implemented

### Dependencies (`pubspec.yaml`, `pubspec.lock`)
- Added `provider: 6.1.6`
- Added `go_router: 17.0.0`
- Added `flutter_localizations` (Flutter SDK)

### Utilities & Folder Layout
- Added `Result<T>` (`Ok<T>`, `Error<T>`) in `lib/utils/result.dart` and `Command<T>` (`Command0<T>`, `Command1<T, A>`) in `lib/utils/command.dart` from the Flutter Compass sample (preserving the original BSD-3-Clause license header).
- Created placeholder `.gitkeep` markers for `lib/domain/models/`, `lib/data/services/`, `lib/data/repositories/`, and `testing/fakes/`.

### Theme & Shared UI (`lib/ui/`)
- `lib/ui/core/themes/app_theme.dart`: Material 3 `AppTheme.lightTheme` and `AppTheme.darkTheme`.
- `lib/ui/core/widgets/loading_view.dart`: `LoadingView` centered spinner and message (`Memuat...`).
- `lib/ui/core/widgets/error_view.dart`: `ErrorView` with error icon, message, and optional retry button (`Coba lagi`).
- `lib/ui/core/widgets/empty_view.dart`: `EmptyView` with icon, message (`Belum ada data.`), and optional action widget.
- `lib/ui/core/widgets/demo_banner.dart`: `DemoBanner` displaying a top `DEMO` strip (`DEMO  Data simulasi aktif`) when fake repositories are active.
- `lib/ui/home/widgets/home_screen.dart`: Placeholder `HomeScreen` (`ARSITA` app bar, `Beranda ARSITA`).

### Routing, DI, & Entry Points
- `lib/routing/routes.dart`: `Routes.home` (`/`).
- `lib/routing/router.dart`: `createRouter()` configuring `Routes.home` and an Indonesian `errorBuilder` (`Halaman tidak ditemukan.` with `Kembali ke beranda`).
- `lib/config/dependencies.dart`: `AppConfig` (`useFakeRepositories`), `providersDevelopment` (`true`), and `providersRemote` (`false`).
- `lib/app.dart`: `ArsitaApp` (`StatefulWidget`) creating and disposing `GoRouter` once in `State`, configuring Material 3 light/dark themes, Indonesian Material localization (`Locale('id', 'ID')`), and `DemoBanner`.
- `lib/main_development.dart` and `lib/main.dart`: Development entry point using `providersDevelopment`.

### Tests (`test/`)
Replaced starter `test/widget_test.dart` with mirrored tests:
- `test/utils/result_test.dart` (2 tests)
- `test/utils/command_test.dart` (6 tests)
- `test/routing/router_test.dart` (2 tests)
- `test/ui/core/widgets_test.dart` (5 tests)
- `test/app_test.dart` (3 tests)

## Automated Verification (`tool/verify.sh`)

Ran `bash tool/verify.sh` (exit code 0):
- `dart format --output=none --set-exit-if-changed lib test`: 19 files formatted, 0 changed.
- `tool/flutterw analyze`: `No issues found!`.
- `tool/flutterw test`: 18/18 tests passed.
- `tool/flutterw build apk --release`: Built `app-release.apk` (20.2 MB) on `$HOME/.cache/arsita-build`; `aapt dump badging` confirmed `sdkVersion:'21'`.

## Unverified / Pending Human Actions
- **Android 5.0 (API 21) runtime verification:** Not tested on an API 21 emulator or physical API 21 phone (none set up in `$ANDROID_HOME`).
- **Git commit:** Left uncommitted for human review per `.agents/AGENTS.md`.
