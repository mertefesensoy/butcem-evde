#!/usr/bin/env bash
# watch-stalls.sh <test log> <out dir>: runs beside the tests until it is killed. Whenever the log has been silent
# for 25 seconds during an interface test, it records what the app and the simulator's Home Screen are doing (`sample`)
# and which processes are busy. A healthy interface test was never silent for more than 24 seconds.
# It changes nothing about the tests and never fails. Read the stack of the main thread: is it in our code?
LOG=$1 OUT=$2 WAIT=${STALL_SECONDS:-25}
mkdir -p "$OUT"
size=-1 silent=0 records=0
while [ $records -lt 12 ]; do
  sleep 5
  now=$(wc -c < "$LOG" 2>/dev/null || echo 0)
  if [ "$now" != "$size" ]; then size=$now silent=0; continue; fi
  silent=$((silent + 5))
  [ $silent -ge "$WAIT" ] || continue
  # Only while an interface test is running: between the bundles xcodebuild is silent for a minute anyway.
  test=$(grep -E "Test Case '-\[SipUITests" "$LOG" | tail -1)
  case $test in *started*) ;; *) continue ;; esac
  records=$((records + 1)) silent=0
  at="$OUT/$(date -u +%H%M%S)"
  echo "$(date -u +%T) silent for $WAIT s: $test"
  { echo "$test"; uptime; ps -Ao pid,ppid,etime,%cpu,comm -r | head -60; } > "$at-processes.txt" 2>&1
  for name in Sip SpringBoard; do
    pid=$(pgrep -x "$name" | tail -1)
    [ -z "$pid" ] || sudo -n sample "$pid" 3 -mayDie -file "$at-$name.txt" >/dev/null 2>&1 || echo "no sample of $name"
  done
done
