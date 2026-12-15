# Phase 3: design system and app shell

Goal: the app looks like ARSITA before any feature is built on it.

Before you start: phase 2. Read `../Design/README.md`, `foundations.md`, `02-beranda/app-shell.md`.

## Tasks

- [x] Assets: copy `bg-arsita.jpg` and `logo-arsita.png` from `../Web/assets/image/` into `assets/images/`
      (decision D3). Resize to at most about 1080 px wide and keep each under 300 KB
- [x] Bundle Inter (weights 400, 600, 700, 900) with its OFL licence in `assets/fonts/`
- [x] Icons: `font_awesome_flutter: 10.8.0`, the same icons the design names
- [x] `ui/core/themes/`: `app_colors.dart` (brand, status, leave types, gradients), radii and shadows as a
      `ThemeExtension`, `app_theme.dart` light only. Remove the dark theme and the teal seed
- [x] `ui/core/widgets/`: `ArsitaButton` (primary, dismiss, destructive, loading, disabled), `ArsitaDialog`
      (brown header, body, footer), `ArsitaCard`, `ArsitaToast`, `ArsitaConfirmDialog`,
      `ArsitaSelectField`. Restyle the loading, empty and error views
- [x] `ui/shell/`: header (avatar icon, name, date and time pill from the server clock, "WIB") and the
      five-item bottom navigation, around the home screen
- [x] Overlays are child routes of `/` shown as non-opaque dialog pages, so the integrity redirect covers
      them: `/riwayat`, `/jadwal`, `/akun`, `/pengajuan`, `/slip-gaji`. Until their phase they show "Segera hadir"
- [x] Restyle `/checking`, `/blocked` and the location explanation with the theme (same behaviour)
- [x] App label stays `ARSITA`

## Tests

Shell at 320x568 and 360x640 with text scale 1.3; each nav item opens and closes its overlay; back closes
the overlay, not the app; a block while an overlay or a confirm dialog is open leaves only `/blocked`.

## Accept

`tool/verify.sh` passes. Note the APK size before and after. Human: compare with `home-ready.png`.
