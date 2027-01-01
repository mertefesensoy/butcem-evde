#!/usr/bin/env bash
# Throw-away. probe-tab.sh <simulator> <out>: starts Hedef on the first frame of the drop again and again with the old,
# the repaired and a wrong app, half of the time on a busy Mac, and measures the name of the selected tab each time.
set -euo pipefail
SIM=$1 OUT=$2; here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$OUT"
python3 -m venv /tmp/pillow; /tmp/pillow/bin/pip install --quiet pillow
xcrun simctl ui "$SIM" appearance light; xcrun simctl ui "$SIM" content_size large
xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
for app in old repaired light; do mkdir -p "apps/$app"; tar -xzf "$app-app.tgz" -C "apps/$app"; done
BID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" apps/old/Sip.app/Info.plist)
start() { # <ready name> <arguments>...
  local name=$1; shift; rm -f "$READY"
  xcrun simctl launch --terminate-running-process "$SIM" "$BID" -sample 1 -today 2026-12-29 -still 1 "$@" -AppleLanguages "(tr)" -AppleLocale tr_TR >/dev/null || return 1
  for _ in $(seq 600); do grep -qx -- "$name" "$READY" 2>/dev/null && return 0; sleep 0.2; done; return 1
}
steady() { # <file>: two pictures in a row are the same, as in screens.sh
  local before="" now
  for _ in $(seq 20); do
    xcrun simctl io "$SIM" screenshot "$1" >/dev/null 2>&1 || { sleep 1; continue; }
    now=$(shasum "$1" | cut -d' ' -f1); [ "$now" = "$before" ] && return 0; before=$now; sleep 1
  done; return 1
}
n=0
block() { # <app> <times>
  xcrun simctl install "$SIM" "apps/$1/Sip.app"; READY="$(xcrun simctl get_app_container "$SIM" "$BID" data)/tmp/ready.txt"
  local i busy pids=() file
  for i in $(seq "$2"); do
    n=$((n + 1)); busy=quiet; pids=()
    if [ $((i % 2)) = 0 ]; then busy=busy; for _ in 1 2 3 4 5 6; do yes > /dev/null & pids+=($!); done; fi
    file=$(printf "%s/%03d-%s-%s.png" "$OUT" "$n" "$1" "$busy")
    # The same screen as in CI comes before it.
    if start bos-borc -sheet bos-borc && start hedef -tab hedef -moment 0 && steady "$file"; then :; else echo "$n $1 $busy no-picture" | tee -a "$OUT/results.txt"; fi
    if [ $busy = busy ]; then kill "${pids[@]}" 2>/dev/null || true; wait "${pids[@]}" 2>/dev/null || true; fi
  done
  /tmp/pillow/bin/python "$here/probe-measure.py" "$OUT"
}
echo "first start"; xcrun simctl install "$SIM" apps/old/Sip.app; READY="$(xcrun simctl get_app_container "$SIM" "$BID" data)/tmp/ready.txt"
for _ in 1 2 3; do start hedef -tab hedef && break; done
block old 20; block repaired 20; block light 6; block repaired 20; block old 20; block old 20; block repaired 20
cat "$OUT/summary.txt"
