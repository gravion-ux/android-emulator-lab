#!/usr/bin/env bash
# launch-emulator.sh — boot the lab AVD with lab flags.
#   --headless        no window (CI / remote use)
#   --snapshot NAME   load a named snapshot instead of cold boot
#   --save-snapshot   keep snapshot saving enabled (default: quick boot off
#                     for a clean, repeatable state)
#   --dry-run         print the command without executing it
set -euo pipefail

AVD_NAME="${AVD_NAME:-gravion_lab}"
SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
HEADLESS=0
SNAPSHOT=""
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --headless) HEADLESS=1 ;;
    --snapshot) SNAPSHOT="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

EMU=""
if [ -x "$SDK_ROOT/emulator/emulator" ]; then
  EMU="$SDK_ROOT/emulator/emulator"
elif command -v emulator >/dev/null 2>&1; then
  EMU="$(command -v emulator)"
fi

if [ -z "$EMU" ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    EMU="emulator"
  else
    echo "emulator binary not found — run scripts/setup-sdk.sh first."
    exit 1
  fi
fi

# -writable-system lets us install the mitmproxy CA into the system store
# and run frida-server as root on google_apis images.
ARGS=(-avd "$AVD_NAME" -writable-system -no-boot-anim -gpu swiftshader_indirect)
if [ "$HEADLESS" -eq 1 ]; then
  ARGS+=(-no-window -no-audio)
fi
if [ -n "$SNAPSHOT" ]; then
  ARGS+=(-snapshot "$SNAPSHOT")
else
  ARGS+=(-no-snapshot-load)
fi

if [ "$DRY_RUN" -eq 1 ]; then
  printf '[dry-run] %s' "$EMU"
  printf ' %s' "${ARGS[@]}"
  printf '\n'
  exit 0
fi

echo "Booting ${AVD_NAME} ..."
exec "$EMU" "${ARGS[@]}"
