# Riwayat: day detail

Opens from a calendar cell. Markup: `#popupTime`, `scan.html` 8380–8390. Content: 10400–10645.

<img src="../screenshots/history-day-late.png" width="240" alt="Late day"> <img src="../screenshots/history-day-leave.png" width="240" alt="Leave day">

## Layout

Dialog up to 385px, radius 22px, `#fffaf5`, padding 20px, centred, stacked above the calendar.

| Element | Spec |
| --- | --- |
| Date | `d/m/yyyy`, 18.7px/700 `#5a2d12` |
| "Status:" badge | Pill 12px/900; colour follows status |
| "Masuk:" / "Pulang:" | `HH:MM` or `-` |
| Detail box | White, radius 14px, 13px; title 13px/900; rows split by dashed `#ead9c8` |
| "Tutup" | Full width, `#7a3b12`, radius 14px |

## Status badges

| Status | Title in box |
| --- | --- |
| Lengkap & Tepat | Absen lengkap dan tepat waktu |
| Lengkap tapi Telat (orange) | Absen lengkap, tapi masuk telat |
| Absen Belum Lengkap | Absen belum lengkap |
| Belum Lengkap + Telat | Absen belum lengkap, masuk telat |
| Tidak ada absen | Tidak ada data presensi |

The box shows only the title, Masuk and Pulang. The code computes shift name, scheduled times and minutes late, but `buildKetHtml()` (10151) does not display them.

## Extra cards, appended when they apply

| Card | Content |
| --- | --- |
| Leave | "CS · Sakit", status, Periode, Alasan, Alasan Ditolak; note "tetap dihitung sebagai hadir" if present that day |
| Holiday | Icon, "Libur Nasional" / "Cuti Bersama", or "Bertugas di Hari Libur"; explanation |
| Anniversary | "HUT Sitanala ke-N", note that it is not a holiday |

Leave period dates show as `YYYY-MM-DD`, unlike the rest of the app.
