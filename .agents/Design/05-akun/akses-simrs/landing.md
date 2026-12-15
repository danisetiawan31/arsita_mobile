# Akses SIMRS: landing

Separate page `client_web/scan_simrs.html`, reached from the account menu. Script `js/scan_simrs.js`, styles `css/scan_simrs.css`. It looks different from `scan.html`: lighter, more spacious, its own tokens.

<img src="../../screenshots/simrs-landing.png" width="240" alt="Eligible"> <img src="../../screenshots/simrs-ineligible.png" width="240" alt="Not eligible">

## Page

Background `#fbf7f1` with a soft radial glow top right; padding 14px.

| Element | Spec |
| --- | --- |
| Header | Sticky card 362×86, radius 19px, brown gradient; avatar 43px (radius 14px), name 15px/800, live WIB clock 10px, back button 35px to `scan.html` |
| Main card | White, 1px `#edddcf`, radius 21px, padding 20px 17px |
| Hero icon | 83px tile, radius 25px, QR glyph |
| Eyebrow | "AKSES SIMRS", 9px/850, letter spacing 1.7px, gold |
| Heading | "Masuk ke SIMRS", 25px/700, `#4e2611` |
| Description | "Pindai QR pada layar komputer untuk melanjutkan login.", 14px muted |
| Primary button | 310×51, radius 14px, brown gradient |
| "Riwayat akses" | Outlined cream, 46px, chevron; opens [history](riwayat-akses.md) |
| Status notice | `#faf5ee` box, radius 12px, 13px |
| Account note | Eligibility 12px, location note 10px, "Muat ulang akses" link |
| Footer | "ARSITA · RSUP Dr. Sitanala", 9px |

## Primary button

| State | Label |
| --- | --- |
| Before first scan | Mulai Scan (the HTML says "Scan QR SIMRS" until the script runs) |
| After an attempt | Scan Lagi |
| Not eligible or busy | Disabled |

## States

| State | Notice |
| --- | --- |
| Loading | "Memeriksa akses akun Anda…" |
| Eligible | "Tekan Mulai Scan, lalu arahkan kamera ke QR Akses SIMRS." |
| Password-only doctor | Explains direct login; scanning optional |
| Not eligible | Server message; button disabled |
| Approved | Result card "Akses SIMRS disetujui" with module and user, popup, then `scan.html` after 2.2s |

When not eligible the same message appears in both the status notice and the account note.

## Hidden on purpose

The tolerance card ("Penggunaan Bantuan Login") is in the markup inside a `display:none` wrapper. It is kept, not removed.

## Data

`GET simrs_access/me`. Session errors clear the token and return to login.
