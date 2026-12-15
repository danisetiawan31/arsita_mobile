# Pengajuan: request detail

Markup: `#popupCutiDetail`, `scan.html` 8670–8693. Logic: 11233–11327.

<img src="../screenshots/leave-detail.png" width="240" alt="Detail"> <img src="../screenshots/leave-cancel-confirm.png" width="240" alt="Cancel confirmation">

## Layout

Dialog 366px (max 520), radius 20px.

| Element | Spec |
| --- | --- |
| Header | "Detail Pengajuan" |
| Rows | Jenis, Tanggal ("21 Des 2026 s/d 22 Des 2026"), Status; icon + label left, value right |
| "Alasan Ditolak" | Box shown only for rejected requests with a reason |
| "Batalkan Pengajuan" | Red gradient, 328×55; only when status is `Menunggu` |
| "Tutup" | Cream, 328×55 |

The request's own reason is not shown.

## Cancel flow

"Batalkan Pengajuan?" / "Pengajuan yang dibatalkan tidak bisa dikembalikan", "Ya, Batalkan" or "Batal". Then "Berhasil" or "Gagal", and the list reloads. `POST attendance/cuti_batal {id}`.

## Issue: pill style leaks inside this dialog

`scan.html` around line 1919 styles every `#popupCutiDetail span` as a white rounded pill. It is meant for row values but also hits:

- the label spans inside "Batalkan Pengajuan" and "Tutup" (white pill inside the button)
- the text span inside the status badge (badge grows to 196×70)

`css/account.css` 1168 resets only the direct value spans. Narrowing the original selector to the row values would fix it. Seen in Chromium; check on an iPhone.
