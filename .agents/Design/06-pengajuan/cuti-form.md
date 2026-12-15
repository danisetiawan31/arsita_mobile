# Pengajuan: leave form

"Pengajuan Cuti / Izin / Sakit". Markup: `scan.html` 8439–8484. Submit: 10908–11082.

<img src="../screenshots/leave-form.png" width="240" alt="Leave form"> <img src="../screenshots/leave-form-incomplete.png" width="240" alt="Incomplete">

## Layout

Dialog 366px (max 720), radius 20px, 1px `#a87954`; brown header with icon tile; body padding 18px, gap 14px.

| Field | Control |
| --- | --- |
| Jenis Pengajuan | Select: Tahunan, Melahirkan, Sakit, Izin, Haji, Umroh, Dinas Luar |
| Tanggal Mulai | Date; past dates allowed |
| Tanggal Selesai | Date; minimum = start date |
| Alasan Pengajuan | Textarea, 3 rows |

Labels 13px/700; fields 44–46px, radius 10px, 1px `#ddc9b7`.

| Button | Style |
| --- | --- |
| Ajukan | Gradient, paper-plane icon |
| Lihat Riwayat Pengajuan | Gradient; switches to [history](cuti-riwayat.md) |
| Tutup | Cream `#f7f1eb`, × icon |

"Ajukan" and the history button look identical, so the primary action does not stand out.

No attachment field (for example a doctor's note) and no quota or balance.

## Validation and states

| State | Alert |
| --- | --- |
| Missing field | "Data Belum Lengkap" / "Semua field wajib diisi" |
| End before start | "Tanggal tidak valid" |
| Sending | "Mengirim Pengajuan..." spinner; button disabled |
| Server refusal | "Pengajuan Gagal" + message |
| Accepted but not found afterwards | "Belum Terverifikasi"; form kept |
| Success | "Berhasil", form cleared and closed |

## Data

`POST attendance/cuti_submit {type, start_date, end_date, reason}`, then `GET attendance/cuti_history` to verify.
