#!/usr/bin/env bash
# settle.sh [minutes]: waits until this Mac has finished what a simulator's boot started, 10 minutes at most.
#
# `simctl bootstatus` returns while iOS is still starting its own processes: the load of one minute was 116 to 316
# then, on three cores, and an app that starts into that can be deaf for minutes (docs/process/CI.md). So this waits
# until the load is below 10 twice in a row. That takes about three quiet minutes, because the load fades slowly.
# It never fails: on a Mac that doesn't get quiet, the tests simply start late.
end=$((SECONDS + ${1:-10} * 60)) quiet=0 asked=0
while :; do
  load=$(uptime | sed -E 's/.*averages?: *([0-9]+).*/\1/')
  [ "${load:-99}" -lt 10 ] && quiet=$((quiet + 1)) || quiet=0
  [ $((asked % 4)) = 0 ] && uptime
  [ $quiet -ge 2 ] && { echo "Quiet after $SECONDS s"; exit 0; }
  [ $SECONDS -ge $end ] && { echo "::warning::Still busy after $SECONDS s, starting anyway: $(uptime)"; exit 0; }
  asked=$((asked + 1)); sleep "${SETTLE_PAUSE:-15}"
done
