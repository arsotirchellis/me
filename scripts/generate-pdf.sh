#!/usr/bin/env bash
# Regenerates the committed CV PDF from index.html using headless Chrome.
# Run from anywhere; output lands at the repo root, where the
# "Download CV" button expects it. Re-run after every content change.
#
# Chrome sometimes doesn't exit after printing, so we launch it in the
# background, wait for the PDF to appear, and kill it ourselves.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
OUT="$REPO_ROOT/Archontellis-Rafail-Sotirchellis-CV.pdf"
PROFILE="$(mktemp -d)"

cleanup() {
    kill "$CHROME_PID" 2>/dev/null || true
    wait "$CHROME_PID" 2>/dev/null || true
    rm -rf "$PROFILE" 2>/dev/null || true
}
trap cleanup EXIT

rm -f "$OUT"

"$CHROME" \
    --headless=new \
    --disable-gpu \
    --user-data-dir="$PROFILE" \
    --no-pdf-header-footer \
    --print-to-pdf="$OUT" \
    "file://$REPO_ROOT/index.html" \
    >/dev/null 2>&1 &
CHROME_PID=$!

for _ in $(seq 1 60); do
    if [[ -s "$OUT" ]]; then
        sleep 1 # let the write finish
        echo "Wrote $OUT ($(du -h "$OUT" | cut -f1))"
        exit 0
    fi
    sleep 0.5
done

echo "Timed out waiting for Chrome to write $OUT" >&2
exit 1
