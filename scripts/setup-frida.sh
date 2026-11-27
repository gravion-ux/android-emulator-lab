#!/usr/bin/env bash
# setup-frida.sh — host Frida tools + frida-server on the emulator.
# Idempotent: re-running upgrades the venv and re-pushes the server.
# Use --dry-run to preview commands without executing them.
set -euo pipefail

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
VENV_DIR="${VENV_DIR:-$HOME/.venvs/android-lab}"
FRIDA_VERSION="${FRIDA_VERSION:-16.7.19}"
FRIDA_ARCH="${FRIDA_ARCH:-x86_64}"
TOOLS_DIR="${TOOLS_DIR:-$HOME/.cache/android-lab}"
SERVER_BIN="frida-server-${FRIDA_VERSION}-android-${FRIDA_ARCH}"

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    printf '[run] %s\n' "$*"
    "$@"
  fi
}

# --- Host tools (frida-tools + objection) in a dedicated venv ----------------
run python3 -m venv "$VENV_DIR"
run "$VENV_DIR/bin/pip" install --upgrade pip
run "$VENV_DIR/bin/pip" install "frida-tools==${FRIDA_VERSION}" objection

# --- frida-server binary (matching version + arch) ---------------------------
run mkdir -p "$TOOLS_DIR"
if [ "$DRY_RUN" -eq 1 ] || [ ! -x "$TOOLS_DIR/$SERVER_BIN" ]; then
  run curl -fsSL -o "$TOOLS_DIR/${SERVER_BIN}.xz" \
    "https://github.com/frida/frida/releases/download/${FRIDA_VERSION}/${SERVER_BIN}.xz"
  run xz -dkf "$TOOLS_DIR/${SERVER_BIN}.xz"
  run chmod +x "$TOOLS_DIR/$SERVER_BIN"
else
  echo "frida-server already present: $TOOLS_DIR/$SERVER_BIN"
fi

# --- Push + start on the device (google_apis images allow adb root) ---------
run adb root
run adb push "$TOOLS_DIR/$SERVER_BIN" /data/local/tmp/frida-server
run adb shell chmod 755 /data/local/tmp/frida-server
if [ "$DRY_RUN" -eq 0 ]; then
  adb shell "/data/local/tmp/frida-server >/dev/null 2>&1 &" || true
  sleep 2
  "$VENV_DIR/bin/frida-ps" -U | head -5 || true
fi

echo "setup-frida: done (frida ${FRIDA_VERSION}, ${FRIDA_ARCH})"
