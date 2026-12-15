# Phase 7: Android release

Before you start: phases 2–6, decisions D5 and D6, a production **HTTPS** API, and an SDM process for
resetting device bindings.

## Tasks

- [ ] App icon and splash screen from the logo
- [ ] Signing per https://docs.flutter.dev/deployment/android (`android/key.properties`, never committed;
      keep a backup of the keystore outside this machine). `ANDROID_ID` depends on the signing key: once
      employees are bound, changing the key unbinds everyone
- [ ] Release build gets the server URL from an ignored env file; no `DEVICE_ID`, `TEST_PIN`, demo data or
      debug routes in it
- [ ] `tool/flutterw build appbundle --release --obfuscate --split-debug-info=build/symbols`
      (keep the symbols). On the NTFS machine build a copy on the home partition, as `verify.sh` does
- [ ] Check 16 KB page alignment (required by Play for API 35+ targets) and the current target API rule
- [ ] Privacy policy and Play data-safety form (location, camera, personal data, device ID)
- [ ] TLS: confirm the production chain is trusted on Android 5.0 and 6.0
- [ ] Security pass: no token or PIN in logs, storage cleared on sign-out, `allowBackup=false`

## Accept

A signed build installs and works on API 21 and on the newest Android. Pilot group first (or the internal
testing track), then staged rollout.
