# Phase 3 Report — Design System and App Shell

Date: 2026-12-14

## What changed

- Added resized `assets/images/bg-arsita.jpg` (82 KB) and `assets/images/logo-arsita.png` (164 KB) from `../Web/assets/image/`, plus Inter (`400`, `600`, `700`, `900`) and `LICENSE.txt` in `assets/fonts/`.
- Added `font_awesome_flutter: 10.8.0` in `pubspec.yaml`.
- Created `lib/ui/core/themes/app_colors.dart` and `app_theme.dart` (`ArsitaTheme` `ThemeExtension`, light theme only; removed dark theme and teal seed).
- Created reusable core widgets: `ArsitaButton`, `ArsitaCard`, `ArsitaDialog`, `ArsitaConfirmDialog`, `ArsitaToast`, `ArsitaSelectField`, and restyled `LoadingView`, `EmptyView`, `ErrorView`, `CheckingScreen`, `LocationBlockedScreen`, and `LocationCheckScreen`.
- Created `lib/ui/shell/arsita_shell.dart` (header with avatar icon, user name, WIB clock pill from `ServerClock`, and 5-item bottom navigation) and non-opaque dialog overlay routes (`/riwayat`, `/jadwal`, `/akun`, `/pengajuan`, `/slip-gaji`) in `lib/routing/router.dart`.
- Added imperative dialog cleanup in `lib/app.dart` when `IntegrityRepository` switches to `blocked`.

## What was verified and how

- `tool/verify.sh`: passed (`152` tests passing, 0 analyzer issues, release APK 33.0 MB vs 31.6 MB baseline before Phase 3, `minSdk 21`).
- Widget tests in `test/ui/shell/arsita_shell_test.dart` and `test/ui/core/arsita_widgets_test.dart` verified zero overflow at `320x568` and `360x640` with `1.3x` text scale, overlay open/close and back navigation, and gate blocking over open overlays and confirm dialogs.

## What needs a human

- Visual comparison on device against `.agents/Design/screenshots/home-ready.png` (visual polish skipped per user request).
- Real Android 5.0 (API 21) runtime check.
