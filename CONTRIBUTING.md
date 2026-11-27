# Contributing

Thanks for helping improve android-emulator-lab.

## Before you start

- Keep changes scoped to the reproducible local lab: pinned SDK/AVD setup,
  Frida tooling, mitmproxy interception, and scripted deep testing.
- Never add scripts that target devices or applications without an
  authorization check or a dry-run mode where the existing scripts provide one.
- Shell scripts must keep `set -euo pipefail` (except the documented
  best-effort CI deep-test script) and must pass `bash -n`.

## Checks

Run the local test suite before opening a pull request:

```bash
python -m pytest tests/ -q
```

The tests never boot an emulator; they verify script syntax, dry-run output,
and lab sources.

## Pull requests

Describe what changed, why, and how you verified it. Keep one logical change
per pull request.
