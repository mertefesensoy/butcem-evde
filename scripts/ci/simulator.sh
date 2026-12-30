#!/usr/bin/env bash
# simulator.sh "<device name>": prints the id of that simulator on the newest iOS that has it.
# Exits 1 with the list of devices when there is none.
set -euo pipefail
xcrun simctl list devices available -j | python3 -c '
import json, re, sys
want, found, names = sys.argv[1], [], set()
for runtime, devices in json.load(sys.stdin)["devices"].items():
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    for d in devices if m else []:
        names.add(d["name"])
        if d["name"] == want:
            found.append(((int(m[1]), int(m[2])), d["udid"]))
if not found:
    sys.exit("no simulator called " + want + "; there are: " + ", ".join(sorted(names)))
print(max(found)[1])
' "$1"
