#!/usr/bin/env python3
"""Prints "<udid> <model-slug>" of the simulator to use for a device family (macOS + Xcode).

  python3 scripts/pick_simulator.py iphone|ipad [family=model-slug,...]

Picks the biggest screens, which App Store Connect wants for screenshots: the newest iPhone
Pro Max (6.9") and the iPad Pro 13-inch, on the newest iOS runtime. When no such simulator
exists, one is created. A model entry such as iphone=iphone-17-pro-max picks that model.
"""

import json
import os
import re
import subprocess
import sys


def slug(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def numbers(text: str) -> tuple:
    return tuple(int(n) for n in re.findall(r"\d+", text))


def simctl(*args: str):
    return json.loads(subprocess.check_output(["xcrun", "simctl", "list", *args, "-j"]))


def score(type_name: str, family: str, wanted: dict) -> int:
    """How well a device type fits: 3 asked for, 2 best size, 1 fallback, -1 no."""
    if family in wanted:
        return 3 if slug(type_name) == wanted[family] else -1
    if family == "iphone":
        if re.fullmatch(r"iPhone \d+ Pro Max", type_name):
            return 2
        return 1 if re.fullmatch(r"iPhone \d+ Pro", type_name) else -1
    if type_name.startswith("iPad Pro 13-inch"):
        return 2
    return 1 if type_name.startswith("iPad Pro") else -1


def main() -> int:
    family = sys.argv[1]
    wanted = dict(item.split("=", 1) for item in (sys.argv[2] if len(sys.argv) > 2 else "").split(",") if "=" in item)

    types = {item["identifier"]: item["name"] for item in simctl("devicetypes")["devicetypes"]}
    runtimes = [r for r in simctl("runtimes")["runtimes"] if r.get("platform") == "iOS" and r.get("isAvailable")]
    if not runtimes:
        print("No iOS simulator runtime installed (Xcode > Settings > Components).", file=sys.stderr)
        return 1
    newest_runtime = max(runtimes, key=lambda r: numbers(r["version"]))

    candidates = []
    for runtime, devices in simctl("devices", "available")["devices"].items():
        if "iOS" not in runtime:
            continue
        for device in devices:
            type_name = types.get(device.get("deviceTypeIdentifier", ""), device.get("name", ""))
            fit = score(type_name, family, wanted)
            if fit >= 0:
                candidates.append((fit, numbers(runtime.rsplit("iOS", 1)[-1]), numbers(type_name), device["udid"], type_name))
    best_type = max(
        ((score(name, family, wanted), numbers(name), identifier, name) for identifier, name in types.items()
         if identifier in {t["identifier"] for t in newest_runtime.get("supportedDeviceTypes", [])} or not newest_runtime.get("supportedDeviceTypes")),
        default=None,
    )
    if candidates:
        fit, _, _, udid, type_name = max(candidates)
        # A better model exists for the newest runtime but has no simulator yet: make one.
        if not best_type or best_type[0] <= fit:
            print(f"{udid} {slug(type_name)}")
            return 0
    if not best_type or best_type[0] < 0:
        print(f"No simulator type for {family} {wanted.get(family, '')}.", file=sys.stderr)
        return 1
    _, _, identifier, type_name = best_type
    udid = subprocess.check_output(
        ["xcrun", "simctl", "create", f"{os.environ.get('APP_TARGET', 'App')} {type_name}", identifier, newest_runtime["identifier"]],
        text=True,
    ).strip()
    print(f"Created simulator {type_name} on iOS {newest_runtime['version']}.", file=sys.stderr)
    print(f"{udid} {slug(type_name)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
