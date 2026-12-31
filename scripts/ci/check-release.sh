#!/usr/bin/env bash
# check-release.sh <Release Sip.app> <Debug Sip.app>
#
# Looks at the finished programs instead of the source:
#   1. a release build has none of the test code from App/Debug, and the Debug build does (otherwise the
#      check would be looking for the wrong words);
#   2. a release build uses none of the system's networking and links only Apple's libraries.
# Swift keeps text of 15 bytes or less inside the instructions, so the words searched for are longer.
# Exit 1 on any problem.
# covers: FR-SEC-003
set -euo pipefail
RELEASE=$1 DEBUG=$2
TEST_CODE="needs whole milliseconds|ScreenReady"
NETWORK='URLSession|URLRequest|URLConnection|NWConnection|NWListener|NWPath|nw_connection|WKWebView|AsyncImage|CFSocket|CFStreamCreatePair|_(socket|connect|getaddrinfo|gethostbyname|dlopen)$'
FRAMEWORKS='/(Network|CFNetwork|WebKit|SafariServices|CloudKit|MultipeerConnectivity)\.framework/'

programs() { find "$1" -type f -exec sh -c 'file -b "$1" | grep -q Mach-O' _ {} \; -print; }
words() { programs "$1" | while IFS= read -r p; do strings -a "$p"; done; }
failed=0
problem() { echo "::error::$1"; failed=1; }

words "$DEBUG" > /tmp/debug-words; words "$RELEASE" > /tmp/release-words
for word in "needs whole milliseconds" "ScreenReady"; do
  grep -qF "$word" /tmp/debug-words || problem "the Debug build doesn't contain \"$word\", so this check proves nothing"
done
if grep -E "$TEST_CODE" /tmp/release-words; then problem "the release build contains test code"; fi

list=$(programs "$RELEASE")
[ -n "$list" ] || { problem "no programs in $RELEASE"; exit 1; }
while IFS= read -r p; do
  nm -u "$p" > /tmp/needs; otool -L "$p" | tail -n +2 | awk '{print $1}' > /tmp/links
  echo "$p: $(wc -l < /tmp/needs) outside symbols, $(wc -l < /tmp/links) libraries"
  grep -q SwiftUI /tmp/needs || problem "$p: found no SwiftUI symbols, so the list can't be right"
  if grep -E "$NETWORK" /tmp/needs; then problem "$p uses the network"; fi
  if grep -E "$FRAMEWORKS" /tmp/links; then problem "$p links a networking framework"; fi
  if grep -vE '^(/System/Library/|/usr/lib/)' /tmp/links; then problem "$p links something that isn't Apple's"; fi
done <<< "$list"
[ $failed = 0 ] && echo "✔ the release build has no test code, no networking and only Apple's libraries"
exit $failed
