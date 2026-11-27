# android-emulator-lab

Reproducible Android emulator environment for mobile security lab work:
pinned SDK/AVD setup, Frida + objection tooling, mitmproxy interception,
and scripted deep testing — locally and on GitHub Actions.

Built and maintained by **Priyanshu Kumar Thakur**.

## Two lanes — what runs where

| Capability | GitHub Actions emulator | Local emulator (Latitude) |
| --- | --- | --- |
| Boot emulator, install APK, launch | ✅ automated | ✅ one command |
| Smoke test (logcat + screenshot) | ✅ every push | ✅ |
| Frida server + scripted hooks (SSL pinning, root check, crypto) | ✅ headless, best-effort | ✅ |
| mitmproxy traffic capture | ✅ flow file artifact | ✅ live UI + replay |
| Interactive debugging (objection REPL, manual exploration) | ❌ | ✅ |
| Long sessions / large APKs | ⚠️ job time limits | ✅ |

**GitHub Actions is for automated, repeatable deep checks.** The runner
boots an API 34 `google_apis` x86_64 emulator, installs the lab APK, runs
the Frida scripts headlessly, captures mitmproxy flows, and uploads
logcat/screenshot/flow artifacts. Job time limits apply and the Frida
steps are best-effort.

**Deep interactive testing happens on the local emulator.** Anything that
needs a human in the loop — objection sessions, mitmproxy UI, replaying
requests, long manual flows — runs on your own machine with the
one-command runner below.

## Quick start (local, e.g. Dell Latitude 7400)

Prerequisites: Linux with KVM enabled (VT-x/AMD-V in BIOS), JDK 17,
Python 3, 8 GB+ free disk. Check first:

```bash
scripts/check-env.sh
```

One-command deep test (setup → boot → Frida → mitmproxy → install → hooks
→ artifacts):

```bash
scripts/run-deep-test.sh path/to/app.apk com.example.app
```

Artifacts land in `artifacts/`: `logcat.txt`, `screenshot.png`,
`flows.mitm`, `frida.log`.

Step-by-step instead:

```bash
scripts/setup-sdk.sh          # pinned SDK packages (API 34)
scripts/create-avd.sh         # AVD: gravion_lab
scripts/launch-emulator.sh    # boot with -writable-system
scripts/setup-frida.sh        # frida-tools + objection + frida-server
scripts/install-mitm-ca.sh    # CA into system store + proxy on
scripts/install-apk.sh app.apk
```

Every setup script is idempotent and supports `--dry-run`.

## Lab app

`lab-app/` contains a minimal target app (`com.gravion.lab`) built with
SDK command-line tools only — no Gradle:

```bash
bash lab-app/build-apk.sh     # -> lab-app/build/gravion-lab.apk
```

It performs an AES + SHA-256 probe on launch so the crypto hooks have
observable activity, and logs `LAB_APP_READY` for CI assertions.

## Frida scripts

| Script | Purpose |
| --- | --- |
| `frida-scripts/ssl-pinning-bypass.js` | OkHttp / TrustManager / WebView pinning bypass |
| `frida-scripts/root-check-bypass.js` | Hide su binaries, test-keys, exec probes |
| `frida-scripts/crypto-hooks.js` | Log Cipher / MessageDigest / Mac operations |
| `frida-scripts/runner.py` | Headless runner used by both lanes |

## Docs

- [Dynamic testing workflow](docs/dynamic-workflow.md)
- [Firebase Test Lab free quota notes](docs/firebase-test-lab.md)

## Rules

- Test only apps you own or are authorised to test.
- A physical unrooted device is the final validation step for any
  finding before it is reported anywhere.
- No paid services are required anywhere in this lab.

## License

MIT — see [LICENSE](LICENSE).
