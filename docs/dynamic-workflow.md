# Dynamic testing workflow

Two lanes, one set of scripts.

## Lane A — GitHub Actions (automated, scripted deep testing)

Workflow: `.github/workflows/emulator-deep-test.yml`

1. Builds the lab APK (`lab-app/build-apk.sh`).
2. Boots an API 34 `google_apis` x86_64 emulator.
3. Installs the APK and launches it (smoke gate).
4. Pushes frida-server and runs the Frida scripts headlessly:
   SSL pinning bypass, root-check bypass, crypto hooks.
5. Captures mitmproxy flows while the app runs.
6. Uploads artifacts: `logcat.txt`, `screenshot.png`, `flows.mitm`,
   `frida.log`, install/launch logs.

Best for: repeatable regression-style deep checks on every push.
Limits: job time caps, no interactive debugging, best-effort Frida steps.

## Lane B — Local emulator (interactive deep testing)

One command on the Latitude:

```bash
scripts/run-deep-test.sh path/to/app.apk com.example.app
```

This boots the AVD, starts frida-server and mitmproxy, installs the APK,
runs the same Frida scripts, and collects the same artifacts — but the
emulator stays yours: attach objection, open the mitmproxy UI, replay
flows, and iterate interactively.

## Manual pieces (when you want control)

| Step | Script |
| --- | --- |
| Environment report | `scripts/check-env.sh` |
| SDK install (pinned) | `scripts/setup-sdk.sh` |
| AVD create | `scripts/create-avd.sh` |
| Boot emulator | `scripts/launch-emulator.sh` |
| Frida host + server | `scripts/setup-frida.sh` |
| mitmproxy CA + proxy | `scripts/install-mitm-ca.sh` |
| Install APK / splits | `scripts/install-apk.sh` |

## Rules

- Test only apps you own or are authorised to test.
- Frida scripts are lab tooling; key material is logged by length only.
- A physical unrooted device remains the final validation step for any
  finding before it is reported anywhere.
