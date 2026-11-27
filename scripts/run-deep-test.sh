#!/usr/bin/env bash
# run-deep-test.sh — ONE-COMMAND deep dynamic test runner for a local machine
# (built for a Dell Latitude 7400 with KVM enabled).
#
#   scripts/run-deep-test.sh <app.apk> [package.name]
#
# It chains: env check -> SDK setup -> AVD create -> emulator boot ->
# wait for boot -> frida-server -> mitmproxy CA + capture -> APK install ->
# Frida scripts (SSL pinning / root check / crypto hooks) -> artifacts
# (logcat, screenshot, flows, frida log) in ./artifacts/.
set -euo pipefail

APK="${1:-}"
PKG="${2:-com.gravion.lab}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
ARTIFACTS="${ARTIFACTS:-$HERE/artifacts}"
VENV_DIR="${VENV_DIR:-$HOME/.venvs/android-lab}"

if [ -z "$APK" ]; then
  echo "usage: $0 <app.apk> [package.name]" >&2
  exit 2
fi

mkdir -p "$ARTIFACTS"

echo "== 1/8 environment check =="
"$HERE/scripts/check-env.sh" --strict

echo "== 2/8 SDK + AVD =="
"$HERE/scripts/setup-sdk.sh"
"$HERE/scripts/create-avd.sh"

echo "== 3/8 boot emulator =="
"$HERE/scripts/launch-emulator.sh" &
EMU_PID=$!
trap 'kill $EMU_PID 2>/dev/null || true' EXIT

echo "== 4/8 wait for boot =="
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do
  sleep 3
done
echo "boot completed"

echo "== 5/8 frida + mitmproxy =="
"$HERE/scripts/setup-frida.sh"
"$HERE/scripts/install-mitm-ca.sh"
mitmdump --listen-port 8080 -w "$ARTIFACTS/flows.mitm" >"$ARTIFACTS/mitmdump.log" 2>&1 &
MITM_PID=$!
trap 'kill $MITM_PID $EMU_PID 2>/dev/null || true' EXIT

echo "== 6/8 install APK =="
"$HERE/scripts/install-apk.sh" "$APK"

echo "== 7/8 frida deep hooks =="
"$VENV_DIR/bin/python" "$HERE/frida-scripts/runner.py" \
  --package "$PKG" \
  --scripts "$HERE/frida-scripts/ssl-pinning-bypass.js" \
            "$HERE/frida-scripts/root-check-bypass.js" \
            "$HERE/frida-scripts/crypto-hooks.js" \
  --duration 60 \
  --out "$ARTIFACTS/frida.log" || true

echo "== 8/8 artifacts =="
adb logcat -d > "$ARTIFACTS/logcat.txt" || true
adb exec-out screencap -p > "$ARTIFACTS/screenshot.png" || true
ls -la "$ARTIFACTS"

echo "run-deep-test: done — artifacts in $ARTIFACTS"
