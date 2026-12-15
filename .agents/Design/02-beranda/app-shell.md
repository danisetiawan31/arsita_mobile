# App shell: header and bottom navigation

Frame around `scan.html`. Markup: lines 8108–8127 (header), 8747–8772 (navigation).

<img src="../screenshots/home-ready.png" width="240" alt="Header and navigation">

## Header

Fixed, 60px, z-index 1100. Brown `#793b02` multiplied with `bg-arsita.jpg`, shadow `0 2px 6px rgba(0,0,0,.1)`, side padding 10px.

| Element | Spec | Source of value |
| --- | --- | --- |
| Avatar | 48px circle, 2px `#9b5a2d` border plus 2px cream ring; user icon until the photo loads | `profile_photo_url`, then `attendance/profile_photo` |
| Name | 16.5px/900 white | `localStorage.user_name`, fallback "User" |
| Time pill | Clock icon, "Senin, 14 Desember 2026 \| 08.12.00", 12px, dark translucent pill | Device clock, updates every second |
| WIB badge | 8px/900, translucent pill | Static label |

The header is not interactive.

The time is the device's local time; "WIB" is shown regardless of the device time zone.

## Bottom navigation

Fixed, 56px, z-index 999, same brown image treatment, 1px `#ddd` top border. Five equal buttons: icon 18px above an 11px white label. Press scales to 0.95. No active or selected state is shown, because every item opens an overlay over the home screen.

| Order | Label | Icon (`fa-solid`) | Opens |
| --- | --- | --- | --- |
| 1 | Riwayat | `fa-calendar-days` | [History calendar](../03-riwayat/calendar.md) |
| 2 | Jadwal | `fa-calendar-check` | [Work schedule](../04-jadwal/calendar.md) |
| 3 | Akun | `fa-circle-user` | [Account menu](../05-akun/menu.md) |
| 4 | Pengajuan | `fa-file-pen` | [Request chooser](../06-pengajuan/chooser.md) |
| 5 | Slip Gaji | `fa-file-invoice-dollar` | [Payslip period](../07-slip-gaji/period.md) |

At 390px "Slip Gaji" wraps onto two lines.

## Leftover code

Scripts still look for `btnMenu`, `dropdownMenu`, `menuHistory`, `menuJadwal`, `menuLogout`, `btnCuti`, `resetPIN` and `profileModal` triggers from an older dropdown menu. None of the triggers exist. `#profileModal` markup remains but nothing opens it.
