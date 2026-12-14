#!/usr/bin/env bash
# Format check, analysis, tests and a release APK that must still declare Android API 21.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
flutter="$root/tool/flutterw"
dart="${ARSITA_FLUTTER_HOME:-$HOME/develop/flutter-3.32.8}/bin/dart"

"$flutter" pub get
"$dart" format --output=none --set-exit-if-changed lib test
"$flutter" analyze
"$flutter" test

# Gradle builds are memory hungry, and NTFS is risky for them on the main machine:
# build a copy on the home partition instead.
if [ "$(findmnt -no FSTYPE -T "$root" 2>/dev/null || true)" = ntfs ]; then
  copy="$HOME/.cache/arsita-build"
  mkdir -p "$copy"
  find "$copy" -mindepth 1 -maxdepth 1 ! -name build -exec rm -rf {} +
  tar --exclude=./.git --exclude=./.agents --exclude=./build --exclude=./.dart_tool \
      --exclude=./android/.gradle --exclude=./android/local.properties -cf - . | tar -xf - -C "$copy"
  cd "$copy"
  "$flutter" pub get
fi

"$flutter" build apk --release

sdk="${ANDROID_HOME:-$HOME/Android/Sdk}"
aapt="$(ls -d "$sdk"/build-tools/*/aapt | sort -V | tail -1)"
apk=build/app/outputs/flutter-apk/app-release.apk
if ! "$aapt" dump badging "$apk" | grep -q "^sdkVersion:'21'"; then
  echo "FAIL: the APK no longer declares minSdk 21." >&2
  exit 1
fi
echo "OK: $PWD/$apk supports Android API 21 and newer."
