# Beranda: attendance home

Main screen. Markup: `scan.html` 8129–8255. Behaviour: `js/scan.js`, plus UI scripts in `scan.html` (quotes 12697, status card 13905).

<img src="../screenshots/home-ready.png" width="220" alt="Ready"> <img src="../screenshots/home-checked-in.png" width="220" alt="Checked in"> <img src="../screenshots/home-complete.png" width="220" alt="Complete"> <img src="../screenshots/home-location-error.png" width="220" alt="Location error">

## Layout

Top to bottom inside a white container (max 420px, padding 66px 20px 135px):

1. Scan button
2. Status card (icon, message, hint)
3. Info box: Jam Masuk and Jam Pulang, then the daily quote

The camera is hidden until scanning starts.

## Scan button (`#btnScan`)

350×56, radius 18px, 15px/900 white, icon + label, 12px top margin.

| State | Label | Colour |
| --- | --- | --- |
| Ready | Mulai Scan | `#008000` |
| Camera on | Stop Scan | `#ff0000` |
| Retry | Scan Lagi | `#15803d → #22c55e` |
| Cooldown | Scan Lagi (N dtk) | Disabled, 60% opacity |
| Both times recorded | Presensi Lengkap | Grey pill 203×44, 50% opacity, disabled |

## Status card

315px wide, radius 18px, padding 12px 14px, grid `46px | 1fr`, white → `#fff7ef`. Message 14px/900 `#4b2a16`; hint 9px/700 `#9a7256`.

| State | Icon / tile | Hint |
| --- | --- | --- |
| Idle | QR, brown | "Setelah kamera terbuka, arahkan ke barcode presensi di dalam bingkai" |
| Sending | Spinner | "Mohon tunggu, Sistem sedang mengirim absensi Anda." |
| Success | Check | "Data presensi berhasil diproses" |
| Location error | Pin, amber card and tile, text `#8a4308` | "Mohon aktifkan lokasi/GPS Anda terlebih dahulu, lalu coba presensi kembali." |
| Invalid device | Phone | "Silakan logout kemudian login kembali, lalu coba presensi kembali." |
| Other error | Exclamation | "Silakan periksa pesan di atas lalu coba kembali." |
| Stopped | Stop | "Tekan Scan Lagi untuk mencoba presensi kembali." |
| Cooldown | Clock | "Scan kembali setelah hitung mundur selesai." |

Default message: "Silakan klik Mulai Scan untuk absen".

The script also sets titles such as "Presensi Gagal" on `.scan-status-label`, but that element is commented out, so titles never appear.

The card is hidden once attendance is complete; after a check-out it stays 1.8s first.

## Info box

| Element | Spec |
| --- | --- |
| Box | 315px, radius 18px, padding 13px, white → `#fffaf6` |
| Two tiles | 2 columns, gap 8px; each 140×62, radius 14px |
| Tile icon | 31px, radius 10px; Masuk green on `#ecfdf5`, Pulang blue |
| Label | "Jam Masuk" / "Jam Pulang", 8.5px/800 |
| Value | 14px/900; `HH:MM`, or "Belum presensi" |
| Night shift | Extra line "Shift malam dari YYYY-MM-DD" when `shift3` |

`scan.js` sets the values green or red inline, but page CSS wins and they render brown `#5a2d12`.

## Daily quote

Appears only after check-in. Card radius 19px, `#fffaf6 → #fff3ea`, 1px `#ead3c1`, padding 14px 15px.

| Part | Spec |
| --- | --- |
| Greeting | "Selamat pagi/siang/sore/malam, {name}" plus emoji, 15px/900 |
| Body | 13px Georgia, `#68310f`, in quotation marks |

- Greeting by clock: pagi 04–11, siang 11–15, sore 15–18, else malam.
- Pool chosen by shift (pagi, sore, malam) and whether checked out; a separate pool on national holidays.

## Data

`attendance/status_today` on load. After a successful check-in the page reloads 2s later.
