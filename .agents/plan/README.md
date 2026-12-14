# ARSITA Mobile: development plan

## Target

| Item | Decision |
| --- | --- |
| Android | 5.0 (API 21) and newer. Main target. |
| iOS | Later, same codebase. See the constraint in phase 8. |
| SDK | Flutter 3.32.8, Dart 3.8.1 |
| Backend | Rust REST API (teammates, in development). The app never calls the web system directly. |
| Architecture | Official Flutter guide: MVVM, repositories, services |
| Packages | Added when a phase needs them (`../docs/compatibility.md`) |

## Phases

| # | Phase | Needs the real API? |
| --- | --- | --- |
| 0 | [Starter project](00-starter.md) | No |
| 1 | [App foundation](01-foundation.md) | No |
| 1b | [Location integrity (anti fake GPS)](01b-location-integrity.md) | No |
| 1c | [Fake GPS gate and scan simulator](01c-gate-and-scan-simulator.md) **next** | No |
| 2 | [API contract](02-api-contract.md) | Agreement with the Rust team |
| 3 | [Sign-in](03-auth.md) | Fake first |
| 4 | [QR attendance](04-attendance.md) | Fake first |
| 5 | [History, schedule, leave](05-records.md) | Fake first |
| 6 | [Profile, payslip, doctor access](06-profile-payslip-simrs.md) | Fake first |
| 7 | [Android release](07-release-android.md) | Yes |
| 8 | [iOS](08-ios.md) | Yes |

Phase 2 runs in parallel with 1 and 3–6. A feature is built against a fake repository, so work never
waits for the backend; the real implementation is swapped in when the endpoint exists.

## Definition of done (every phase)

- `tool/verify.sh` passes
- New behaviour has tests, and runs on Android 5.0 (emulator or phone)
- The phase's boxes are ticked only for what was checked, then reviewed by a human and committed

## Risks

| Risk | Effect | Response |
| --- | --- | --- |
| Rust API late or changing | Features cannot go live | Fake repositories; agree the contract early (phase 2) |
| Frozen SDK for API 21 | No engine fixes, old packages | Review who still uses Android 5-6 before phase 4 and before iOS |
| A package update raises the minimum Android version | App stops installing on old phones | Pin versions; `tool/verify.sh` after every change |
| Old TLS root store on Android 5 | App cannot reach the server | Test HTTPS against staging on API 21 in phase 2 |
| Works in build, fails on old phone | Found only by users | Test camera, GPS and storage on a real Android 5/6 phone |

## Using this with Antigravity

Open the repository root as the workspace. Rules in `.agents/` load by themselves. Then, one phase per
conversation:

```
/run-phase 1
```

Review the diff and try the app before starting the next phase.

## Open decisions (answer before phase 7 at the latest)

1. **Application ID.** The starter uses `net.rsupdrsitanala.arsita`. The web app tells Android users to
   "use the app from Play Store". If a listing already exists, its ID **and** signing key must be reused.
   An ID cannot change after publishing.
2. **Who really has Android 5–6?** Keeping API 21 freezes the SDK (see `../docs/compatibility.md`).
3. **Distribution:** Play Store, direct APK, or both.
4. **Location tracking:** the web system has it. Background location needs extra Play review.
