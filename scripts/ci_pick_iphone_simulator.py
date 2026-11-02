#!/usr/bin/env python3
"""Print the UDID of a preferred available iPhone simulator."""
import subprocess
import sys
from pathlib import Path

script = Path(__file__).with_name("ci_pick_simulator.py")
raise SystemExit(subprocess.call([sys.executable, str(script), "iphone"]))
