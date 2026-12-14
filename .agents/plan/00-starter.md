# Phase 0: starter project

Generated with `flutter create` for Android and iOS, then configured for API 21.

- [x] One starter screen in `lib/main.dart`
- [x] `minSdk 21`, `compileSdk`/`targetSdk` 36, application ID, app name
- [x] Gradle heap lowered from the template's 8 GB
- [x] `tool/flutterw` and `tool/verify.sh`
- [ ] Human: make the first commit, so later changes can be reviewed as a diff
- [ ] Human: set up an Android 5.0 target (a real phone, or the emulator below)
- [ ] Human: run the starter on it

Emulator (about 1 GB to download):

    sdkmanager "emulator" "system-images;android-21;default;x86_64"
    avdmanager create avd -n arsita_api21 -k "system-images;android-21;default;x86_64"
    "$ANDROID_HOME/emulator/emulator" -avd arsita_api21

Check: `tool/verify.sh`, then `tool/flutterw run` shows the starter screen.
