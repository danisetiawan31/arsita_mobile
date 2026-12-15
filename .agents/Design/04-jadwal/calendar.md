# Jadwal Kerja: calendar

Monthly work schedule. Markup: `scan.html` 8345–8367. Rendering: `renderJadwalCalendar()` 11360.

<img src="../screenshots/schedule.png" width="260" alt="Schedule calendar">

## Layout

Dialog 359px (max 430), radius 22px, padding 14px.

| Order | Block | Spec |
| --- | --- | --- |
| 1 | "Jadwal Kerja" | 20px/900 `#5a2d12` |
| 2 | Month bar | Brown image; `<` `>` 38px; month opens the [period picker](../03-riwayat/period-picker.md) |
| 3 | Legend | 2×2, 10.5px: Jadwal Kerja, Tidak Ada Jadwal, Cuti / Izin, Libur |
| 4 | Grid | 7 columns Min–Sab, gap 6px, cells about 42×45, radius 13px |
| 5 | "Tutup" | 41px, `#7a3b12` |

## Day cells

| State | Look | Tap |
| --- | --- | --- |
| Work day | Blue gradient `#1d4ed8 → #60a5fa`, white | [Day detail](day-detail.md) |
| Leave | Type gradient + code badge (CT, CS …) | Day detail |
| No schedule | `#efe7df`, dashed `#d5c5b6`, `#a58a76` | None |

Leave colours for CH, CU, DL and other use paler gradients here than in Riwayat (`#d1fae5 → #6ee7b7`, `#ede9fe → #c4b5fd`, `#bae6fd → #67e8f9`, `#e2e8f0 → #cbd5e1`).

## Issues

- The legend lists "Libur" (grey-blue), but the renderer never creates a holiday cell. Holidays look like any other work or empty day.
- No marker for today.
- Load failure uses a native `alert('Gagal mengambil jadwal')`.

## Data

`attendance/jadwal?bulan=&tahun=` returns `{tanggal, shift, jam_masuk, jam_pulang, tipe_cuti}`.
