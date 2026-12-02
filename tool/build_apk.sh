#!/usr/bin/env bash
# Builds the neXart cook release APK (Android, fat APK: arm64-v8a, armeabi-v7a, x86_64).
#
#   tool/build_apk.sh [--skip-tests]
#
# Steps: flutter --version check -> flutter pub get -> flutter analyze -> flutter test
#        -> flutter build apk --release -> print path, size and SHA-256 of the APK.
#
# Needs network access to dl.google.com, repo1.maven.org, plugins.gradle.org, pub.dev,
# storage.googleapis.com and services.gradle.org (see docs/android-build-notes.md).
# Signing: android/key.properties or NEXART_KEYSTORE_* environment variables select the release
# keystore; without them the APK is signed with the local debug key (sideload only).
set -euo pipefail

EXPECTED_FLUTTER_VERSION="3.41.6"
APK_REL_PATH="build/app/outputs/flutter-apk/app-release.apk"

usage() {
  cat <<EOF
Usage: tool/build_apk.sh [--skip-tests]

  --skip-tests   skip 'flutter test' (analyze still runs)
  -h, --help     show this help
EOF
}

SKIP_TESTS=0
for arg in "$@"; do
  case "$arg" in
    --skip-tests) SKIP_TESTS=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      usage >&2
      exit 2
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_DIR"

step() {
  printf '\n==> %s\n' "$*"
}

if ! command -v flutter >/dev/null 2>&1; then
  echo "error: 'flutter' not found in PATH (expected Flutter ${EXPECTED_FLUTTER_VERSION})." >&2
  exit 1
fi

step "Flutter version"
FLUTTER_VERSION_OUTPUT="$(flutter --version 2>&1)" || {
  echo "$FLUTTER_VERSION_OUTPUT" >&2
  echo "error: 'flutter --version' failed." >&2
  exit 1
}
echo "$FLUTTER_VERSION_OUTPUT"
ACTUAL_FLUTTER_VERSION="$(printf '%s\n' "$FLUTTER_VERSION_OUTPUT" | sed -n 's/^Flutter \([0-9][0-9.]*\).*/\1/p' | head -n 1)"
if [ "$ACTUAL_FLUTTER_VERSION" != "$EXPECTED_FLUTTER_VERSION" ]; then
  echo "WARNING: this project is built and tested with Flutter ${EXPECTED_FLUTTER_VERSION}," >&2
  echo "         found '${ACTUAL_FLUTTER_VERSION:-unknown}'. Continuing anyway." >&2
fi

step "flutter pub get"
flutter pub get

step "flutter analyze"
flutter analyze

if [ "$SKIP_TESTS" -eq 1 ]; then
  step "flutter test (skipped: --skip-tests)"
else
  step "flutter test"
  flutter test
fi

step "flutter build apk --release"
flutter build apk --release

APK_PATH="$PROJECT_DIR/$APK_REL_PATH"
if [ ! -f "$APK_PATH" ]; then
  echo "error: build finished but $APK_REL_PATH does not exist." >&2
  exit 1
fi

APK_BYTES="$(wc -c <"$APK_PATH" | tr -d '[:space:]')"
if command -v sha256sum >/dev/null 2>&1; then
  APK_SHA256="$(sha256sum "$APK_PATH" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
  APK_SHA256="$(shasum -a 256 "$APK_PATH" | awk '{print $1}')"
else
  APK_SHA256="(neither sha256sum nor shasum found)"
fi

# Informational only: 16 KB page-size alignment of the native libraries (needs build-tools >= 35).
find_zipalign() {
  if command -v zipalign >/dev/null 2>&1; then
    command -v zipalign
    return 0
  fi
  local sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [ -z "$sdk" ] && [ -f android/local.properties ]; then
    sdk="$(sed -n 's/^sdk\.dir=//p' android/local.properties | head -n 1)"
  fi
  if [ -n "$sdk" ] && [ -d "$sdk/build-tools" ]; then
    local candidate
    candidate="$(ls -d "$sdk"/build-tools/*/zipalign 2>/dev/null | sort -V | tail -n 1 || true)"
    if [ -n "$candidate" ]; then
      echo "$candidate"
      return 0
    fi
  fi
  return 1
}

ALIGN_STATUS="not checked (zipalign with -P support not found)"
if ZIPALIGN="$(find_zipalign)"; then
  # zipalign prints its usage (and exits non-zero) without arguments; capture it before matching.
  ZIPALIGN_HELP="$("$ZIPALIGN" 2>&1 || true)"
  case "$ZIPALIGN_HELP" in
    *"-P <pagesize_kb>"*)
      if "$ZIPALIGN" -c -P 16 4 "$APK_PATH" >/dev/null 2>&1; then
        ALIGN_STATUS="OK (zipalign -c -P 16)"
      else
        ALIGN_STATUS="NOT aligned to 16 KB (zipalign -c -P 16 failed)"
      fi
      ;;
  esac
fi

# Informational only: which signing configuration Gradle will have picked.
if [ -f android/key.properties ] || [ -n "${NEXART_KEYSTORE_FILE:-}" ]; then
  SIGNING_HINT="release keystore configured (android/key.properties or NEXART_KEYSTORE_*)"
else
  SIGNING_HINT="no release keystore configured -> signed with the DEBUG key (sideload only)"
fi

step "Result"
echo "APK:      $APK_PATH"
awk -v bytes="$APK_BYTES" 'BEGIN { printf "Size:     %d bytes (%.1f MiB)\n", bytes, bytes / 1048576 }'
echo "SHA-256:  $APK_SHA256"
echo "16 KB:    $ALIGN_STATUS"
echo "Signing:  $SIGNING_HINT"
