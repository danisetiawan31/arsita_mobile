# Gaps and questions for the Rust team

The API now exists (`api-contract.md`). This is what the design needs and the API does not yet give.
Until an item is answered, the app uses the "Meanwhile" behaviour. **Do not invent endpoints.**

## Missing features

| Design feature | Missing from the API | Meanwhile |
| --- | --- | --- |
| Profile photo (header, edit) | get, upload, delete photo | Person icon |
| Edit profile and SIP | update profile | Read-only profile from `/v1/me` |
| Reset PIN | change PIN | "Hubungi SDM" dialog |
| Akses SIMRS (doctors) | all of it | Hidden |
| Slip gaji | 501 until payroll is defined | Month and PIN entry, then "belum tersedia" |
| National holidays | holiday list | Not shown. The app does not call third-party holiday APIs |

## Questions

1. What are the values of history `type`, and of `provider`? Which shift name is each `shift` number?
2. Should an `auto_closed` check-out count as a missing check-out?
3. Is "late" 1–240 minutes after shift start (the web rule)? Can the server return it, so the app does
   not calculate it?
4. When the app detects a fake GPS it does not submit. Should it send `is_mock: true` anyway so the
   server records it, or is there an endpoint for reports?
5. Can the app send `developerOptions`, `adbEnabled`, Android version and app version for review?
6. Employees already using the web: are they device-bound already? How does SDM reset a binding after a
   new phone or a factory reset?
7. How do we get a valid QR to test with (QR screen or generator for the test database)?
8. Production: HTTPS URL, with a certificate chain that Android 5.0 trusts. The test server is plain HTTP.
9. May `api-contract.md` be published in a public repository?
