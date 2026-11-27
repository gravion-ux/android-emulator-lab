#!/usr/bin/env bash
# create-avd.sh — create (or verify) the lab AVD. Idempotent: if the AVD
# already exists it is left untouched. Use --dry-run to preview commands.
set -euo pipefail

API_LEVEL="${API_LEVEL:-34}"
AVD_NAME="${AVD_NAME:-gravion_lab}"
SYSTEM_IMAGE="system-images;android-${API_LEVEL};google_apis;x86_64"
DEVICE_PROFILE="${DEVICE_PROFILE:-pixel_6}"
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

AVDM=""
if [ -x "$SDK_ROOT/cmdline-tools/latest/bin/avdmanager" ]; then
  AVDM="$SDK_ROOT/cmdline-tools/latest/bin/avdmanager"
elif command -v avdmanager >/dev/null 2>&1; then
  AVDM="$(command -v avdmanager)"
fi

if [ -z "$AVDM" ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] avdmanager create avd -n $AVD_NAME -k $SYSTEM_IMAGE -d $DEVICE_PROFILE"
    exit 0
  fi
  echo "avdmanager not found — run scripts/setup-sdk.sh first."
  exit 1
fi

if [ "$DRY_RUN" -eq 0 ] && "$AVDM" list avd 2>/dev/null | grep -q "Name: ${AVD_NAME}$"; then
  echo "AVD '${AVD_NAME}' already exists — nothing to do."
  exit 0
fi

# "no" answers the custom-hardware-profile prompt.
if [ "$DRY_RUN" -eq 1 ]; then
  echo "[dry-run] echo no | $AVDM create avd -n $AVD_NAME -k $SYSTEM_IMAGE -d $DEVICE_PROFILE"
else
  echo "no" | "$AVDM" create avd -n "$AVD_NAME" -k "$SYSTEM_IMAGE" -d "$DEVICE_PROFILE"
fi

# Lab-friendly config: writable system is enabled at launch time; here we
# only pin RAM/cores so the AVD behaves the same on every machine.
AVD_DIR="${HOME}/.android/avd/${AVD_NAME}.avd"
if [ "$DRY_RUN" -eq 0 ] && [ -f "$AVD_DIR/config.ini" ]; then
  {
    echo "hw.ramSize=4096"
    echo "hw.cpu.ncore=4"
    echo "disk.dataPartition.size=8G"
  } >> "$AVD_DIR/config.ini"
  echo "Pinned RAM/cores/data size in $AVD_DIR/config.ini"
fi

echo "create-avd: done (${AVD_NAME}, ${SYSTEM_IMAGE})"
