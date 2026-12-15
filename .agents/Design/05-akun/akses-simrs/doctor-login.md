# Akses SIMRS: doctor login

Shown after scanning a computer's doctor-login QR. Replaces the landing content inside the same card.

<img src="../../screenshots/simrs-doctor-pick.png" width="220" alt="Choose"> <img src="../../screenshots/simrs-doctor-selected.png" width="220" alt="Selected"> <img src="../../screenshots/simrs-takeover.png" width="220" alt="Takeover">

## Panel

| Element | Spec |
| --- | --- |
| Eyebrow + title | "KOMPUTER TERHUBUNG" / "Pilih akses SIMRS" 20px; 43px icon tile |
| Computer | "Komputer: {ip}" box, 11px |
| Search | "Cari modul, poli, atau ruangan…", 43px, plus "N akses tersedia" |
| Empty search | "Tidak ada akses yang sesuai dengan pencarian." |
| Option card | 326×90, radius 12px: unit 15px/700, module 8px/800, room and account 10px, module icon tile, check circle |
| Footer | Sticky: selection summary, note, "Masuk di PC ini" (230×44) and "Batalkan" |

Selected card: border `#bc8a56` with a 1px `#a76a32` ring and a solid check. "Masuk di PC ini" stays at 50% until a card is chosen.

Module icons by name: admin, operation, clinic, IGD, inpatient, registration, cashier, radiology, laboratory; default layers.

## Takeover dialog

Shown when the doctor already has an active session.

| Element | Spec |
| --- | --- |
| Dialog | 370px, radius 18px, padding 18px |
| Heading | "AKSES MASIH AKTIF" / "Pindahkan akses ke perangkat ini?" 22px |
| Current session | Cream box: module, "Perangkat: {ip}", "Masuk: {time} WIB" |
| Buttons | "Pindahkan akses" (primary) · "Batal" |

Backdrop taps do not close it. Escape means "Batal".

## Flow and states

1. inspect → location → claim → list accounts.
2. Choose, then "Masuk di PC ini". If verification locks the account, this is automatic.
3. "Persetujuan terkirim. Tunggu komputer menyelesaikan login."; status polled every 1.5s.
4. Completed: "Login SIMRS berhasil", then `scan.html`.

The claim expires: "Waktu memilih akses habis. Pindai QR komputer yang baru." No countdown is shown.

## Data

`simrs_doctor_login/` `inspect`, `claim`, `accounts`, `authorize`, `status`, `cancel`.
