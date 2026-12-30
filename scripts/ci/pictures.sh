#!/usr/bin/env bash
# pictures.sh <simulator id> <app> <out dir> <prefix> <name=launch arguments>...
#
# Opens the app once per look (light, dark) and per named set of launch arguments, waits until two
# pictures in a row are identical, and saves <out dir>/<prefix>-<look>-<name>.png.
# A fixed wait would be wrong here: the runner's simulators are sometimes ten times slower than usual.
# The simulator must be booted. Exits 1 if any picture never became steady.
set -euo pipefail
SIM=$1 APP=$2 OUT=$3 PREFIX=$4; shift 4
BID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")
mkdir -p "$OUT"
xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl install "$SIM" "$APP"
unsteady=0
for look in light dark; do
  xcrun simctl ui "$SIM" appearance "$look"
  for item in "$@"; do
    file="$OUT/$PREFIX-$look-${item%%=*}.png"
    # shellcheck disable=SC2086 # the arguments are meant to be split
    xcrun simctl launch --terminate-running-process "$SIM" "$BID" ${item#*=} >/dev/null
    sleep 3; before=""; steady=no
    for _ in $(seq 20); do
      xcrun simctl io "$SIM" screenshot "$file" >/dev/null 2>&1 || true
      now=$(shasum "$file" 2>/dev/null | cut -d' ' -f1)
      if [ -n "$now" ] && [ "$now" = "$before" ]; then steady=yes; break; fi
      before=$now; sleep 2
    done
    echo "$(date +%T) $file steady=$steady"
    [ "$steady" = yes ] || unsteady=1
  done
done
exit $unsteady
