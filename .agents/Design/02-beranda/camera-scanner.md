# Camera scanner

Fullscreen QR scanner opened by "Mulai Scan". Markup: `scan.html` 8129–8206. Camera and submit logic: `js/scan.js`. Fullscreen UI: `scan.html` 14570; feedback: 14997 onward.

<img src="../screenshots/home-camera.png" width="240" alt="Scanning"> <img src="../screenshots/home-camera-sending.png" width="240" alt="Sending">

## Layout

```
[▦] Arahkan ke barcode presensi      ← top card
    Posisikan barcode di dalam bingkai

         ┌──      ──┐
         │  ─────   │                ← frame + laser
         └──      ──┘

[ ← Kembali ]
( 📷 Pastikan barcode terlihat jelas dan tidak terpotong )
```

## Elements

| Element | Spec |
| --- | --- |
| Surface | Fixed 390×844, `#080808`, z-index 5000; video `object-fit: cover` |
| Top card | 358×60 at (16,18), radius 17px, `rgba(20,14,10,.72)`, blur 9px; icon tile 38px; title 13px/900, subtitle 9px/700 |
| Frame | 283px square (max 340), radius 26px, outside dimmed by a 9999px shadow |
| Corners | 46px, 4px white, radius 22px |
| Laser | 236×2 white with glow, sweeping |
| Kembali | Full-width pill, 40px, dark translucent, 11px/900 |
| Bottom note | 350px pill, 9px |

Opening animation (about 1s): a large QR shrinks away, a chip "Arahkan barcode ke sini" drops with an arrow, the frame pulses.

## Sending feedback

Over a `rgba(8,8,8,.34)` scrim: card 330×94, radius 23px, `rgba(25,18,13,.88)`, blur 12px; 54px icon tile; title 14px/900, text 10px; 5px progress bar and three dots.

| Result | Icon | Title / text | Auto-hide |
| --- | --- | --- | --- |
| Processing | Paper plane + spinner | "Mengirim presensi..." / "Mohon tunggu, data sedang diproses" | On result |
| Success | Check | "Presensi berhasil" / server message | 1.15s |
| Error | Exclamation | "Presensi gagal" / server message | 1.7s |
| GPS failure | Pin | "Lokasi tidak ditemukan" / enable GPS, press Scan Lagi | Stays |
| Invalid device | Phone | "Device tidak sah" / log out and in again | Stays |

## Flow

1. Camera starts; button becomes "Stop Scan".
2. QR read: camera stops, vibrate 60ms (no effect on iOS).
3. GPS fix: high accuracy. `scan.html` 8789–8853 overrides the timeout to **5s** (its comment says 10s).
4. `POST attendance/scan {token, lat, lng, accuracy, timestamp, provider}`.
5. Toast and card show the result 400ms later.

"Kembali" stops the camera and returns the button to "Mulai Scan".

## Errors

| Case | Message |
| --- | --- |
| Camera refused or missing | "Kamera ditolak atau tidak tersedia" (card and toast) |
| Location failure | "Gagal mengambil lokasi. Mohon aktifkan lokasi/GPS Anda dan pastikan izin lokasi diberikan, lalu tekan Scan Lagi." |
| Send failure | "Gagal mengirim presensi. Silakan coba kembali." |
| Too soon (`SCAN_COOLDOWN`) | Toast "Scan terlalu cepat. Tunggu hitung mundur selesai."; button counts down |

After a location failure the camera stays off until the user taps Scan Lagi.

## Sound

`sounds/success.mp3` plays once per successful scan. On iOS the error sound is deliberately disabled, and iOS is the only platform the gate lets in, so failures are silent.
