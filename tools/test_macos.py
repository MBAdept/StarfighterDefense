#!/usr/bin/env python3
"""Render the packaged macOS game's existing smoke scenarios and check its logs."""
import json
from pathlib import Path
import plistlib
import re
import struct
import subprocess
import time


def main():
    project = Path(__file__).resolve().parent.parent
    build = project / "builds/macos"
    app = build / "Starfighter Defense.app"
    with (app / "Contents/Info.plist").open("rb") as stream:
        executable = plistlib.load(stream)["CFBundleExecutable"]
    binary = app / "Contents/MacOS" / executable
    output = build / "qa"
    output.mkdir(exist_ok=True)
    results = []
    for scene in ("title", "orbit", "map", "space", "planet", "station", "enemy_planet", "options"):
        shot = output / f"{scene}.png"
        shot.unlink(missing_ok=True)
        start = time.monotonic()
        try:
            process = subprocess.run(
                [str(binary), "--", f"--test={scene}", f"--shot={shot}", "--wait=4"],
                capture_output=True, text=True, timeout=90,
            )
            log = process.stdout + process.stderr
            (output / f"{scene}.log").write_text(log)
            dimensions = None
            if shot.exists():
                header = shot.read_bytes()[:24]
                if header[:8] == b"\x89PNG\r\n\x1a\n":
                    dimensions = struct.unpack(">II", header[16:24])
            passed = (process.returncode == 0 and dimensions is not None
                      and min(dimensions) > 0 and not re.search(r"SCRIPT ERROR:|ERROR:", log))
            result = {"scene": scene, "pass": passed, "exit": process.returncode,
                      "size": dimensions, "seconds": round(time.monotonic() - start, 1)}
        except subprocess.TimeoutExpired:
            result = {"scene": scene, "pass": False, "error": "timeout after 90 seconds"}
        results.append(result)
        print(json.dumps(result), flush=True)
    (output / "results.json").write_text(json.dumps(results, indent=2) + "\n")
    return 0 if all(result["pass"] for result in results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
