# What the app needs from the REST API

A checklist for the meeting with the backend developers. Nothing here is decided yet.

## Basics
- OpenAPI file, staging URL, test accounts
- HTTPS with a certificate chain trusted by Android 5.0 (test it on a real device or emulator)
- Real HTTP status codes plus a stable error `code` and a message in Indonesian
- Times as ISO 8601 with offset; pagination for long lists
- Versioned paths (`/v1`): installed apps update slowly

## Security
- Sign-in method; rate limiting and lock-out for PIN attempts
- Expiring tokens, refresh, revocation
- Device binding: what identifies a device, and how an admin resets it (including web users who move
  to the app, and reinstalls)

## Attendance
- QR content stays opaque to the app
- Location fields expected, how mocked or poor fixes are judged, what gets an account blocked
- Safe handling of a repeated submit (idempotency key)

## Anti fake GPS (the server has the final say)
- Accept and store per attempt: latitude, longitude, accuracy, fix time, `isMocked`,
  `developerOptions`, `adbEnabled`, `mockLocationSwitch` (each may be unknown), Android version, app
  version, device ID
- An endpoint to report attempts the app itself rejected, so they can be reviewed
- Check the geofence, single-use short-lived QR, impossible travel speed and repeated identical
  coordinates on the server; compare against server time
- Flag for review by default; say who reviews, and how an employee appeals a wrong flag
- Tell employees what location and device data is stored, and for how long

## Features to cover (parity with the web app)
Sign-in, change PIN, QR check-in/out, today's status, history, monthly schedule, leave requests,
profile and photo, payslip, doctor access to SIMRS by QR.
