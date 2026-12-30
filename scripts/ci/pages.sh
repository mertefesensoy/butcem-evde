#!/usr/bin/env bash
# pages.sh <tests.xcresult> <out dir>
# One contact sheet per screen from what the audits kept: each screen from top to bottom, as pages.
set -euo pipefail
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
xcrun xcresulttool export attachments --path "$1" --output-path "$work/attachments"
if ! grep -q -- '-page1' "$work/attachments/manifest.json"; then echo "::warning::The tests kept no pages"; exit 0; fi
python3 -m venv "$work/pillow"; "$work/pillow/bin/pip" install --quiet pillow
"$work/pillow/bin/python" "$(dirname "$0")/contact-sheets.py" --pages "$work/attachments" "$2"
