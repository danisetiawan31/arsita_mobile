# Phase 5: history and schedule

Goal: the two calendars.

Before you start: phase 3b. Read `../Design/03-riwayat/` and `04-jadwal/`.

## Tasks

- [ ] `ui/core/widgets/month_grid.dart`: Sunday-first grid used by both calendars, 4–6 weeks, month bar
      with arrows, and the period picker
- [ ] `ScheduleRepository` (month) and `LeaveRepository.list()` (read only here), remote and fake; extend
      `AttendanceRepository` with the month's history (follow `has_more`, `per_page=100`) and summary
- [ ] `domain/use_cases/build_attendance_month_use_case.dart`: pure function from history, schedule, leave
      and server date to one state per day
- [ ] Riwayat: month bar, summary card (`days_present`), legend, leave chips, grid, day detail, 28 July mark
- [ ] Jadwal: month bar, legend, grid, day detail; approved leave laid over the schedule
- [ ] Loading, error with retry, and empty month. A stale response for another month is ignored
- [ ] Holidays are **not** shown (no endpoint; no third-party calls)

## Attendance rules (web behaviour; confirm with the Rust team)

- Fetch history to the 1st of the next month, so a night shift on the last day finds its check-out
- A day belongs to its **check-in** date; pair each `masuk` with the next `pulang`
- Late: check-in 1–240 minutes after the shift start from the schedule. No schedule, not late
- No `pulang`, or `auto_closed`: missing check-out. Today's open shift is not "missing" yet
- Two shifts in a day: one cell; the detail lists both
- Cell priority: attendance, leave, anniversary, Sunday, future, past without record
- Shift label: "Shift N" until names are known; `null` on a Friday is "Jumat"

## Tests

The use case, table driven: on time, late by 1, 240 and 241 minutes, night shift across months, missing
check-out, auto closed, two shifts, each leave status, today, future. Widgets at small size.

## Accept

`tool/verify.sh` passes. Human: compare a month of a test account with the web or the database.
