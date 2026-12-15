# Period picker (Riwayat and Jadwal)

Opened by tapping the month title in either calendar (Enter or Space too). Source: `scan.html` 14412–14567.

<img src="../screenshots/history-period.png" width="240" alt="Period picker">

| Element | Spec |
| --- | --- |
| Dialog | SweetAlert, 343px, radius 22px, white → `#fff8f1` |
| Title | "Pilih Periode Riwayat" or "Pilih Periode Jadwal", 19px/900 |
| Bulan | Select, Januari–Desember, 150×43, radius 12px, 14px/800 |
| Tahun | Select, 6 years either side of now, widened to include the selection ±3 |
| "Tampilkan" | Brown gradient, 171×40 |
| "Batal" | `#efe7df`, brown text |

Confirming reloads the calendar for that month. The previous/next arrows remain the one-month shortcut.
