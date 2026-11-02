#!/usr/bin/env python3
"""Print the UDID of a preferred available iPhone simulator."""
from __future__ import annotations

import json
import subprocess
import sys

PREFERRED = [
    "iPhone 17 Pro",
    "iPhone 17",
    "iPhone 16 Pro",
    "iPhone 16",
    "iPhone 15 Pro",
    "iPhone 15",
    "iPhone 14 Pro",
    "iPhone 14",
]


def main() -> int:
    raw = subprocess.check_output(
        ["xcrun", "simctl", "list", "devices", "available", "-j"],
        text=True,
    )
    data = json.loads(raw)
    phones: list[tuple[str, str, str]] = []
    for runtime, devices in data.get("devices", {}).items():
        for device in devices:
            name = device.get("name", "")
            if "iPhone" not in name:
                continue
            if not device.get("isAvailable", True):
                continue
            phones.append((name, device["udid"], runtime))

    if not phones:
        print("No available iPhone simulators", file=sys.stderr)
        return 1

    for want in PREFERRED:
        for name, udid, runtime in phones:
            if name == want:
                print(f"Using {name} ({udid}) [{runtime}]", file=sys.stderr)
                print(udid)
                return 0

    name, udid, runtime = phones[0]
    print(f"Using fallback {name} ({udid}) [{runtime}]", file=sys.stderr)
    print(udid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
