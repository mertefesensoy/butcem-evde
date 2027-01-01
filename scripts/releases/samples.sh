#!/usr/bin/env bash
# Lets every release write its sample files again, with its own code.
#
#   bash scripts/releases/samples.sh <folder>
#
#   in : Packages/MoneyCore/Tests/MoneyCoreTests/Fixtures/releases/releases.txt. The core of a release that is out comes
#        from its commit, fetched when it isn't there; the one of the next release comes from this folder.
#   out: <folder>/<release>/*.json and *.txt. Exit 1 when a release can't be built, can't read its own file, or writes
#        different bytes the second time.
#   Needs Swift, so it runs in CI (job "Files of earlier releases"). Compare <folder> with Fixtures/releases.
#   covers: FR-STO-007
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
TESTS=$ROOT/Packages/MoneyCore/Tests/MoneyCoreTests
mkdir -p "$1"; OUT=$(cd "$1" && pwd); WORK=$(mktemp -d)

write() { # name, commit, flags
  local place=$WORK/$1 flags=() flag
  mkdir -p "$place/Sources/Sample"
  if [ "$2" = "-" ]; then
    cp -R "$ROOT/Packages/MoneyCore/Sources/MoneyCore" "$place/Sources/MoneyCore"
  else
    git -C "$ROOT" cat-file -e "$2^{commit}" 2>/dev/null || git -C "$ROOT" fetch -q --depth 1 origin "$2"
    git -C "$ROOT" archive "$2" Packages/MoneyCore/Sources/MoneyCore | tar -x -C "$place" --strip-components=2
  fi
  cp "$ROOT/scripts/releases/main.swift" "$TESTS/ReleaseSample.swift" "$place/Sources/Sample/"
  cat > "$place/Package.swift" <<'P'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Sample", platforms: [.macOS(.v14)], targets: [
    .target(name: "MoneyCore"), .executableTarget(name: "Sample", dependencies: ["MoneyCore"]),
])
P
  for flag in $3; do flags+=(-Xswiftc "-D$flag"); done
  swift build --package-path "$place" ${flags[@]+"${flags[@]}"}
  "$place/.build/debug/Sample" "$OUT/$1"
  "$place/.build/debug/Sample" "$place/again"
  diff -r "$OUT/$1" "$place/again" || { echo "✖ $1 writes different bytes each time"; return 1; }
  echo "✔ $1, from ${2/#-/this branch}: $(cd "$OUT/$1" && ls | tr '\n' ' ')"
}

# The app's version needs a line of its own, and only the last line may still wait for its commit.
VERSION=$(sed -n "s/^const VERSION = '\(.*\)';$/\1/p" "$ROOT/scripts/xcode/project.mjs")
names=() jobs=() waiting=''
while IFS='|' read -r name commit flags _; do
  name=$(echo $name) commit=$(echo $commit) flags=$(echo $flags)
  case "$name" in ''|'#'*) continue ;; esac
  [ -z "$waiting" ] || { echo "✖ releases.txt: $waiting is out, because $name comes after it. Write its commit down"; exit 1; }
  [ "$commit" != "-" ] || waiting=$name
  write "$name" "$commit" "$flags" > "$WORK/$name.log" 2>&1 & names+=("$name") jobs+=($!)
done < "$TESTS/Fixtures/releases/releases.txt"
[ -n "$VERSION" ] && [ "${names[-1]}" = "$VERSION" ] || { echo "✖ releases.txt ends with ${names[-1]}, the app is version $VERSION"; exit 1; }
bad=0
for i in "${!names[@]}"; do
  if wait "${jobs[$i]}"; then tail -1 "$WORK/${names[$i]}.log"; else bad=1; echo "✖ ${names[$i]}"; tail -40 "$WORK/${names[$i]}.log"; fi
done
exit $bad
