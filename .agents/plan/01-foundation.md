# Phase 1: app foundation

Goal: the empty skeleton every feature builds on. No business features.

Before you start: phase 0. Read https://docs.flutter.dev/app-architecture/case-study and the Compass
sample (https://github.com/flutter/samples/tree/main/compass_app).

- [x] Add `provider`, `go_router`
- [x] Folders: `lib/{config,routing,utils,domain/models,data/{services,repositories},ui/{core,<feature>}}`,
      `testing/fakes/`, `test/` mirroring `lib/`
- [x] `utils/result.dart` and `utils/command.dart` from the Compass sample (keep the licence header),
      as in https://docs.flutter.dev/app-architecture/design-patterns/result and `.../command`
- [x] `lib/app.dart` (`MaterialApp.router`), `main.dart`, `main_development.dart`, `config/dependencies.dart`
- [x] Create the `GoRouter` once (in `State`), not in `build`
- [x] Theme (Material 3, light and dark) and shared loading, error and empty widgets
- [x] Indonesian Material localisation with `flutter_localizations`
- [x] A visible "DEMO" banner whenever fake repositories are in use

Accept: app starts to a placeholder home screen; tests cover `Command` and the router;
`tool/verify.sh` passes; verified on an API 21 emulator.
