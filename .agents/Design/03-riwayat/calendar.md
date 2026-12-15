# Riwayat Presensi: calendar

Monthly attendance history. Markup: `scan.html` 8258–8325. Rendering: `renderCalendar()` 10334.

<img src="../screenshots/history.png" width="260" alt="History calendar">

## Layout

Dialog 368px wide, radius 18px, padding 11px 12px 10px.

| Order | Block | Spec |
| --- | --- | --- |
| 1 | Title "Riwayat Presensi" | 18px/700 `#5a2d12` |
| 2 | Month bar | 342×46, brown image, radius 12px; `<` `>` 31px; month 15px/900 uppercase pill that opens the [period picker](period-picker.md) |
| 3 | Summary card | "Rekap Kehadiran", "Kehadiran {month}", count 17px/900 "Total Kehadiran"; peach gradient |
| 4 | Legend | 2×2 grid, 9px: Lengkap, Telat masuk, Belum absen pulang, Tidak ada absen |
| 5 | Leave legend | Chips like "CT = Cuti Tahunan"; only types present this month |
| 6 | Grid | 7 columns (Min–Sab), gap 5px, cells about 45×51, radius 12px |
| 7 | Holiday row | "Terdapat N Hari Libur Nasional" + "Lihat Detail"; hidden if none. See [holidays](national-holidays.md) |
| 8 | Anniversary row | "HUT Sitanala ke-N", 28 July; July only |
| 9 | "Tutup" | Full width, `#7a3b12`, 38px |

Cell height adapts to 4, 5 or 6 weeks so the grid does not scroll.

## Day cells

Priority when several apply: attendance, leave, holiday, anniversary, Sunday, future, empty past.

| State | Look | Badge |
| --- | --- | --- |
| Complete, on time | Green gradient | – |
| Complete, late | Orange gradient | TL |
| Missing check-out | Blue gradient | BL |
| Missing check-out and late | Blue → orange | BL/TL |
| Past, no record | `#fffaf5`, 1px `#ead9c8`, brown number | – |
| Future | Grey | – |
| Sunday | Red number on `#fffafa` | – |
| National holiday | Pink gradient, red number, mini icon top corner | – |
| 28 July | Cake mini badge | – |

Days up to today, and any day with leave, holiday or anniversary, open [day detail](day-detail.md).

## Leave types

| Code | Type | Gradient |
| --- | --- | --- |
| CT | Tahunan | `#d97706 → #fde047` (dark text) |
| CM | Melahirkan | `#be185d → #f9a8d4` |
| CS | Sakit | `#991b1b → #fca5a5` |
| CI | Izin | `#1e40af → #93c5fd` |
| CH | Haji | `#047857 → #6ee7b7` |
| CU | Umroh | `#6d28d9 → #c4b5fd` |
| DL | Dinas Luar | `#0369a1 → #67e8f9` |
| CK | Other | `#475569 → #cbd5e1` |

| Leave status | Cell treatment |
| --- | --- |
| Approved | Solid colour, no marker |
| Pending | 2px dashed `#f59e0b`, ⏳ |
| Rejected | 2px `#7f1d1d`, desaturated, × |
| Cancelled | 2px dashed `#64748b`, greyscale, — |

## Attendance rules used for colouring

- Shift comes from the month's schedule; otherwise 07:30–14:30, 14:30–21:30, 21:30–07:30.
- Early check-in allowed up to 120 minutes.
- Late means 1–240 minutes after shift start; more than 240 is not counted late.
- A QR check-out must be at least 3 hours after check-in to pair with it.
- A check-out after midnight counts on the check-in date.

These rules are recalculated in the page, not taken from the server.

## Data

`attendance/history`, `attendance/cuti_history`, `attendance/jadwal?bulan=&tahun=`. No loading or empty-month state: the grid fills when data arrives.
