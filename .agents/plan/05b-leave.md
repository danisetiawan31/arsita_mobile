# Phase 5b: leave (Pengajuan)

Goal: send, see and cancel a leave request.

Before you start: phase 3b. Read `../Design/06-pengajuan/`.

## Tasks

- [ ] `LeaveRepository`: `types()`, `list()`, `submit()`, `cancel(id)`; remote and fake (extend phase 5's
      if it exists)
- [ ] Chooser: "Cuti / Izin", "Manual", "Batal"
- [ ] Manual attendance: information dialog only
- [ ] Form: types from the server, start and end date (past allowed, end not before start), reason.
      "Ajukan" is the primary button; "Lihat Riwayat Pengajuan" is secondary (the web makes them look alike)
- [ ] History: year filter, cards, status badges including `Dibatalkan`
- [ ] Detail: type, dates, status, reason, rejection reason; "Batalkan Pengajuan" only for `Menunggu`,
      with confirmation
- [ ] Disable buttons while sending. Never submit again automatically: after a timeout, reload the list and
      tell the user to check it before retrying
- [ ] `LEAVE_OVERLAP` keeps the form filled; `LEAVE_NOT_PENDING` reloads the list

## Tests

Validation, each error code, double tap submits once, cancel flow, empty and error states, long reason
text, small screen with the keyboard open.

## Accept

`tool/verify.sh` passes. Human: submit, see it, cancel it, on the test server.
