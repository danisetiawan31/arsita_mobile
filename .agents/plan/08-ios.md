# Phase 8: iOS (later)

**Constraint to plan for.** Apps built with the iOS 27 SDK (Xcode 27) must use the UIScene life cycle or
they fail to launch. Flutter supports it from 3.38, but 3.38 cannot support Android 5.0.
Source: https://docs.flutter.dev/release/breaking-changes/uiscenedelegate

Choose before starting:

| Option | Effect |
| --- | --- |
| A. Drop Android 5/6 and upgrade Flutter (recommended if few people use it) | One SDK, current plugins, simplest |
| B. Keep 3.32.8 and migrate UIScene by hand | Not supported by this SDK; fragile |
| C. Build Android with 3.32.8 and iOS with a newer SDK | Code and packages must work on both; twice the testing |

- [ ] Get a Mac with Xcode and an Apple Developer account
- [ ] Camera and location usage texts in `Info.plist`
- [ ] Run on a real iPhone; TestFlight
