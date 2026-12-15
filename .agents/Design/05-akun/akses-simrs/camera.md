# Akses SIMRS: camera

Fullscreen scanner, `#cameraOverlay`.

<img src="../../screenshots/simrs-camera.png" width="240" alt="SIMRS camera">

| Element | Spec |
| --- | --- |
| Surface | Fixed, `#160e09`, z-index 1000; asks for browser fullscreen, works without it |
| Toolbar | Top gradient; "ARSITA" eyebrow, "Pindai QR SIMRS" 18px; close × 43px |
| Badge | "Kamera aktif" with green dot |
| Reticle | 265px square, radius 23px, surroundings dimmed; 35px corners 4px `#ffdfb4`; sweeping beam |
| Guidance | Bottom gradient; status 14px/700, "QR ditampilkan pada layar komputer SIMRS." |
| Torch | 43px bolt button, only if the device has a flash |

## Flow

1. "Menyiapkan kamera…" placeholder, then preview.
2. QR found: frame freezes, reticle shrinks onto the code with a check, "QR ditemukan", 380ms.
3. Overlay closes and the flow continues on the landing page.

A QR with purpose `simrs_access` approves directly. `simrs_doctor_login` goes to [doctor login](doctor-login.md). Anything else: "QR ini bukan untuk Akses SIMRS...".

## Closing

×, Escape, leaving fullscreen, or the page going to the background stops the scan: "Pemindaian dihentikan. Tekan Scan Lagi untuk memulai kembali."

## Errors

| Case | Message |
| --- | --- |
| Camera denied | "Izin kamera ditolak. Izinkan kamera untuk ARSITA, lalu tekan Scan Lagi." |
| Camera unavailable | "Kamera belum tersedia. Periksa izin kamera dan gunakan koneksi HTTPS, ..." |
| Location denied | "Izin lokasi ditolak. ..." |
| Location timeout (10s) | "Lokasi belum ditemukan. Aktifkan GPS lalu tekan Scan Lagi." |
