#!/usr/bin/env bash
# screens.sh <simulator id> <Sip.app> <out dir> <small|large|se> <tr> <look>...
#
# Takes a picture of every built screen (screens.mjs) in each look: light, dark, light-xxl (the largest
# accessibility text size), dark-xxl. Saves <out dir>/<screen>-<device>-<light|dark>-<language>[-xxl].png.
# The simulator must be booted.
#
# A picture counts only when
#   1. the app has said that this very screen is up (tmp/ready.txt, see App/Debug/ScreenReady.swift),
#   2. two pictures in a row are identical, or differ only in a text cursor, which blinks and fades,
#   3. it isn't blank under the status bar, and
#   4. it isn't the same as another screen's. Frames of the signature moment may be alike, but four of the
#      six have to differ.
# Waiting for 2 alone isn't enough: on a slow runner two white launch screens in a row passed as steady
# (run 52676557559). Exit 1 if any screen has no such picture; the others are still taken, and the last
# picture of the failed one goes to <out dir>/failed.
set -euo pipefail
SIM=$1 APP=$2 OUT=$3 DEVICE=$4 LANGUAGE=$5; shift 5
here=$(cd "$(dirname "$0")" && pwd)
case $LANGUAGE in tr) LOCALE=tr_TR ;; *) echo "unknown language $LANGUAGE"; exit 1 ;; esac

list=$(node "$here/screens.mjs" --pictures "$DEVICE" light "$LANGUAGE")
if [ -z "$list" ]; then echo "::warning::No screen calls .ready() yet, so there are no pictures."; exit 0; fi

BID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")
mkdir -p "$OUT"
work=$(mktemp -d)
trap 'rm -rf "$work"; xcrun simctl ui "$SIM" content_size large; xcrun simctl ui "$SIM" appearance light' EXIT
xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$SIM" "$APP"
# iOS explains sliding across the letters once, in English and in the keyboard's place (run 52946926683, Yeni varlık).
xcrun simctl spawn "$SIM" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool YES ||
  echo "::warning::The keyboard's tip couldn't be turned off; look at the pictures with a keyboard"
READY="$(xcrun simctl get_app_container "$SIM" "$BID" data)/tmp/ready.txt"

# launch <launch arguments>: sets PID, or WHY when it fails
launch() {
  rm -f "$READY"
  PID=$(xcrun simctl launch --terminate-running-process "$SIM" "$BID" -sample 1 -today 2026-12-29 -still 1 "$@" \
    -AppleLanguages "($LANGUAGE)" -AppleLocale "$LOCALE" | awk '{print $NF}') || { WHY="simctl couldn't start the app"; return 1; }
}

# wait_ready <name> <seconds>: sets WHY when it fails
wait_ready() {
  local end=$((SECONDS + $2))
  until grep -qx -- "$1" "$READY" 2>/dev/null; do
    if ! kill -0 "$PID" 2>/dev/null; then WHY="the app stopped"; return 1; fi
    if [ $SECONDS -ge $end ]; then WHY="never ready in $2 s; ready were: $(paste -sd' ' "$READY" 2>/dev/null || echo none)"; return 1; fi
    sleep 0.5
  done
}

# colours <png>: prints how many colours there are under the status bar, counted in a very small copy
colours() {
  sips -z 86 40 -s format bmp "$1" --out "$work/tiny.bmp" >/dev/null && python3 - "$work/tiny.bmp" <<'PY'
import struct, sys
data = open(sys.argv[1], "rb").read()
start, = struct.unpack_from("<I", data, 10)
width, height = struct.unpack_from("<ii", data, 18)
size = struct.unpack_from("<H", data, 28)[0] // 8
row = (width * size + 3) // 4 * 4
rows = range(abs(height)) if height > 0 else range(abs(height) - 1, -1, -1)  # from the bottom up
below = list(rows)[: abs(height) * 9 // 10]
colours = {data[start + y * row + x * size : start + y * row + x * size + 3] for y in below for x in range(width)}
print(len(colours))
PY
}

# only_cursor <png> <png>: do the two differ in nothing but one spot of a text cursor's size?
only_cursor() {
  sips -s format bmp "$1" --out "$work/a.bmp" >/dev/null && sips -s format bmp "$2" --out "$work/b.bmp" >/dev/null &&
    python3 - "$work/a.bmp" "$work/b.bmp" <<'PY'
import struct, sys
a, b = (open(path, "rb").read() for path in sys.argv[1:])
start, = struct.unpack_from("<I", a, 10)
width, height = struct.unpack_from("<ii", a, 18)
size = struct.unpack_from("<H", a, 28)[0] // 8
row = (width * size + 3) // 4 * 4
if len(a) != len(b) or a[:start] != b[:start]:
    sys.exit(1)
rows = [y for y in range(start, start + abs(height) * row, row) if a[y:y + row] != b[y:y + row]]
columns = [x for y in rows for x in range(width) if a[y + x * size:y + (x + 1) * size] != b[y + x * size:y + (x + 1) * size]] if len(rows) <= 240 else []
sys.exit(0 if columns and rows[-1] - rows[0] < 240 * row and max(columns) - min(columns) < 12 else 1)
PY
}

# take <name> <file> <list of this look's hashes>: sets WHY when it fails
take() {
  local before="" now twin count
  WHY="never the same twice"
  for _ in $(seq 20); do
    xcrun simctl io "$SIM" screenshot "$2" >/dev/null 2>&1 || { WHY="simctl gave no picture"; sleep 1; continue; }
    now=$(shasum "$2" | cut -d' ' -f1)
    if [ "$now" = "$before" ] || { [ -n "$before" ] && only_cursor "$work/before.png" "$2"; }; then
      twin=$(awk -v h="$now" '$1 == h { print $2 }' "$3")
      count=$(colours "$2") || { WHY="the colours couldn't be counted"; return 1; }
      if [ "$count" -lt 4 ]; then WHY="blank"
      elif [ -n "$twin" ] && [ "${1#moment-}" = "$1" ]; then WHY="the same picture as $twin"
      else echo "$now $1" >> "$3"; return 0; fi
    fi
    before=$now; cp "$2" "$work/before.png"; sleep 1
  done
  return 1
}

# The first start after a boot can take minutes. It isn't part of any picture.
xcrun simctl ui "$SIM" content_size large
started=$SECONDS
read -r _ ready arguments <<< "$list"
# shellcheck disable=SC2086 # the arguments are meant to be split
launch $arguments && wait_ready "$ready" 420 || { echo "::error::The app never opened: $WHY"; exit 1; }
echo "$(date +%T) the app opened after $((SECONDS - started)) s; load $(sysctl -n vm.loadavg)"

failed=0
for look in "$@"; do
  xcrun simctl ui "$SIM" appearance "${look%-xxl}"
  suffix=""; size=large
  if [ "$look" != "${look%-xxl}" ]; then suffix=-xxl; size=accessibility-extra-extra-extra-large; fi
  xcrun simctl ui "$SIM" content_size $size
  seen="$work/$look"; : > "$seen"
  list=$(node "$here/screens.mjs" --pictures "$DEVICE" "$look" "$LANGUAGE")
  while read -r name ready arguments <&3; do
    file="$OUT/$name-$DEVICE-${look%-xxl}-$LANGUAGE$suffix.png"
    started=$SECONDS
    # shellcheck disable=SC2086
    if launch $arguments && wait_ready "$ready" 120 && take "$name" "$file" "$seen"; then
      echo "$(date +%T) $file $((SECONDS - started)) s"
    else
      failed=1; echo "::error::$file: $WHY"
      if [ -f "$file" ]; then mkdir -p "$OUT/failed"; mv "$file" "$OUT/failed/"; fi
    fi
  done 3<<< "$list"
  frames=$(grep -c ' moment-' "$seen" || true)
  different=$(grep ' moment-' "$seen" | cut -d' ' -f1 | sort -u | wc -l | tr -d ' ' || true)
  if [ "$frames" -gt 0 ] && [ "$different" -lt 4 ]; then
    failed=1; echo "::error::The moment stands still: only $different different pictures in $frames frames"
  fi
done
exit $failed
