#!/usr/bin/env python3
"""Make (or reuse) one iPhone and one iPad simulator on the newest iOS runtime and print
IPHONE=<udid>, IPHONE_MAX=<udid> and IPAD=<udid> for $GITHUB_ENV. Prefers iPhone 17 Pro, iPhone 17 Pro Max
(the 6.9-inch size the App Store asks for) and iPad Pro 13-inch."""
import json
import re
import subprocess
import sys


def sim(*args):
    return subprocess.run(["xcrun", "simctl", *args], check=True, capture_output=True, text=True).stdout


def version(rt):
    return tuple(int(x) for x in re.findall(r"\d+", rt.get("version", "0")))


runtimes = [r for r in json.loads(sim("list", "runtimes", "-j"))["runtimes"] if r.get("isAvailable") and r.get("platform", r["name"]).startswith("iOS")]
if not runtimes:
    sys.exit("no iOS simulator runtime")
rt = max(runtimes, key=version)
types = json.loads(sim("list", "devicetypes", "-j"))["devicetypes"]
names = {t["name"]: t["identifier"] for t in types}
supported = {t["identifier"] for t in rt.get("supportedDeviceTypes", [])} or set(names.values())


def pick(prefs, pattern):
    for p in prefs:
        if p in names and names[p] in supported:
            return p
    cands = sorted([n for n in names if re.search(pattern, n) and names[n] in supported])
    if not cands:
        sys.exit(f"no simulator type like {pattern}")
    return cands[-1]


iphone = pick(["iPhone 17 Pro", "iPhone 16 Pro", "iPhone 17", "iPhone 16"], r"^iPhone \d+ Pro$")
iphone_max = pick(["iPhone 17 Pro Max", "iPhone 16 Pro Max"], r"^iPhone \d+ Pro Max$")
ipad = pick(["iPad Pro 13-inch (M5)", "iPad Pro 13-inch (M4)", "iPad Air 13-inch (M3)"], r"^iPad Pro 13")
out = {}
for key, name in (("IPHONE", iphone), ("IPHONE_MAX", iphone_max), ("IPAD", ipad)):
    udid = sim("create", f"SOI {name}", names[name], rt["identifier"]).strip()
    out[key] = udid
    print(f"{key}={udid}")
    print(f"{key}_NAME={name}")
print(f"IOS_RUNTIME={rt['name']}", file=sys.stderr)
for k, n in (("IPHONE", iphone), ("IPHONE_MAX", iphone_max), ("IPAD", ipad)):
    print(f"{k}: {n} on {rt['name']}", file=sys.stderr)
