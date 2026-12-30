#!/usr/bin/env bash
# home-screen.sh <simulator id> <Sip.app> <out dir> <device>
#
# Takes pictures of the Home Screen with the app's icon and its label, light and dark:
# <out dir>/home-screen-<device>-<light|dark>-tr.png. The simulator must be booted; it may be booted again.
#
# simctl can't swipe, and a new app lands on a later page. So this puts the app first on the first page, in
# SpringBoard's own list of icons, and starts SpringBoard again. That start can hang on a black display with a
# spinner (run 52695975182: still there after two minutes). Then the whole simulator is booted again, twice at
# most. A picture counts only when our icon's colours are in the place of the first icon, and the names under
# the icons there differ from those without the app.
set -euo pipefail
SIM=$1 APP=$2 OUT=$3 DEVICE=$4
here=$(cd "$(dirname "$0")" && pwd)
BID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")
STATE="$HOME/Library/Developer/CoreSimulator/Devices/$SIM/data/Library/SpringBoard/IconState.plist"
work=$(mktemp -d)
trap 'rm -rf "$work"; xcrun simctl ui "$SIM" appearance light' EXIT
mkdir -p "$OUT"

# steady <file> <seconds>: a picture that came out the same three times, one second apart
steady() {
  local before="" now same=0 end=$((SECONDS + $2))
  while [ $SECONDS -lt $end ]; do
    if xcrun simctl io "$SIM" screenshot "$1" >/dev/null 2>&1; then
      now=$(shasum "$1" | cut -d' ' -f1)
      if [ "$now" = "$before" ]; then same=$((same + 1)); else same=0; fi
      [ $same -ge 2 ] && return 0
      before=$now
    fi
    sleep 1
  done
  WHY="never came to rest in $2 s"; return 1
}

# icon <file> [<file without the app>]: is our icon first on the page, with its own name under it?
icon() {
  local file
  for file in "$@"; do sips -s format bmp "$file" --out "$work/$(basename "$file" .png).bmp" >/dev/null; done
  WHY=$(python3 "$here/home-icon.py" "$work/$(basename "$1" .png).bmp" ${2:+"$work/$(basename "$2" .png).bmp"})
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
}

clock() { xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3; }

# show <first|away> <file>: arranges the icons and takes the picture. SpringBoard alone starts in seconds, a
# simulator in a minute or two, so that comes second.
show() {
  arrange "$1"
  xcrun simctl spawn "$SIM" launchctl kickstart -k system/com.apple.SpringBoard ||
    xcrun simctl spawn "$SIM" launchctl stop com.apple.SpringBoard || true
  sleep 5
  for try in 1 2 3; do
    clock || true
    if steady "$2" 60 && { [ "$1" = away ] || icon "$2" "$work/without.png"; }; then return 0; fi
    echo "$(date +%T) $1, try $try: $WHY"
    [ $try = 3 ] && break
    xcrun simctl shutdown "$SIM" || true
    arrange "$1" # SpringBoard may have written its own list on the way out
    xcrun simctl boot "$SIM"
    xcrun simctl bootstatus "$SIM" >/dev/null
    sleep 5
  done
  mkdir -p "$OUT/failed"; cp "$2" "$OUT/failed/" 2>/dev/null || true
  echo "::error::Home Screen, $1: $WHY"; return 1
}

# iOS puts a blue dot beside the name of a new app until it has been opened, and the dot takes room from the
# name. Installing again would bring it back.
xcrun simctl get_app_container "$SIM" "$BID" >/dev/null 2>&1 || xcrun simctl install "$SIM" "$APP"
xcrun simctl launch "$SIM" "$BID" >/dev/null; sleep 5
xcrun simctl terminate "$SIM" "$BID" 2>/dev/null || true
xcrun simctl ui "$SIM" appearance light
for _ in $(seq 30); do [ -f "$STATE" ] && break; sleep 1; done
show away "$work/without.png"
show first "$work/with.png"
for look in light dark; do
  picture="$OUT/home-screen-$DEVICE-$look-tr.png"
  xcrun simctl ui "$SIM" appearance $look; sleep 2
  if ! steady "$picture" 60 || ! icon "$picture"; then
    mkdir -p "$OUT/failed"; mv "$picture" "$OUT/failed/" 2>/dev/null || true
    echo "::error::$picture: $WHY"; exit 1
  fi
  echo "$(date +%T) $picture"
done
