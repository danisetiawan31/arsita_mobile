# ARSITA employee web app: design documentation

Design of the employee phone web app in `client_web/` as it is today. This is a record of the current UI, not a redesign proposal.

## Screen map

```
index.html  (PIN login)
└── scan.html  (Beranda: scan attendance)
    ├── Camera scanner (fullscreen)
    └── Bottom navigation
        ├── Riwayat      → calendar → day detail · holiday detail · period picker
        ├── Jadwal       → calendar → day detail · period picker
        ├── Akun         → menu
        │   ├── Edit Profil  → Data Diri · Foto Profil (crop)
        │   ├── Reset PIN
        │   ├── Akses SIMRS  → scan_simrs.html (landing · camera · doctor login · history)
        │   └── Logout
        ├── Pengajuan    → chooser
        │   ├── Cuti / Izin  → form · history · detail
        │   └── Manual       → information only
        └── Slip Gaji    → period → preview
```

## Files

| Area | Documents |
| --- | --- |
| Shared | [foundations.md](foundations.md) |
| Login | [platform-gate](01-login/platform-gate.md) · [pin-login](01-login/pin-login.md) |
| Beranda | [app-shell](02-beranda/app-shell.md) · [home](02-beranda/home.md) · [camera-scanner](02-beranda/camera-scanner.md) |
| Riwayat | [calendar](03-riwayat/calendar.md) · [day-detail](03-riwayat/day-detail.md) · [national-holidays](03-riwayat/national-holidays.md) · [period-picker](03-riwayat/period-picker.md) |
| Jadwal | [calendar](04-jadwal/calendar.md) · [day-detail](04-jadwal/day-detail.md) |
| Akun | [menu](05-akun/menu.md) · [edit-data-diri](05-akun/edit-data-diri.md) · [foto-profil](05-akun/foto-profil.md) · [reset-pin](05-akun/reset-pin.md) · [logout](05-akun/logout.md) |
| Akun › Akses SIMRS | [landing](05-akun/akses-simrs/landing.md) · [camera](05-akun/akses-simrs/camera.md) · [doctor-login](05-akun/akses-simrs/doctor-login.md) · [riwayat-akses](05-akun/akses-simrs/riwayat-akses.md) |
| Pengajuan | [chooser](06-pengajuan/chooser.md) · [cuti-form](06-pengajuan/cuti-form.md) · [cuti-riwayat](06-pengajuan/cuti-riwayat.md) · [cuti-detail](06-pengajuan/cuti-detail.md) · [presensi-manual](06-pengajuan/presensi-manual.md) |
| Slip Gaji | [period](07-slip-gaji/period.md) · [preview](07-slip-gaji/preview.md) |

## How these were measured

- Source: working tree on branch `security/public-access`, commit `694235f`. Line numbers refer to that state.
- Sizes and colours are computed styles from headless Chromium at 390×844 with an iPhone User-Agent. `scan.html` layers many CSS overrides, so read computed values, not the first rule you find.
- All names, dates and records in the screenshots are invented. The camera feed and QR are fake.
- Not checked on a real iPhone. Fonts and native controls (date, select) will look different in iOS Safari.
- CSS has breakpoints at widths 350–480px and heights 650–780px. Values here are for 390×844.

## Known issues found while documenting

| # | Issue | Effect | Details |
| --- | --- | --- | --- |
| 1 | Reset PIN accepts more than 6 digits; the login keypad stops at 6 | A user who sets a 7+ digit PIN cannot log in on the web | [reset-pin](05-akun/reset-pin.md) |
| 2 | A broad `#popupCutiDetail span` rule leaks into button labels and the status badge | White pill inside buttons, oversized status badge | [cuti-detail](06-pengajuan/cuti-detail.md) |
| 3 | Photo crop button gets the default blue button style | Off-theme; its label also changes after first use | [foto-profil](05-akun/foto-profil.md) |
| 4 | Some SweetAlert dialogs are unthemed | Purple "OK", English "Cancel" | [foundations](foundations.md#dialogs-sweetalert2) |
| 5 | Schedule legend shows "Libur" but no cell is ever drawn that way | Misleading legend | [jadwal calendar](04-jadwal/calendar.md) |
| 6 | SIMRS ineligibility message is shown twice | Duplicate text | [landing](05-akun/akses-simrs/landing.md) |
| 7 | Very small text (7.8–9px) in several places; keypad keys are `div`s | Hard to read; not reachable by assistive tech | [foundations](foundations.md#accessibility-gaps) |
