#!/usr/bin/env bash
# check-env.sh — read-only environment report for the Android emulator lab.
# Safe to run anywhere: it only inspects, never installs or changes anything.
# Exit 0 when the report completes; use --strict to exit 1 if a hard
# requirement (KVM, Java 17, 8 GB free disk) is missing.
set -u

STRICT=0
[ "${1:-}" = "--strict" ] && STRICT=1
FAIL=0

line() { printf '%-28s %s\n' "$1" "$2"; }

# --- CPU virtualization / KVM -------------------------------------------------
if [ -e /dev/kvm ]; then
  if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    line "KVM (/dev/kvm)" "PASS (read/write)"
  else
    line "KVM (/dev/kvm)" "WARN (exists, no rw access — add user to kvm group)"
  fi
else
  line "KVM (/dev/kvm)" "FAIL (missing — emulator will be extremely slow or will not boot)"
  FAIL=1
fi

if grep -qE 'vmx|svm' /proc/cpuinfo 2>/dev/null; then
  line "CPU virtualization" "PASS (vmx/svm flag present)"
else
  line "CPU virtualization" "WARN (no vmx/svm flag visible — check BIOS/UEFI VT-x/AMD-V)"
fi

# --- Java ---------------------------------------------------------------------
if command -v java >/dev/null 2>&1; then
  JV=$(java -version 2>&1 | head -1)
  line "Java" "FOUND ($JV)"
else
  line "Java" "FAIL (not found — install JDK 17)"
  FAIL=1
fi

# --- Disk / RAM ---------------------------------------------------------------
FREE_GB=$(df -Pk "${HOME}" | awk 'NR==2 {printf "%d", $4/1048576}')
if [ "${FREE_GB}" -ge 8 ]; then
  line "Free disk (home)" "PASS (${FREE_GB} GB)"
else
  line "Free disk (home)" "FAIL (${FREE_GB} GB, need >= 8 GB for SDK + AVD)"
  FAIL=1
fi

RAM_GB=$(awk '/MemTotal/ {printf "%d", $2/1048576}' /proc/meminfo 2>/dev/null || echo 0)
line "RAM" "${RAM_GB} GB total (8 GB+ recommended)"

# --- Android tools ------------------------------------------------------------
for tool in adb emulator sdkmanager avdmanager; do
  if command -v "$tool" >/dev/null 2>&1; then
    line "$tool" "FOUND ($(command -v "$tool"))"
  else
    line "$tool" "MISSING (run scripts/setup-sdk.sh)"
  fi
done

# --- Python (Frida / mitmproxy host tools) ------------------------------------
if command -v python3 >/dev/null 2>&1; then
  line "python3" "FOUND ($(python3 --version 2>&1))"
else
  line "python3" "WARN (not found — needed for Frida runner and mitmproxy)"
fi

if [ "$STRICT" -eq 1 ] && [ "$FAIL" -eq 1 ]; then
  echo "check-env: hard requirements missing (strict mode)"
  exit 1
fi
echo "check-env: report complete"
exit 0
