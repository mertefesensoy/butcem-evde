#!/usr/bin/env bash
# audit.sh <normal|largest> <screens> <xcodebuild's options for the tests and the simulator>...
# Audits the screens (a list from `screens.mjs --audits`, joined with commas) at one text size.
#
# When the simulator stops answering, XCTest ends the whole test, and nobody looks at the screens behind that
# one (run 52687650605). So this says where it stopped, which is a failure in any case, and starts again with
# the screens that are left, the one that hung last. At most three times in all.
#
# Writes audits-<size>-<try>.xcresult and audits-<size>-<try>.log. Exit 1 when the audit found something, when
# a screen hung, or when nobody looked at a screen.
set -o pipefail # no -u: macOS's bash 3.2 takes an empty list for an unset one
SIZE=$1 LEFT=$2; shift 2
case $SIZE in
  normal) TEST=testEveryScreenPassesTheAudit LARGEST=false ;;
  largest) TEST=testEveryScreenPassesTheAuditAtTheLargestText LARGEST=true ;;
  *) echo "::error::normal or largest, not $SIZE"; exit 2 ;;
esac
failed=0
for try in 1 2 3; do
  log="audits-$SIZE-$try.log"
  echo "Audits at the $SIZE text, try $try: $LEFT"
  TEST_RUNNER_SCREENS=$LEFT xcodebuild test-without-building "$@" "-only-testing:SipUITests/AccessibilityTests/$TEST" \
    -resultBundlePath "audits-$SIZE-$try.xcresult" 2>&1 | tee "$log" \
    | grep --line-buffered -E "error:|Test Case|Executed|AUDIT|\*\* " || failed=1
  IFS=, read -ra asked <<< "$LEFT"
  left=()
  for screen in "${asked[@]}"; do
    grep -q "^AUDITED ${screen%% *} largest=$LARGEST" "$log" || left+=("$screen")
  done
  LEFT=""
  [ ${#left[@]} = 0 ] && break
  failed=1
  echo "::error::The audits at the $SIZE text stopped at ${left[0]%% *}"
  for screen in "${left[@]:1}" "${left[0]}"; do LEFT="${LEFT:+$LEFT,}$screen"; done
done
[ -z "$LEFT" ] || echo "::error::Nobody looked at these screens at the $SIZE text: $LEFT"
exit $failed
