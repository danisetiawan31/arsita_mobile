# ARSITA Mobile

Employee attendance app for a hospital: the mobile counterpart of the web system in `../Web/`.

```
Mobile app (this repo)  ->  REST API (Rust, by teammates)  ->  Web system (../Web/)
```

- API: `docs/api-contract.md` (what exists) and `docs/api-requirements.md` (what is missing)
- UI: `Design/README.md`, with `rules/ui-design.md`

The app talks **only** to the Rust REST API. Never call the PHP system in `../Web/` or its database.
`../Web/` is a read-only reference for how features behave; do not copy endpoints or code from it.

## Fixed requirements

- Android first, minimum **Android 5.0 (API 21)**. iOS later, from the same codebase.
- **Flutter 3.32.8** (Dart 3.8.1). It is the last line that supports API 21. Never run `flutter upgrade`
  on it, and never raise `minSdk`. Run Flutter through `tool/flutterw`, not the `flutter` on `PATH`.
- UI text is Indonesian. Code, comments and commits are English.

## How to work

1. Read `plan/README.md`, then only the phase you were asked to do.
2. Follow the official Flutter docs: https://docs.flutter.dev/app-architecture
3. Before adding or upgrading any package, read `docs/compatibility.md`.
4. A task is done when `tool/verify.sh` passes and the phase's acceptance checks are met.
   Report what you could not check; never mark it as passed.
5. Stop at the end of each phase for human review. Commit or push only when asked.

## Safety

- The GitHub repository is public: no secrets, server addresses, real PINs or employee data in it.
- On the main Linux machine this repo sits on an NTFS drive where a killed or out-of-memory process can
  flip the drive read-only. Do not kill running builds, keep the Gradle heap limit, and build the APK
  with `tool/verify.sh` (it builds on the home partition).
