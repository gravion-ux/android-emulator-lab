#!/usr/bin/env python3
"""runner.py — headless Frida script runner for lab deep testing.

Spawns (or attaches to) a package on a USB/emulator device, loads one or
more Frida scripts, records every send() message and console line to a log
file, and exits after --duration seconds. Designed for both the local
one-command runner and GitHub Actions.

Example:
    python3 runner.py --package com.gravion.lab \
        --scripts ssl-pinning-bypass.js crypto-hooks.js \
        --duration 60 --out frida.log
"""

import argparse
import sys
import time

try:
    import frida
except ImportError:
    print("frida module not installed — run scripts/setup-frida.sh", file=sys.stderr)
    sys.exit(2)


def main() -> int:
    parser = argparse.ArgumentParser(description="Headless Frida lab runner")
    parser.add_argument("--package", required=True, help="target package name")
    parser.add_argument("--scripts", nargs="+", required=True, help="Frida JS files")
    parser.add_argument("--duration", type=int, default=60, help="seconds to observe")
    parser.add_argument("--out", default="frida.log", help="log file path")
    parser.add_argument("--attach", action="store_true", help="attach instead of spawn")
    args = parser.parse_args()

    log = open(args.out, "w", encoding="utf-8")

    def write(line: str) -> None:
        print(line, flush=True)
        log.write(line + "\n")
        log.flush()

    def on_message(message, data):
        if message["type"] == "send":
            write(f"[frida] {message['payload']}")
        elif message["type"] == "error":
            write(f"[frida-error] {message.get('description', message)}")
        else:
            write(f"[frida] {message}")

    device = frida.get_usb_device(timeout=10)
    write(f"[runner] device: {device.name}")

    if args.attach:
        session = device.attach(args.package)
        pid = None
    else:
        pid = device.spawn([args.package])
        session = device.attach(pid)

    for script_path in args.scripts:
        with open(script_path, encoding="utf-8") as fh:
            source = fh.read()
        script = session.create_script(source)
        script.on("message", on_message)
        script.load()
        write(f"[runner] loaded {script_path}")

    if pid is not None:
        device.resume(pid)
        write(f"[runner] spawned {args.package} (pid {pid})")

    write(f"[runner] observing for {args.duration}s ...")
    time.sleep(args.duration)

    try:
        session.detach()
    except Exception:
        pass
    log.close()
    write("[runner] done")
    return 0


if __name__ == "__main__":
    sys.exit(main())
