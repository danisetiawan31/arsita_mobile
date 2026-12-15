# Akses SIMRS: access history

Dialog from "Riwayat akses". Calendar script: `js/simrs_history_calendar.js`.

<img src="../../screenshots/simrs-history.png" width="240" alt="Calendar"> <img src="../../screenshots/simrs-history-list.png" width="240" alt="List">

## Layout

Dialog 370×819, radius 18px, `#fffcf8`, scrolls as a whole.

| Order | Block | Spec |
| --- | --- | --- |
| 1 | Header | "AKTIVITAS ANDA" / "Riwayat akses SIMRS" 18px; close 35px |
| 2 | Month | Arrows, month label, native month input (2000-01 to 2100-12) |
| 3 | Summary | "N akses SIMRS pada bulan ini", "Semua tanggal", "Perbarui" |
| 4 | Calendar | **Monday first** (Sen–Min), cells 43×55, radius 8px |
| 5 | Legend | Dot: a marked date has access records |
| 6 | List | "{date or Semua tanggal} · N akses" then cards |
| 7 | Pagination | "Sebelumnya" · "Halaman N" · "Berikutnya", 20 per page; hidden if one page |

Attendance and schedule calendars start on Sunday; this one starts on Monday.

## Day cells

| State | Look |
| --- | --- |
| No access | Faded |
| Has access | `#f3e5d1`, bold, count chip |
| Today / selected | Outlined `#c6a481` |

## History card

White, 1px `#eddfcf`, radius 13px, padding 15px.

| Line | Content |
| --- | --- |
| Title | Module icon + name, 15px/700 |
| Time | "14 Des 2026, 07.40 WIB" |
| Place | Unit · room |
| Tag | "Lokasi diperiksa", "Tanpa pemeriksaan lokasi", "Manual · Persetujuan admin" or "Username/password · Tanpa scan QR ARSITA" |
| Person | Account name |
| Session | "PC {ip} · Sesi aktif", or close reason and time |

## States

"Memuat bulan…", "Jumlah akses belum dimuat", inline error from the server, "Perbarui" to retry. Closes by ×, backdrop or Escape.

## Data

`GET simrs_access/history?month=&date=&page=&page_size=20`.
