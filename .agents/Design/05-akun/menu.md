# Akun: menu

"Pengaturan Akun". Built in JavaScript: `js/account.js` `createUi()` (165); styles `css/account.css`.

<img src="../screenshots/account-menu.png" width="240" alt="Account menu">

## Layout

Dialog 366px (max 440), radius 20px, 1px `#a87954`; scrim `rgba(39,24,15,.48)` with 5px blur, z-index 20000.

| Element | Spec |
| --- | --- |
| Header | Brown gradient; "Pengaturan Akun" 19px/800; "Kelola profil dan keamanan akun Anda."; close × 42px |
| Name | `user_name` or "Akun Pegawai", 15px/700 |
| Action row | 328×75, radius 12px, brown gradient, padding 16px: icon 21px, title 14px/700, description 12px, chevron |

## Items

| Item | Description | Icon | Goes to |
| --- | --- | --- | --- |
| Edit Profil | Perbarui data diri dan kepegawaian | `fa-user-pen` | [Data Diri](edit-data-diri.md) |
| Reset PIN | Ubah PIN untuk masuk ke aplikasi | `fa-key` | [Reset PIN](reset-pin.md) |
| Akses SIMRS | Pindai QR untuk masuk ke SIMRS | `fa-qrcode` | [scan_simrs.html](akses-simrs/landing.md) |
| Logout | Keluar dari akun Anda | `fa-right-from-bracket` | [Confirmation](logout.md). Solid brown, set apart by 20px |

All users see Akses SIMRS; eligibility is checked on that page.

## Interaction

Closes by ×, backdrop or Escape. Focus is trapped and returns to the opener. Body gets `arsita-account-open`.
