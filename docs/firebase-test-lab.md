# Firebase Test Lab — free quota notes

Information only. No account was created and nothing was purchased.

## Spark plan (no-cost) quota

Per Google's Test Lab usage/quotas documentation:

- **15 test runs per day per project**, split as:
  - 10 test runs per day on virtual devices
  - 5 test runs per day on physical devices
- No credit card is required for the Spark plan quota.

Source: https://firebase.google.com/docs/test-lab/usage-quotas-pricing

## Important caveat

Firebase Test Lab is deprecated, with a published shutdown date of
**30 September 2027**. Treat it as a short-term extra lane for
device-matrix smoke tests, not as the primary deep-testing route.

## How it would fit this lab

- Good for: quick Robo/instrumentation smoke runs across a few device
  models without owning the hardware.
- Not a replacement for: Frida instrumentation, mitmproxy interception,
  or interactive debugging — those stay on the GitHub Actions emulator
  (scripted) and the local Latitude emulator (interactive).

## If you ever enable it

1. Create a Firebase project on the Spark plan (free).
2. Upload the lab APK and run a Robo test on 1–2 virtual devices.
3. Stay inside the 15 runs/day quota; stop before any Blaze upgrade
   prompt — paid usage is out of scope for this lab.
