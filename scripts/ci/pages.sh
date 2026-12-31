#!/usr/bin/env bash
# pages.sh <out dir> <tests.xcresult>...
# One contact sheet per screen from what the audits kept: each screen from top to bottom, as pages.
set -euo pipefail
OUT=$1; shift
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
for bundle in "$@"; do
  # xcodebuild writes this file last. Without it, xcresulttool waits for ever.
  [ -f "$bundle/Info.plist" ] || { echo "::warning::$bundle isn't finished, so its pages are missing"; continue; }
  xcrun xcresulttool export attachments --path "$bundle" --output-path "$work/attachments/$(basename "$bundle" .xcresult)"
done
if ! grep -rq -- '-page1' "$work/attachments" --include=manifest.json; then echo "::warning::The tests kept no pages"; exit 0; fi
python3 -m venv "$work/pillow"; "$work/pillow/bin/pip" install --quiet pillow
"$work/pillow/bin/python" "$(dirname "$0")/contact-sheets.py" --pages "$work/attachments" "$OUT"
