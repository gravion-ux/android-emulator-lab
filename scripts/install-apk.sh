#!/usr/bin/env bash
# install-apk.sh — install a lab APK (single file or split-APK directory).
# Usage: scripts/install-apk.sh path/to/app.apk
#        scripts/install-apk.sh path/to/splits-dir/
# Use --dry-run as the second argument to preview the adb command.
set -euo pipefail

TARGET="${1:-}"
DRY_RUN=0
[ "${2:-}" = "--dry-run" ] && DRY_RUN=1

if [ -z "$TARGET" ]; then
  echo "usage: $0 <app.apk | splits-dir> [--dry-run]" >&2
  exit 2
fi

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    printf '[run] %s\n' "$*"
    "$@"
  fi
}

if [ -d "$TARGET" ]; then
  # Split APKs: install every .apk in the directory together.
  shopt -s nullglob
  APKS=("$TARGET"/*.apk)
  if [ "${#APKS[@]}" -eq 0 ]; then
    echo "no .apk files in $TARGET" >&2
    exit 1
  fi
  run adb install-multiple -r "${APKS[@]}"
elif [ -f "$TARGET" ]; then
  run adb install -r "$TARGET"
else
  echo "not found: $TARGET" >&2
  exit 1
fi

echo "install-apk: done ($TARGET)"
