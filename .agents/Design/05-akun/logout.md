# Akun: Logout

Confirmation dialog. Source: `js/app.js` `confirmLogout()` and `logout()`.

<img src="../screenshots/account-logout-confirm.png" width="240" alt="Logout confirmation">

| Element | Spec |
| --- | --- |
| Dialog | 340px, radius 24px, white → `#fff8f1` |
| Icon | 88px ring, 4px `#7a3b12`, logout glyph |
| Title | "Konfirmasi Logout", 20px/900 |
| Text | "Anda akan keluar dari akun ini." |
| "Batal" | `#efe7df`, **above** (buttons are reversed) |
| "Ya, Logout" | Brown gradient, below |

Confirming removes `jwt`, `profile_photo_url` and the profile reminder, then opens `index.html`. `user_name` and `device_id` are kept.
