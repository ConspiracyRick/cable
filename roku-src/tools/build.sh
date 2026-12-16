#!/bin/sh
# Cable Roku: validate, then zip with files at the root.
set -e
cd "$(dirname "$0")/.."
python3 tools/check.py
OUT=../roku-app/cable-roku-2.1.zip
rm -f "$OUT"
zip -q -r -X "$OUT" manifest source components images fonts -x '*.DS_Store'
cp "$OUT" ../roku-app/cable-roku.zip
unzip -l "$OUT" | tail -1
