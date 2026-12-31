#!/usr/bin/env bash
# simulator.sh "<device name>": prints the id of that simulator on the newest iOS that has it.
# When the image has no such simulator but its newest iOS supports the device, it makes one
# (the iPhone SE is only there that way). Exits 1 with the list of devices when neither works.
set -euo pipefail
xcrun simctl list -j devices devicetypes runtimes 2>/dev/null | python3 -c '
import json, re, subprocess, sys
want, all = sys.argv[1], json.load(sys.stdin)
found, names = [], set()
for runtime, devices in all["devices"].items():
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    for d in devices if m else []:
        if not d.get("isAvailable"):
            continue
        names.add(d["name"])
        if d["name"] == want:
            found.append(((int(m[1]), int(m[2])), d["udid"]))
if found:
    print(max(found)[1])
    sys.exit()
for runtime in sorted((r for r in all["runtimes"] if r.get("isAvailable") and r["identifier"].split(".")[-1].startswith("iOS")),
                      key=lambda r: [int(n) for n in r["version"].split(".")], reverse=True):
    for kind in runtime.get("supportedDeviceTypes", []):
        if kind["name"] == want:
            made = subprocess.run(["xcrun", "simctl", "create", want, kind["identifier"], runtime["identifier"]],
                                  capture_output=True, text=True)
            if made.returncode == 0:
                print(made.stdout.strip())
                sys.exit()
            sys.exit("could not make " + want + ": " + made.stderr)
sys.exit("no simulator called " + want + "; there are: " + ", ".join(sorted(names)))
' "$1"
