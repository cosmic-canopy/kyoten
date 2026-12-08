#!/usr/bin/env bash
# tools/update-lines.sh — writes a game's line record, a template's or an example's, run on purpose with the reason for its new count (the
# first slice's step 10; KYR-14: raising the count "points to a decision that needs to be made"). The gate never writes
# it: tools/test.sh counts the game's own lines (tools/game-lines.mjs) and fails when they are above the record. This
# counts them the same way and appends the count to <game>/lines.json with the date and the reason. A raise is never
# refused, and takes its reason; so does a drop. Review the change in its diff, run tools/test.sh, which must pass, and
# commit the record where the game lives: here for a template, in the example's own repository for an example.
#
#   tools/update-lines.sh templates/hello-cube "<why>"
#   tools/update-lines.sh examples/games/fps "<why>"
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

game="${1:-}"
why="${2:-}"
if [ -z "$game" ] || [ ! -f "$game/kama.json" ]; then
    echo "update-lines: name a game folder holding a kama.json: tools/update-lines.sh <game> \"<why>\"" >&2
    exit 1
fi
if [ -z "${why// /}" ]; then
    echo "update-lines: a record takes a written reason: tools/update-lines.sh <game> \"<why>\"" >&2
    exit 1
fi
command -v node >/dev/null 2>&1 || { echo "update-lines: needs node on PATH" >&2; exit 1; }
node tools/game-lines.mjs record "$game/lines.json" "$game" "$why"
