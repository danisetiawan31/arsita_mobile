# Phase 7: Android release

Before you start: phases 3–6, the open decisions in `README.md`, a production API, and every
"real repositories" box in phases 3–6 ticked.

- [ ] `main.dart` uses the real repositories: no fake data or DEMO banner in a release
- [ ] App icon and splash screen
- [ ] Signing per https://docs.flutter.dev/deployment/android (`android/key.properties`, never committed;
      keep a backup of the keystore outside this machine)
- [ ] `INTERNET` permission in the **main** manifest (the template only has it for debug)
- [ ] `tool/flutterw build appbundle --release --obfuscate --split-debug-info=build/symbols`
- [ ] Check 16 KB page alignment (required by Play for API 35+ targets) and the current target API rule
- [ ] Privacy policy and Play data-safety form (location, camera, personal data)
- [ ] TLS: confirm the server chain is trusted on Android 5.0 and 6.0

Accept: a signed build installs and works on API 21 and on the newest Android; internal testing track
first, then staged rollout.
