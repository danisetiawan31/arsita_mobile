# Akun: Reset PIN

Markup: `#popupResetPIN`, `scan.html` 8696–8727. Logic: 10763–10861.

<img src="../screenshots/account-reset-pin.png" width="240" alt="Reset PIN">

## Layout

Dialog 359px (max 430), radius 22px, padding 14px.

| Element | Spec |
| --- | --- |
| Title | Key tile 40px + "Reset PIN", 18px/900 |
| PIN Baru | password, numeric keyboard, placeholder "6 digit angka", radius 14px |
| Konfirmasi PIN | placeholder "Ulangi PIN" |
| Note | "PIN harus berupa angka minimal 6 digit", 13px |
| "Simpan PIN" | Brown gradient |
| "Batal" | Solid brown; returns to the account menu |

The old PIN is not asked for.

## Validation

| Check | Alert |
| --- | --- |
| Empty | "PIN wajib diisi" |
| Non-digit | "PIN harus berupa angka" |
| Under 6 | "PIN minimal 6 digit" |
| Mismatch | "Konfirmasi PIN tidak sama" |

Success: "Berhasil", then the token is removed and the user returns to login.

## Issue: PINs longer than 6 digits lock out web login

- This form and `api/Auth::reset_pin` require **at least** 6 digits, with no maximum.
- The login keypad accepts **exactly** 6 and submits on the sixth (`index.html`, `MAX = 6`).
- So a 7+ digit PIN saves successfully and can never be typed on the web login.

A fix would limit both inputs and the server check to exactly 6. Confirm first what the Android app expects.

## Data

`POST auth/reset_pin {pin}`.
