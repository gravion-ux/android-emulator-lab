#!/usr/bin/env bash
# ci-deep-test.sh — deep-test steps executed INSIDE the GitHub Actions
# emulator job (after the emulator is booted by android-emulator-runner).
# Best-effort by design: every step logs to artifacts/ and the script
# always exits 0 so artifact upload still happens; the workflow's smoke
# assertions (install + launch + screenshot) are what gate the job.
set -u

HERE="$(cd "$(dirname "$0")/.." && pwd)"
ARTIFACTS="${ARTIFACTS:-$HERE/artifacts}"
APK="${APK:-$HERE/lab-app/build/gravion-lab.apk}"
PKG="${PKG:-com.gravion.lab}"
FRIDA_VERSION="${FRIDA_VERSION:-16.7.19}"
mkdir -p "$ARTIFACTS"

step() { echo "== $* =="; }

step "install APK"
adb install -r "$APK" 2>&1 | tee "$ARTIFACTS/install.log" || true

step "launch app"
adb shell am start -n "$PKG/.MainActivity" 2>&1 | tee "$ARTIFACTS/launch.log" || true
sleep 5

step "frida-server"
curl -fsSL -o /tmp/frida-server.xz \
  "https://github.com/frida/frida/releases/download/${FRIDA_VERSION}/frida-server-${FRIDA_VERSION}-android-x86_64.xz" \
  && xz -dkf /tmp/frida-server.xz \
  && adb root \
  && adb push /tmp/frida-server /data/local/tmp/frida-server \
  && adb shell chmod 755 /data/local/tmp/frida-server \
  && adb shell "/data/local/tmp/frida-server >/dev/null 2>&1 &" \
  && sleep 2 \
  && echo "frida-server running" | tee "$ARTIFACTS/frida-server.log" \
  || echo "frida-server step failed (best-effort)" | tee "$ARTIFACTS/frida-server.log"

step "mitmproxy capture"
python3 -m pip install --quiet mitmproxy frida-tools 2>&1 | tail -2 || true
timeout 20 mitmdump --listen-port 8080 -w "$ARTIFACTS/flows.mitm" \
  >"$ARTIFACTS/mitmdump.log" 2>&1 &
MITM_PID=$!
adb shell settings put global http_proxy 10.0.2.2:8080 || true
adb shell am force-stop "$PKG" || true
adb shell am start -n "$PKG/.MainActivity" || true
sleep 8
kill "$MITM_PID" 2>/dev/null || true

step "frida deep hooks"
python3 "$HERE/frida-scripts/runner.py" \
  --package "$PKG" \
  --scripts "$HERE/frida-scripts/ssl-pinning-bypass.js" \
            "$HERE/frida-scripts/root-check-bypass.js" \
            "$HERE/frida-scripts/crypto-hooks.js" \
  --duration 30 \
  --out "$ARTIFACTS/frida.log" || echo "frida runner failed (best-effort)"

step "logcat + screenshot"
adb logcat -d > "$ARTIFACTS/logcat.txt" || true
adb exec-out screencap -p > "$ARTIFACTS/screenshot.png" || true

ls -la "$ARTIFACTS" || true
echo "ci-deep-test: done"
exit 0
