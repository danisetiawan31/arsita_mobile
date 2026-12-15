# PIN login

Entry page of the app. Source: `client_web/index.html`; request in `client_web/js/app.js` `login_pin()`.

<img src="../screenshots/login-empty.png" width="240" alt="Empty"> <img src="../screenshots/login-typing.png" width="240" alt="Typing"> <img src="../screenshots/login-error.png" width="240" alt="Wrong PIN">

## Layout

```
background photo (bg-arsita.jpg, cover)
        [ logo 100px ]            ← absolute, top 15px
  ┌──────── glass card ────────┐
  │         [ ARSITA ]         │
  │ Absensi Pegawai RSUP ...   │
  │       Masukkan PIN         │
  │ [ • • • ]                  │
  │   (spinner · Memproses...) │
  │  1   2   3                 │
  │  4   5   6                 │
  │  7   8   9                 │
  │  ⌫   0   C                 │
  └────────────────────────────┘
```

## Elements

| Element | Spec |
| --- | --- |
| Card | 366px wide at 390px viewport, padding 22px, radius 30px, `rgba(255,255,255,.25)`, blur 10px, 1px `rgba(255,255,255,.3)` border, shadow `0 10px 30px rgba(0,0,0,.15)`, top margin 60px |
| Badge "ARSITA" | 36px/700, spacing 2.5px, white on `#8B5E3C → #A47148`, pill |
| Subtitle | "Absensi Pegawai RSUP Dr. Sitanala", 14px `#555` |
| Prompt | "Masukkan PIN", 16px/700 `#222` |
| PIN field | 320×48, `#f7f9fc`, 1px `#e6e9ef`, radius 10px, 26px, spacing 10px, disabled; shows `*` as dots |
| Keypad | 3 columns, gap 10px |
| Key | 100×54, white, 1px `#e0e6f0`, radius 10px, 20px/600 `#111` |
| Loader | 30px ring, `#2563eb` top, 1s spin, label "Memproses..." |

## Keys

| Key | Action |
| --- | --- |
| 0–9 | Append digit, vibrate 50ms. No effect on iOS Safari, which lacks vibration |
| ⌫ | Delete last digit |
| C | Clear |

There is no submit key. The sixth digit submits after 50ms.

## States

| State | UI |
| --- | --- |
| Success | Alert "Login Berhasil" / "Selamat datang 👋", 1.2s, then `scan.html` |
| Rejected | Alert "Login Gagal" with server message or "PIN salah" |
| Network error | Alert "Gagal" / "Gagal terhubung ke server (login)" |

The typed PIN stays after a failure; the user presses C.

## Data

`POST auth/login_pin {pin, device_id}`. Stores `jwt`, `user_name`, `profile_photo_url` and a profile-completion reminder.
