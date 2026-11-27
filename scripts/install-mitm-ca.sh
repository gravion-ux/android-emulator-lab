#!/usr/bin/env bash
# install-mitm-ca.sh — install the mitmproxy CA into the emulator's system
# trust store so HTTPS traffic can be inspected in the lab.
# Requires: emulator booted with -writable-system (scripts/launch-emulator.sh)
# and mitmproxy installed on the host (pip install mitmproxy).
# Use --dry-run to preview commands without executing them.
set -euo pipefail

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
CA_CERT="${CA_CERT:-$HOME/.mitmproxy/mitmproxy-ca-cert.cer}"
PROXY_HOST="${PROXY_HOST:-10.0.2.2}"
PROXY_PORT="${PROXY_PORT:-8080}"

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    printf '[run] %s\n' "$*"
    "$@"
  fi
}

# Generate the CA on first mitmproxy run if it does not exist yet.
if [ "$DRY_RUN" -eq 0 ] && [ ! -f "$CA_CERT" ]; then
  echo "CA not found — generating it with a one-shot mitmdump run ..."
  timeout 5 mitmdump --listen-port "$PROXY_PORT" >/dev/null 2>&1 || true
fi
if [ "$DRY_RUN" -eq 0 ] && [ ! -f "$CA_CERT" ]; then
  echo "mitmproxy CA still missing at $CA_CERT — install mitmproxy first."
  exit 1
fi

# Android system store names certs by subject hash (old-style hash).
HASH=""
if [ "$DRY_RUN" -eq 0 ]; then
  HASH=$(openssl x509 -inform PEM -subject_hash_old -in "$CA_CERT" -noout)
else
  HASH="<subject_hash_old>"
fi

run adb root
run adb remount
run adb push "$CA_CERT" "/system/etc/security/cacerts/${HASH}.0"
run adb shell chmod 644 "/system/etc/security/cacerts/${HASH}.0"

# Route device traffic through mitmproxy on the host (10.0.2.2 = host).
run adb shell settings put global http_proxy "${PROXY_HOST}:${PROXY_PORT}"

echo "install-mitm-ca: done (proxy ${PROXY_HOST}:${PROXY_PORT})"
echo "Start capture with: mitmdump --listen-port ${PROXY_PORT} -w flows.mitm"
