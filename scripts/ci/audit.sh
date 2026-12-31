#!/usr/bin/env bash
# audit.sh <normal|largest> <screens> <xcodebuild's options for the tests and the simulator>...
# Audits the screens (a list from `screens.mjs --audits`, joined with commas) at one text size.
# Needs SIM, the simulator's id, to restart it.
#
# When the simulator stops answering, XCTest ends the whole test, and nobody looks at the screens behind that
# one (run 52687650605). So this says where it stopped, which is a failure in any case, and starts again with
# the screens that are left, the one that hung last. At most three times in all. Before each new try it restarts
# the simulator: a dead one took the next try with it (run 52771219805). A try has 25 minutes,
# or TRY_SECONDS: that is for a simulator that froze, so give a slow Mac enough.
#
# At the largest text borc-kaydi comes last: the audit of its third page never finishes there, and in three of
# four attempts the simulator couldn't start another app one or two screens later (runs 52771219805, 52839254408).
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

if [ "$SIZE" = largest ]; then
  IFS=, read -ra asked <<< "$LEFT"
  LEFT="" END=""
  for screen in "${asked[@]}"; do
    case $screen in
      "borc-kaydi "*) END="$END,$screen" ;;
      *) LEFT="$LEFT,$screen" ;;
    esac
  done
  LEFT="$LEFT$END"
  LEFT="${LEFT#,}"
fi

# within <seconds> <command>...: ends the command and what it started when the time is over, and is then a failure.
# macOS has no `timeout`.
within() {
  perl -e '
    my $seconds = shift; my $pid = fork // die "fork: $!\n";
    if (!$pid) { setpgrp(0, 0); exec @ARGV or die "$ARGV[0]: $!\n" }
    $SIG{ALRM} = sub { warn "::error::$ARGV[0] took longer than $seconds s\n"; kill "TERM", -$pid; sleep 5; kill "KILL", -$pid };
    alarm $seconds;
    1 until waitpid($pid, 0) == $pid;
    exit($? & 127 ? 1 : $? >> 8)' "$@"
}

restart() {
  echo "Restarting the simulator"
  within 60 xcrun simctl shutdown "$SIM" || killall -9 com.apple.CoreSimulator.CoreSimulatorService
  within 420 xcrun simctl bootstatus "$SIM" -b | tail -1
  bash "$(dirname "$0")/settle.sh" 5
}

# After a breakdown xcodebuild waits ten minutes for the dead simulator's diagnostics.
quick=()
case "$(xcodebuild -help 2>&1)" in *-collect-test-diagnostics*) quick=(-collect-test-diagnostics never) ;; esac

failed=0
for try in 1 2 3; do
  log="audits-$SIZE-$try.log"
  [ $try = 1 ] || restart
  echo "Audits at the $SIZE text, try $try: $LEFT"
  TEST_RUNNER_SCREENS=$LEFT within "${TRY_SECONDS:-1500}" xcodebuild test-without-building "$@" "${quick[@]}" \
    "-only-testing:SipUITests/AccessibilityTests/$TEST" \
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
