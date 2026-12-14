"""Check simulation, scene integration and non-interactive game entry points."""

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ENGINE = os.environ.get("GODOT", "godot")
TESTS = [
    "run",
    "dock",
    "flight",
    "trade",
    "freight",
    "launch",
    "escort",
    "carrier",
    "arsenal",
    "sector",
    "routes",
    "patrol",
]


def run(*args):
    print("godot --headless", *args, flush=True)
    try:
        result = subprocess.run(
            [ENGINE, "--headless", "--path", str(ROOT), *args],
            cwd=ROOT,
            check=False,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            timeout=180,
        )
    except subprocess.TimeoutExpired as exc:
        sys.exit("Timed out. " + (exc.output or b"").decode(errors="replace")[:3200])
    if result.returncode or "ERROR:" in result.stdout:
        sys.exit(result.stdout[:4000])
    if "--script" in args:
        print(result.stdout.strip().splitlines()[-1], flush=True)


if __name__ == "__main__":
    run("--import")
    run("--editor", "--quit")
    for script in TESTS:
        run("--script", f"res://tests/{script}.gd")
    run("--quit-after", "120")
    for mode in ["--demo", "--checkride"]:
        run("--fixed-fps", "30", "--", mode)
    print("All headless checks passed.")
