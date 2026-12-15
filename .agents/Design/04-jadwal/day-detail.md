# Jadwal: day detail

Markup: `#popupJadwalTime`, `scan.html` 8368–8378.

<img src="../screenshots/schedule-day.png" width="240" alt="Schedule day detail">

| Element | Spec |
| --- | --- |
| Dialog | 359px, radius 22px, padding 14px |
| Date | `d/m/yyyy`, 20px/900, centred |
| Rows | Shift, Masuk, Pulang: label left, value in a white pill right; dashed separators; 14px |
| "Tutup" | Full width, `#7a3b12` |

| Day type | Shift | Masuk / Pulang |
| --- | --- | --- |
| Work | Shift name | `HH:MM` |
| Leave | Leave type | `-` / `-` |

"Tutup" hides this dialog only; the calendar stays open.
