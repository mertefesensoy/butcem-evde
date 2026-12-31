#!/usr/bin/env bash
# watch.sh [minutes] [job name part]
#
# Waits for CI on the commit that is checked out here, then prints each job's result and, for a
# failure, the lines that matter. With a job name part ("Linux", "iOS", "Checks") it waits only for
# that job. Default: 9 minutes, so it fits in one foreground command.
# A job that was skipped is named as not run: green then says nothing about it.
# Exit: 0 green, 1 failed, 2 still running (run it again), 3 no run for this commit (was it pushed?).
set -uo pipefail
here=$(cd "$(dirname "$0")/../.." && pwd)
sha=$(git -C "$here" rev-parse HEAD); repo=mertefesensoy/butcem-evde; only=${2:-}
end=$(( $(date +%s) + ${1:-9} * 60 )); last=""
while :; do
  run=$(gh run list -R $repo --workflow ci.yml --commit "$sha" --limit 1 --json databaseId --jq '.[0].databaseId // empty' 2>/dev/null)
  if [ -n "$run" ]; then
    jobs=$(gh api "repos/$repo/actions/runs/$run/jobs" --jq '.jobs[]|"\(.id)|\(.name)|\(.status)|\(.conclusion // "-")"' 2>/dev/null | grep -F "$only")
    line=$(echo "$jobs" | cut -d'|' -f2- | paste -sd' ' -)
    [ "$line" != "$last" ] && echo "$(date +%T) run $run: $line"; last=$line
    failed=$(echo "$jobs" | grep -E '\|(failure|timed_out|cancelled)$' | grep -v '|cancelled$' || true)
    if [ -n "$failed" ]; then
      echo "$failed" | while IFS='|' read -r id name _; do
        echo "=== $name failed: https://github.com/$repo/actions/runs/$run/job/$id"
        gh api --allow-escape-sequences "repos/$repo/actions/jobs/$id/logs" | sed -E $'s/\x1b\\[[0-9;]*m//g; s/^[0-9TZ:.-]+ //' \
          | grep -vE '^\s*$|^##\[(group|endgroup)' | grep -E 'error|warning:|✖|✘|failed|Fatal|##\[error' | sort -u | head -60
      done
      exit 1
    fi
    if [ -n "$jobs" ] && ! echo "$jobs" | grep -qvE '\|completed\|'; then
      if echo "$jobs" | grep -q '|cancelled$'; then echo "cancelled: a newer push replaced it"; exit 1; fi
      echo "$jobs" | grep '|skipped$' | cut -d'|' -f2 | sed 's/$/: NOT RUN (put [ios] in the last commit message to ask for it)/' || true
      echo "green: https://github.com/$repo/actions/runs/$run"; exit 0
    fi
  fi
  if [ "$(date +%s)" -ge "$end" ]; then [ -n "$run" ] && exit 2 || exit 3; fi
  sleep 15
done
