#!/usr/bin/env python3
"""Print the UDID of a preferred available simulator.

Usage:
  ci_pick_simulator.py iphone
  ci_pick_simulator.py ipad
  ci_pick_simulator.py watch
"""
from __future__ import annotations

import json
import subprocess
import sys

PREFERRED = {
    "watch": [
        "Apple Watch Series 11 (46mm)",
        "Apple Watch Series 11 (42mm)",
        "Apple Watch Ultra 2 (49mm)",
        "Apple Watch Series 10 (46mm)",
        "Apple Watch Series 10 (42mm)",
        "Apple Watch Ultra 2",
        "Apple Watch Series 9 (45mm)",
        "Apple Watch Series 9 (41mm)",
        "Apple Watch Series 8 (45mm)",
        "Apple Watch SE (40mm) (2nd generation)",
        "Apple Watch SE",
    ],
    "iphone": [
        "iPhone 17 Pro",
        "iPhone 17",
        "iPhone 16 Pro",
        "iPhone 16",
        "iPhone 15 Pro",
        "iPhone 15",
        "iPhone 14 Pro",
        "iPhone 14",
    ],
    "ipad": [
        "iPad Pro 13-inch (M5)",
        "iPad Pro 13-inch (M4)",
        "iPad Pro (12.9-inch) (6th generation)",
        "iPad Pro 11-inch (M5)",
        "iPad Pro 11-inch (M4)",
        "iPad Air 13-inch (M3)",
        "iPad Air 11-inch (M3)",
        "iPad Pro 13-inch",
        "iPad Pro 11-inch",
        "iPad Air",
        "iPad (10th generation)",
        "iPad mini",
    ],
}

SUBSTRING = {
    "iphone": "iPhone",
    "ipad": "iPad",
    "watch": "Apple Watch",
}


def main() -> int:
    kind = (sys.argv[1] if len(sys.argv) > 1 else "iphone").lower()
    if kind not in PREFERRED:
        print(f"Unknown kind {kind!r}; use iphone|ipad|watch", file=sys.stderr)
        return 2

    raw = subprocess.check_output(
        ["xcrun", "simctl", "list", "devices", "available", "-j"],
        text=True,
    )
    data = json.loads(raw)
    needle = SUBSTRING[kind]
    devices: list[tuple[str, str, str]] = []
    for runtime, runtime_devices in data.get("devices", {}).items():
        for device in runtime_devices:
            name = device.get("name", "")
            if needle not in name:
                continue
            if not device.get("isAvailable", True):
                continue
            devices.append((name, device["udid"], runtime))

    if not devices:
        print(f"No available {kind} simulators", file=sys.stderr)
        return 1

    for want in PREFERRED[kind]:
        for name, udid, runtime in devices:
            if name == want or name.startswith(want):
                print(f"Using {name} ({udid}) [{runtime}]", file=sys.stderr)
                print(udid)
                return 0

    name, udid, runtime = devices[0]
    print(f"Using fallback {name} ({udid}) [{runtime}]", file=sys.stderr)
    print(udid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
