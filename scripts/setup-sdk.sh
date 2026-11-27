#!/usr/bin/env bash
# setup-sdk.sh — install the pinned Android SDK packages for the lab.
# Idempotent: sdkmanager skips packages that are already installed.
# Use --dry-run to print the commands without executing them.
set -euo pipefail

API_LEVEL="${API_LEVEL:-34}"
SYSTEM_IMAGE="system-images;android-${API_LEVEL};google_apis;x86_64"
SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    printf '[run] %s\n' "$*"
    "$@"
  fi
}

echo "SDK root: $SDK_ROOT"
echo "Pinned system image: $SYSTEM_IMAGE"

SDKM=""
if [ -x "$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" ]; then
  SDKM="$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"
elif command -v sdkmanager >/dev/null 2>&1; then
  SDKM="$(command -v sdkmanager)"
fi

if [ -z "$SDKM" ]; then
  echo "sdkmanager not found. Install Android command-line tools first:"
  echo "  1. Download cmdline-tools from https://developer.android.com/studio#command-line-tools-only"
  echo "  2. Unzip to $SDK_ROOT/cmdline-tools/latest/"
  echo "  3. Re-run this script."
  [ "$DRY_RUN" -eq 1 ] && { echo "[dry-run] would stop here"; exit 0; }
  exit 1
fi

# Accept licenses (idempotent) and install the pinned package set.
if [ "$DRY_RUN" -eq 1 ]; then
  echo "[dry-run] yes | $SDKM --sdk_root=$SDK_ROOT --licenses"
else
  yes | "$SDKM" --sdk_root="$SDK_ROOT" --licenses >/dev/null || true
fi

run "$SDKM" --sdk_root="$SDK_ROOT" \
  "platform-tools" \
  "emulator" \
  "platforms;android-${API_LEVEL}" \
  "build-tools;${API_LEVEL}.0.0" \
  "$SYSTEM_IMAGE"

echo "setup-sdk: done (API ${API_LEVEL}, google_apis x86_64)"
