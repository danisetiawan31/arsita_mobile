# ARSITA Mobile: development plan

## Goal

An Android app for hospital employees that looks like the current web app (`../Design/`) and works against
the Rust API (`../docs/api-contract.md`). Where the two disagree about **data**, the API wins. Where they
disagree about **looks**, the design wins, except for the fixes in `../rules/ui-design.md`.

## Target

| Item | Decision |
| --- | --- |
| Android | 5.0 (API 21) and newer. Main target. |
| iOS | Later, same codebase. See phase 8. |
| SDK | Flutter 3.32.8, Dart 3.8.1 |
| Backend | Rust REST API. Test server available; production not yet |
| Architecture | Official Flutter guide: views, view models, repositories, services (already set up) |
| Packages | Added when a phase needs them, pinned (`../docs/compatibility.md`) |

## Phases

| # | Phase | Result | Done |
| --- | --- | --- | --- |
| 0, 1, 1b, 1c | Starter, foundation, location integrity, gate and scan simulator | Exists | yes |
| 2 | [API foundation](02-api-foundation.md) | The app can talk to the server | |
| 3 | [Design system and shell](03-design-shell.md) | Theme, header, bottom navigation | |
| 3b | [Sign-in](03b-sign-in.md) | PIN login, session, device binding | |
| 4 | [QR attendance](04-attendance.md) | **The core: home and real scanning** | |
| 5 | [History and schedule](05-records.md) | Two calendars | |
| 5b | [Leave](05b-leave.md) | Request, list, cancel | |
| 6 | [Account and payslip](06-account-payslip.md) | Profile, logout, payslip entry | |
| 7 | [Android release](07-release-android.md) | Signed build | |
| 8 | [iOS](08-ios.md) | Later | |

Run them in this order. 5, 5b and 6 depend only on 3b, so they may be swapped.

**First useful milestone: the end of phase 4** (sign in and record attendance). Pilot it with a few
employees before building the rest.

## How the app is put together

    ui/ (view + view model per feature)
      -> domain/use_cases/            only where two repositories or a business rule are involved
        -> data/repositories/         abstract; `Remote...` for the server, `Fake...` for demo and tests
          -> data/services/           ApiClient, LocationService, secure storage, device ID

- `lib/main.dart`: real server. `lib/main_development.dart`: fakes, DEMO banner, no server needed.
  Every feature works in both.
- Router order: integrity gate first (it overrides everything), then session, then the screen.
- Every phase keeps the anti fake GPS behaviour of phase 1c.

## Definition of done (every phase)

- `tool/verify.sh` passes
- New behaviour has tests; screens have the small-screen test from `../rules/ui-design.md`
- Compared by eye with the screenshots in `../Design/screenshots/`
- Runs on a real phone against the test server. Android 5.0 runtime: checked, or written down as unchecked
- A short report in `../reports/YYYY-MM-DD_phase-N-report.md`
- Stop for human review. Commit only when asked

## Running against the server

The server address and test account are never committed. Copy `env/dev.example.json` to `env/dev.json`
(ignored by git; created in phase 2), then:

    tool/flutterw run --dart-define-from-file=env/dev.json

The phone must reach the server's network. Do not run `git add -f` on `env/` or on the raw API documents.

## Using this with Antigravity

Open the repository root as the workspace. One phase per conversation:

    /run-phase 2

Approve the task list it shows, review the diff and try the app before the next phase.

## Decisions

Defaults are chosen so work is not blocked. Change them here before the phase that uses them.

| # | Question | Default | Phase |
| --- | --- | --- | --- |
| D1 | Device ID | Android `ANDROID_ID`: survives reinstall, so fewer SDM resets. Alternative: random UUID in secure storage (more private, changes on reinstall) | 3b |
| D2 | Features the API lacks | As in `../docs/api-requirements.md` | 3–6 |
| D3 | Hospital logo and building photo in a public repository | Include; get the hospital's permission first | 3 |
| D4 | Dark mode | None | 3 |
| D5 | Application ID | `net.rsupdrsitanala.arsita`. If a Play listing exists, its ID **and** signing key must be reused | 7 |
| D6 | Distribution | Play Store, direct APK, or both: open | 7 |

Still open: who really uses Android 5–6 (keeping API 21 freezes the SDK), and whether the app needs
background location tracking as the web has (extra Play review; not in this plan).

## Risks

| Risk | Effect | Response |
| --- | --- | --- |
| QR lives 15 s and a GPS fix is slow indoors | Scans fail | Start locating when the camera opens (phase 4) |
| No valid QR to test with | Core feature unproven | Ask the Rust team before phase 4 |
| Device binding rejects employees after a new phone | Cannot clock in | D1; SDM must have a reset process before the pilot |
| Test server is HTTP; Android 5 has an old TLS root store | Production unreachable on old phones | Test HTTPS on API 21 as soon as a URL exists |
| Frozen SDK for API 21 | No engine fixes, old packages | Pin versions; `tool/verify.sh` after every change |
| Works in build, fails on old phone | Found only by users | Camera, GPS and storage on a real Android 5/6 phone before the pilot |
