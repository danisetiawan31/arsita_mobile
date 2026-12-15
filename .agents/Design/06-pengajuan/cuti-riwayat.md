# Pengajuan: request history

Second view of the leave dialog. Markup: `scan.html` 8487–8516. Loader: `loadCutiHistory()` 11141.

<img src="../screenshots/leave-history.png" width="240" alt="Request history">

| Element | Spec |
| --- | --- |
| Title | "Riwayat Pengajuan" in the brown header |
| Filter Tahun | Select, current year down to 2020 |
| List | A table restyled as cards: radius 14px, shadow, one card per request |
| Rows | Jenis, Mulai, Selesai, Status, Aksi: label left, value right |
| Dates | "21 Des 2026" |
| "Detail" | 192×32 outlined cream, eye icon; opens [detail](cuti-detail.md) |
| "Kembali ke Form" | Cream button at the bottom |

## Status badges

| Status | Icon | Tone |
| --- | --- | --- |
| Menunggu Persetujuan | `fa-clock` | Amber on `#fff5df` |
| Disetujui | `fa-circle-check` | Green |
| Ditolak | `fa-circle-xmark` | Red |

The server value is `Menunggu`; the UI spells it out. Cancelled requests fall back to the clock icon.

## States

- Empty: "Belum ada pengajuan pada periode ini." or "Tidak ada pengajuan untuk tahun YYYY."
- No loading indicator and no error handling: a failed request leaves the list unchanged.
