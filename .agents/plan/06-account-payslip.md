# Phase 6: account and payslip

Goal: finish the menu, honestly, with what the API has.

Before you start: phase 3b. Read `../Design/05-akun/menu.md`, `07-slip-gaji/period.md` and
`../docs/api-requirements.md`.

## Tasks

- [ ] Account menu: **Profil**, **Reset PIN**, **Logout**. No "Akses SIMRS"
- [ ] Profile, read only: name, NIP, division, account status, bound device ID, app version, and
      "Untuk mengubah data, hubungi SDM"
- [ ] Reset PIN: information dialog "hubungi SDM"
- [ ] Payslip: NIP (read only), month and year, then ask for the PIN **every time** (6 digits, same keypad
      as login), `POST /v1/payslip`
- [ ] `PAYROLL_PENDING` shows "Slip gaji belum tersedia". `INVALID_PIN` stays on this dialog and does not
      sign out. Keep the PIN in memory only for the request

No preview or PDF viewer yet: the API has no success response to build against.

## Tests

Each payslip error; PIN cleared after every attempt and on close; `INVALID_PIN` keeps the session.

## Accept

`tool/verify.sh` passes.
