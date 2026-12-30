#!/usr/bin/env bash
# tools/update-web-size.sh — writes a game's web-size record, a template's or an example's, run on purpose with the reason for its new size
# (the first slice's step 10, KYR-14; web-and-native.md § Decided, question 4). The gate never writes it: tools/test.sh
# builds the game for the web through the kyoten tool at --release, as a player gets it, measures its wasm plus its JS,
# and the audio program of a game that sounds, at brotli quality 11 (tools/web-size.mjs) and fails when that is above
# the record. This builds and measures the same way (tools/examples.sh), and appends the measurement to <game>/web-size.json with the date, the kama and emcc it was
# built with and the reason. A raise is never refused, and takes its reason; so does a drop, so the record keeps
# identifying growth. Review the change in its diff, run tools/test.sh, which must pass, and commit the record where
# the game lives: here for a template, in the example's own repository for an example.
#
#   tools/update-web-size.sh templates/hello-cube "<why>"
#   tools/update-web-size.sh examples/games/fps "<why>"
#
# It needs emcc and node, as the gate's web legs do (run it from an interactive UCRT64 shell on Windows, bash -lic), and
# the kyoten tool built (`tools/kama build tools/kyoten/kama.json -o tools/kyoten/out/kyoten`).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
. tools/examples.sh

game="${1:-}"
why="${2:-}"
if [ -z "$game" ] || [ ! -f "$game/kama.json" ]; then
    echo "update-web-size: name a game folder holding a kama.json: tools/update-web-size.sh <game> \"<why>\"" >&2
    exit 1
fi
if [ -z "${why// /}" ]; then
    echo "update-web-size: a record takes a written reason: tools/update-web-size.sh <game> \"<why>\"" >&2
    exit 1
fi
if ! command -v emcc >/dev/null 2>&1 || ! command -v node >/dev/null 2>&1; then
    echo "update-web-size: needs emcc and node on PATH (run from an interactive UCRT64 shell, bash -lic)" >&2
    exit 1
fi
KAMA="$(tools/kama --which)"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) EXE=.exe ;; *) EXE= ;; esac
KYOTEN="tools/kyoten/out/kyoten$EXE"
[ -x "$KYOTEN" ] || { echo "update-web-size: no kyoten tool at $KYOTEN (build it first)" >&2; exit 1; }
"$KAMA" pkg install "$game/kama.json" > /dev/null
name="$(basename "$game")"
js="engine/tests/out/games/$name/web-release/$name.js"
buildExampleWeb "$game" "$js" "engine/tests/out/games/$name-web-release.log"
dataNamedAlone "$js" || {
    echo "update-web-size: $js names its data file by a folder, so its size depends on where it was built (kama names it alone since 0.9.1081)" >&2
    exit 1
}
read -r wasmBytes jsBytes audioBytes <<< "$(measureExampleWeb "$js" "$game")"
version="$("$KAMA" --version | tr -d '\r' | sed 's/^kama //')"
node tools/web-size.mjs record "$game/web-size.json" "$wasmBytes" "$jsBytes" "$version" "$(emccVersion)" "$why" ${audioBytes:+"$audioBytes"}
