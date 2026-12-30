#!/usr/bin/env bash
# home-screen.sh <simulator id> <Sip.app> <out dir> <device>
#
# Takes pictures of the Home Screen with the app's icon and its label, light and dark:
# <out dir>/home-screen-<device>-<light|dark>-tr.png. The simulator must be booted.
#
# simctl can't swipe, and a new app lands on a later page. So this puts the app first on the first page, in
# SpringBoard's own list of icons, and starts SpringBoard again. It fails when the Home Screen looks the same
# with and without the app on that page, because then the icon isn't in the picture.
set -euo pipefail
SIM=$1 APP=$2 OUT=$3 DEVICE=$4
BID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")
STATE="$HOME/Library/Developer/CoreSimulator/Devices/$SIM/data/Library/SpringBoard/IconState.plist"
work=$(mktemp -d)
trap 'rm -rf "$work"; xcrun simctl ui "$SIM" appearance light' EXIT
mkdir -p "$OUT"

# steady <file>: a picture that came out the same three times, one second apart
steady() {
  local before="" now same=0
  for _ in $(seq 60); do
    if xcrun simctl io "$SIM" screenshot "$1" >/dev/null 2>&1; then
      now=$(shasum "$1" | cut -d' ' -f1)
      if [ "$now" = "$before" ]; then same=$((same + 1)); else same=0; fi
      [ $same -ge 2 ] && return 0
      before=$now
    fi
    sleep 1
  done
  echo "::error::$1: the Home Screen never came to rest"; return 1
}

# arrange <first|away>: the app first on the first page, or on no page there
arrange() {
  python3 - "$STATE" "$BID" "$1" <<'PY'
import plistlib, sys
path, app, where = sys.argv[1:]
with open(path, "rb") as file:
    state = plistlib.load(file)
pages = [[icon for icon in page if icon != app] for page in state["iconLists"]]
# Widgets go to the end: they load whenever they like, and no picture would be steady.
apps = [icon for page in pages for icon in page if isinstance(icon, str)]
rest = [icon for page in pages for icon in page if not isinstance(icon, str)]
state["iconLists"] = [([app] if where == "first" else []) + apps[:7], apps[7:] + ([app] if where == "away" else []), rest]
with open(path, "wb") as file:
    plistlib.dump(state, file, fmt=plistlib.FMT_BINARY)
PY
  xcrun simctl spawn "$SIM" launchctl kickstart -k system/com.apple.SpringBoard ||
    xcrun simctl spawn "$SIM" launchctl stop com.apple.SpringBoard
  sleep 5
  xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
}

# iOS puts a blue dot beside the name of a new app until it has been opened, and the dot takes room from the
# name. Installing again would bring it back.
xcrun simctl get_app_container "$SIM" "$BID" >/dev/null 2>&1 || xcrun simctl install "$SIM" "$APP"
xcrun simctl launch "$SIM" "$BID" >/dev/null; sleep 5
xcrun simctl terminate "$SIM" "$BID" 2>/dev/null || true
xcrun simctl ui "$SIM" appearance light
for _ in $(seq 30); do [ -f "$STATE" ] && break; sleep 1; done
arrange away; steady "$work/without.png"
arrange first
for look in light dark; do
  xcrun simctl ui "$SIM" appearance $look; sleep 2
  steady "$OUT/home-screen-$DEVICE-$look-tr.png"
  echo "$(date +%T) $OUT/home-screen-$DEVICE-$look-tr.png"
done
if cmp -s "$work/without.png" "$OUT/home-screen-$DEVICE-light-tr.png"; then
  echo "::error::The icon isn't on the first page of the Home Screen"; exit 1
fi
