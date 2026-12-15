# ARSITA REST API contract (app view)

Taken from the Rust team's documentation (server commit `0ac9d8d`). Server address, PINs and device IDs
are left out on purpose: this repository is public. **Ask the Rust team before committing this file.**

When the server and this file disagree, stop and report it. Do not guess a field or add an endpoint.

## Conventions

- JSON. `POST` sends `Content-Type: application/json`.
- All `/v1` routes except login need `Authorization: Bearer <token>` **and** `X-Device-Id` (the
  `device_id` used at login).
- Identity always comes from the session. Never send an employee ID.
- Times are server local time (WIB, UTC+7) as ISO 8601 **without a zone**: `2026-12-14T08:00:00`.
  `DateTime.parse` would read them in the phone's zone, which is wrong. Parse them as UTC+7.
- Errors: `{"code": "...", "message": "...", "retry_after_seconds": null}`. Branch on `code`, show `message`.

## Endpoints

| Method and path | Request | Success |
| --- | --- | --- |
| `GET /health` (no auth) | – | `{status, writes_enabled}` |
| `GET /ready` (no auth) | – | `{status, writes_enabled, staff_schema:{ready, missing_tables, missing_columns}}` |
| `POST /v1/login` (no auth) | `{pin, device_id}`; `device_id` 1–100 ASCII, no spaces | `{token, expires_at}` |
| `GET /v1/session` | – | `{karyawan_id, expires_at}` |
| `DELETE /v1/session` | – | `{status:"ok"}` |
| `GET /v1/me` | – | `{id, name, nip, active, division:{id,name}, device:{bound,id}}` |
| `GET /v1/schedule?from&to` | dates `YYYY-MM-DD`, at most 366 days | `{days:[{date, source, shifts:[{shift, start, end}]}]}` |
| `GET /v1/schedule/today` | – | `{status, open_since, last_scan, earliest_checkout, schedule:{date, source, shifts}}` |
| `GET /v1/locations` | – | `{locations:[{id, name, lat, lng, radius}]}` |
| `POST /v1/attendance/scan` | see below | see below |
| `GET /v1/attendance/summary?from&to` | at most 366 days | `{days:[{date, first_in, scheduled_end}], days_present}` |
| `GET /v1/attendance/history?from&to&page&per_page` | `per_page` 1–100, default 20 | `{records:[{id, scanned_at, status, type, auto_closed}], page, per_page, has_more}`, newest first |
| `GET /v1/leave/types` | – | `{types:["Tahunan","Melahirkan","Sakit","Izin","Haji","Umroh","Dinas Luar"]}` |
| `GET /v1/leave` | – | `{requests:[{id, type, start_date, end_date, reason, status, rejection_reason, created_at}]}`, newest first |
| `POST /v1/leave` | `{type, start_date, end_date, reason}` | `{id, status:"Menunggu"}` |
| `POST /v1/leave/{id}/cancel` | no body | pending becomes `Dibatalkan` |
| `POST /v1/payslip` | `{period:"YYYY-MM", pin}` | **not built yet: answers 501 `PAYROLL_PENDING`** |

Values: `schedule/today.status` is `belum`, `sudah masuk` or `sudah pulang`. History `status` is `masuk` or
`pulang`. Leave `status` is `Menunggu`, `Disetujui`, `Ditolak` or `Dibatalkan`. `source` is `individu` or
`divisi`. `shift` is `null` on the special Friday range. Night shifts end on the next date.

### Scan

    {"token": "<QR text, unchanged>", "scan_id": "<uuid per QR read>",
     "lat": 0.0, "lng": 0.0, "accuracy": 10, "provider": "gps", "is_mock": false}

    {"attendance_id": 1, "status": "masuk", "scanned_at": "...", "auto_closed": false,
     "message": "Masuk berhasil", "retry_after_seconds": 30}

- The QR is valid for **15 seconds**, for one employee.
- Resending an **identical** body is safe (idempotent). The server decides in or out.
- 30 s between scans. At least 3 h between check-in and check-out.
- Forgotten check-out: more than 13 h after the scheduled end, a scan only closes the old shift
  (`auto_closed: true`). The employee scans again to check in.
- Two shifts in one day are allowed; the summary counts one day of attendance.

## Sessions and devices

- A session lasts 7 days, absolute, no refresh. Logging in revokes the previous session.
- The account binds to the first `device_id` that logs in. Only HR (SDM) can reset it.
- No self-service PIN reset or change.
- Login is limited to 5 failures per device in 15 minutes and 100 per IP address.

## Error codes

| HTTP | Code | App behaviour |
| --- | --- | --- |
| 400 | `INVALID_INPUT` | Show message, fix the input |
| 400/422 | `INVALID_REQUEST` | App bug: generic message |
| 401 | `SESSION_EXPIRED` | Clear session, go to login |
| 401 | `INVALID_PIN` | Show on login or payslip; suggest contacting SDM. **Must not** sign the user out |
| 403 | `DEVICE_MISMATCH` | Explain that the account is bound to another phone; contact SDM; sign out |
| 403 | `INVALID_QR` | "QR is not an ARSITA code", allow rescan |
| 403 | `OUTSIDE_RADIUS` | Ask to move closer |
| 403 | `LOCATION_INACTIVE` | Show message |
| 403 | `GPS_BLOCKED` | Show message, contact SDM |
| 404 | `LEAVE_NOT_PENDING` | Refresh the list |
| 404/405 | `NOT_FOUND`, `METHOD_NOT_ALLOWED` | App bug: generic message |
| 409 | `QR_USED`, `QR_INACTIVE` | Reopen the camera for the next QR |
| 409 | `SCAN_COOLDOWN`, `MIN_WORK` | Countdown from `retry_after_seconds` |
| 409 | `LEAVE_OVERLAP` | Show message, keep the form |
| 415 | `UNSUPPORTED_MEDIA_TYPE` | App bug |
| 429 | `PIN_LIMIT` | Disable the keypad for `retry_after_seconds` |
| 501 | `PAYROLL_PENDING` | "Slip gaji belum tersedia" |
| 503 | `UNAVAILABLE`, `READ_ONLY`, `TX_DEADLOCK`, `LEAVE_SCHEMA_PENDING` | Show message, allow retry |

## Observed on test server (phase 2 smoke run)

- `open_since` and `last_scan` when not null: ISO 8601 WIB string (`"string"`), same timestamp format as `scanned_at`.
- `attendance/summary.days[].scheduled_end`: nullable (`"null"` observed when no shift end applies).
- History `type`: `"auto"` observed for QR scan entries.
- `shift` numbers: `1` (`07:30–14:30`, Pagi), `2` (`14:30–21:30`, Sore), `3` (`21:30–07:30`, Malam), `null` (`07:30–16:30`, Friday/non-shift).
- `provider`: `"gps"` in scan examples; other values not yet tested via live scan POST.
