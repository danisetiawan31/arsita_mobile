# Foundations

Shared visual language. Screen documents only repeat a value when it differs.

## Colour

No CSS variables in `scan.html` or `index.html`; values are written inline. `scan_simrs.css` does define variables in `:root`.

### Brand browns (scan.html, account.css)

| Role | Value |
| --- | --- |
| Primary | `#7a3b12` |
| Primary dark | `#5a2d12` (headings, strong text) |
| Accent end of gradient | `#a16207` (`#a14d09` in payslip and period picker) |
| Header / nav base | `#793b02` |
| Body text in dialogs | `#4b2a16`, `#432916`, `#392b20` |
| Muted text | `#9a7256`, `#62462f`, `#806650` |
| Field border | `#ddc9b7` |
| Soft border | `#ead8c7`, `rgba(121,59,2,.12–.18)` |
| Soft fill | `#f7f1eb`, `#efe7df`, `#fffaf5` |

Primary gradient: `linear-gradient(135deg, #7a3b12, #a16207)`. Dialog header gradient: `linear-gradient(135deg, #5a2d12, #7a3b12)`.

### Status

| Meaning | Gradient / value |
| --- | --- |
| Complete, success, retry | `#15803d → #22c55e` |
| Late | `#c2410c → #fb923c` |
| Incomplete | `#1d4ed8 → #3b82f6` (schedule work day ends `#60a5fa`) |
| Warning, location error | `#d97706 → #f59e0b` |
| Destructive | `#991b1b → #ef4444` |
| Sunday / holiday text | `#dc2626` / `#be123c` |
| Start scan button | flat `#008000` |
| Stop scan button | flat `#ff0000` |
| Disabled / complete button | flat `#808080` at 50% |

Leave-type colours are listed in [Riwayat calendar](03-riwayat/calendar.md#leave-types).

### Other palettes

- **Login** (`index.html`): its own palette. Badge `#8B5E3C → #A47148`, spinner `#2563eb`, neutral greys.
- **Akses SIMRS** (`scan_simrs.css`): `--brown #793b17`, `--brown-dark #4e2611`, `--brown-soft #a96836`, `--gold #a86b2b`, `--ink #39291f`, `--muted #927761`, `--border #edddcf`, `--background #fbf7f1`, `--green #237453`, `--red #aa3e31`.

## Typography

| Surface | Family |
| --- | --- |
| scan.html | `Inter, sans-serif`. Inter is not loaded as a web font, so iOS uses its fallback |
| Login | `Inter, system-ui, Arial` |
| Akses SIMRS | `Inter, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif` |
| Most `<button>`, some inputs | Arial (from `css/style.css` or the browser default) |
| Daily quote | `Georgia, "Times New Roman", serif` |

Scale in use: dialog title 18–20px/900 · header name 16.5px/900 · body 13–14px · labels 11–13px/700–900 · captions 8–10px/700–900. Weight 900 is very common.

## Shape and elevation

| Element | Radius | Shadow |
| --- | --- | --- |
| Dialog | 18–24px | `0 18px 45px rgba(40,20,8,.35)` or `0 22px 70px rgba(51,28,13,.25)` |
| Card | 14–19px | `0 5px 14px rgba(90,45,18,.08)` |
| Button | 11–18px | `0 7px 16px rgba(90,45,18,.16)` on primary |
| Field | 10–14px | optional `0 4px 12px rgba(121,59,2,.05)` |
| Calendar cell | 12–13px | `0 5px 12px rgba(90,45,18,.11)` |
| Pill / badge | 999px | none |

## Buttons

| Type | Spec |
| --- | --- |
| Primary | Brown gradient, white, 700–900, height 38–44px |
| Dismiss ("Tutup") | Solid `#7a3b12`, white (schedule, history, reset) **or** `#f7f1eb` fill with brown text (leave, payslip) |
| Destructive | Red gradient |
| Base fallback | `css/style.css`: 100% width, `#2563eb`, radius 6px. Any unstyled button shows this blue |

## Overlays

All dialogs are centred cards over a dimmed, often blurred, backdrop.

| Layer | z-index |
| --- | --- |
| Account dialogs | 20000 |
| Toast | 9999 |
| Camera fullscreen | 5000 (SIMRS camera 1000) |
| Slip preview | 1200 |
| Header | 1100 |
| Popups (`.popup-overlay`) | 1000, backdrop `rgba(35,20,12,.72)`, blur 3px |
| Bottom nav | 999 |

Popups close with "Tutup" or a tap on the backdrop.

## Toast

`scan.js` `showNotif()`. Slides from `top:-60px` to `top:20px`, centred, 0.4s, removed after 2.5s. Icon plus text, bold white. The base colours in `css/style.css` are success `#28a745`, error `#dc3545`, info `#007bff`; `scan.html` overrides parts of this.

## Dialogs (SweetAlert2)

Loaded from `cdn.jsdelivr.net/npm/sweetalert2@11` (major version only, not pinned).

| Themed | Unthemed (default white, purple `#7066e0` button) |
| --- | --- |
| Pengajuan chooser, logout, profile reminder, period picker, account alerts | Login result, scan-page warnings, leave form messages, payslip errors, Reset PIN, cancel leave |

The chooser does not set `cancelButtonText`, so it reads "Cancel" in an Indonesian UI.

## Icons

Font Awesome 6.5.0 solid/regular from cdnjs. Holidays and special days use emoji or PNGs from `assets/icon/` (`natal`, `yesus`, `pancasila`). The login page uses no icon font.

## Motion

| Motion | Where |
| --- | --- |
| Laser sweep | Camera frame |
| QR shrinking away, guide chip drop, frame pulse | Camera opening (about 1s) |
| Spinner, progress bar, dots | Sending feedback |
| Press `scale(.95)` | Bottom nav |
| Hover lift 2px | Login keys |

`prefers-reduced-motion` is handled for the camera animations and in the SIMRS stylesheet.

## Language

UI text is Indonesian, with date and time formatted `id-ID`. The clock is labelled WIB. Exceptions: the platform gate message and "Cancel" in the chooser.

## Accessibility gaps

- Text down to 7.8px (zoom hint), 8–9px in badges, legends and the status hint.
- Login keys are `div`s with `onclick`: no button role, no keyboard focus.
- History and schedule day cells are clickable `div`s.
- The account dialogs are the good example to follow: `role="dialog"`, focus trap, Escape, focus return.
