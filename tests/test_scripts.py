"""Script validation tests for android-emulator-lab.

These tests never boot an emulator. They verify that every shell script
parses, that dry-run modes print the pinned commands, and that the
Frida/lab-app sources are present and syntactically sane.
"""

import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = sorted((ROOT / "scripts").glob("*.sh")) + [ROOT / "lab-app" / "build-apk.sh"]


def run(*args, **kwargs):
    return subprocess.run(args, capture_output=True, text=True, timeout=60, **kwargs)


class TestShellScripts(unittest.TestCase):
    def test_scripts_exist(self):
        names = {p.name for p in SCRIPTS}
        expected = {
            "check-env.sh", "setup-sdk.sh", "create-avd.sh",
            "launch-emulator.sh", "setup-frida.sh", "install-mitm-ca.sh",
            "install-apk.sh", "run-deep-test.sh", "ci-deep-test.sh",
            "build-apk.sh",
        }
        self.assertTrue(expected.issubset(names), f"missing: {expected - names}")

    def test_scripts_use_pipefail_except_best_effort_ci(self):
        for script in SCRIPTS:
            if script.name in {"ci-deep-test.sh", "check-env.sh"}:
                continue
            with self.subTest(script=script.name):
                self.assertIn("set -euo pipefail", script.read_text(encoding="utf-8"))

    def test_bash_syntax(self):
        for script in SCRIPTS:
            with self.subTest(script=script.name):
                result = run("bash", "-n", str(script))
                self.assertEqual(result.returncode, 0, result.stderr)

    def test_check_env_runs(self):
        result = run("bash", str(ROOT / "scripts" / "check-env.sh"))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("KVM", result.stdout)

    def test_setup_sdk_dry_run_pins_image(self):
        result = run("bash", str(ROOT / "scripts" / "setup-sdk.sh"), "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("system-images;android-34;google_apis;x86_64", result.stdout)

    def test_create_avd_dry_run(self):
        result = run("bash", str(ROOT / "scripts" / "create-avd.sh"), "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("gravion_lab", result.stdout)

    def test_launch_dry_run_writable_system(self):
        result = run(
            "bash", str(ROOT / "scripts" / "launch-emulator.sh"),
            "--headless", "--dry-run",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("-writable-system", result.stdout)

    def test_frida_dry_run(self):
        result = run("bash", str(ROOT / "scripts" / "setup-frida.sh"), "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("frida-server", result.stdout)

    def test_mitm_dry_run(self):
        result = run("bash", str(ROOT / "scripts" / "install-mitm-ca.sh"), "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("cacerts", result.stdout)

    def test_install_apk_dry_run(self):
        result = run(
            "bash", str(ROOT / "scripts" / "install-apk.sh"),
            str(ROOT / "lab-app" / "build-apk.sh"), "--dry-run",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("adb install", result.stdout)


class TestSources(unittest.TestCase):
    def test_frida_scripts_present(self):
        for name in ("ssl-pinning-bypass.js", "root-check-bypass.js", "crypto-hooks.js"):
            path = ROOT / "frida-scripts" / name
            self.assertTrue(path.is_file(), name)
            self.assertIn("Java.perform", path.read_text(encoding="utf-8"))

    def test_runner_compiles(self):
        result = run("python3", "-m", "py_compile", str(ROOT / "frida-scripts" / "runner.py"))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_lab_app_sources(self):
        manifest = (ROOT / "lab-app" / "AndroidManifest.xml").read_text(encoding="utf-8")
        self.assertIn("com.gravion.lab", manifest)
        activity = (
            ROOT / "lab-app" / "src" / "com" / "gravion" / "lab" / "MainActivity.java"
        ).read_text(encoding="utf-8")
        self.assertIn("LAB_APP_READY", activity)

    def test_workflows_present(self):
        for name in ("ci.yml", "emulator-deep-test.yml"):
            self.assertTrue((ROOT / ".github" / "workflows" / name).is_file(), name)


if __name__ == "__main__":
    unittest.main()
