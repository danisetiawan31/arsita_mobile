---
trigger: glob
description: Architecture and Dart conventions from the official Flutter docs
globs: lib/**/*.dart, test/**/*.dart, testing/**/*.dart, integration_test/**/*.dart
---

# Code conventions

Source: https://docs.flutter.dev/app-architecture/recommendations

- Layers: `ui/` (view + view model per feature), `data/` (repositories, services), `domain/models/`.
- Views hold no logic. View models extend `ChangeNotifier` and expose `Command` objects for user events.
- Repositories are abstract classes and the source of truth. They never call each other.
- Services wrap one data source each and keep no state.
- Fallible calls return `Result<T>`; do not throw across layers.
- Dependency injection with `provider`, navigation with `go_router`.
- Models are immutable.
- Each repository has a fake for development and tests. Every view model and repository has tests.
- Import `package:flutter/material.dart`. Newer samples import `material_ui`, which this SDK lacks.
- Do not use APIs added after Flutter 3.32 / Dart 3.8.
