#!/usr/bin/env bash
# Format check, analysis, tests, leak check, and a release APK that declares Android API 21 + INTERNET.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
flutter="$root/tool/flutterw"
dart="${ARSITA_FLUTTER_HOME:-$HOME/develop/flutter-3.32.8}/bin/dart"

# Refuse tracked or unignored files that contain private network IPv4 addresses.
private_ip_pattern='(^|[^0-9])(10\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|172\.(1[6-9]|2[0-9]|3[0-1])\.[0-9]{1,3}\.[0-9]{1,3}|192\.168\.[0-9]{1,3}\.[0-9]{1,3})([^0-9]|$)'
if git ls-files -co --exclude-standard -z | xargs -0 -r grep -snIE "$private_ip_pattern" >&2; then
  echo "FAIL: private network address found in tracked or unignored file." >&2
  exit 1
fi

build_args=()
if [ -n "${ARSITA_ENV_FILE:-}" ]; then
  env_file_abs="$(cd "$(dirname "$ARSITA_ENV_FILE")" && pwd)/$(basename "$ARSITA_ENV_FILE")"
  build_args+=(--dart-define-from-file="$env_file_abs")
fi

"$flutter" pub get
"$dart" format --output=none --set-exit-if-changed lib test testing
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

"$flutter" build apk --release "${build_args[@]}"

sdk="${ANDROID_HOME:-$HOME/Android/Sdk}"
aapt="$(ls -d "$sdk"/build-tools/*/aapt | sort -V | tail -1)"
apk=build/app/outputs/flutter-apk/app-release.apk
badging="$("$aapt" dump badging "$apk")"
if ! grep -q "^sdkVersion:'21'" <<<"$badging"; then
  echo "FAIL: the APK no longer declares minSdk 21." >&2
  exit 1
fi
permissions="$("$aapt" dump permissions "$apk")"
if ! grep -q "android.permission.INTERNET" <<<"$permissions"; then
  echo "FAIL: the APK lacks android.permission.INTERNET." >&2
  exit 1
fi
echo "OK: $PWD/$apk supports Android API 21+, declares INTERNET, and passed all checks."
