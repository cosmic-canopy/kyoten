# tools/examples.sh — what tools/test.sh and the record scripts share about an example game (sourced, never run): its
# web build as a player gets it, its measurement, and the emcc that built it (the first slice's step 10, KYR-14). An
# example is its own repository, cloned under examples/games/, and its records sit in it: web-size.json, its web code
# held by tools/web-size.mjs, and lines.json, its own lines held by tools/game-lines.mjs. The gate holds an example to
# them; tools/update-web-size.sh and tools/update-lines.sh write them, each with its reason.
#
# Each takes the kama binary as $KAMA and the built kyoten tool as $KYOTEN, as the gate has them.

# The game at `$1` built for the web through the kyoten tool at --release, as a player gets it, into `$2` (its .js; the
# .wasm and .data beside it). The build's log goes to `$3`. The build is named by its absolute path, the build
# machine's own folders in it, and its JS must name its data file alone all the same, as `dataNamedAlone` holds, so
# the same build measures the same wherever it is made.
buildExampleWeb() {
    local game="$1" js="$2" log="$3" at
    mkdir -p "$(dirname "$js")" "$(dirname "$log")"
    at="$(cd "$(dirname "$js")" && pwd)"
    if ! "$KYOTEN" build "$game/kama.json" --kama "$KAMA" --release --target WASM -o "$at/$(basename "$js")" \
            > "$log" 2>&1; then
        tail -20 "$log"
        return 1
    fi
}

# Whether the build whose .js is `$1` names its data file alone (`datafile_<name>.data`). kama names a preloaded data
# file by the name the page fetches since 0.9.1081; before it, emscripten's file packager wrote the path the build was
# given into the JS, so a build named by a folder shipped that folder, the build machine's own when the path was
# absolute, and measured differently wherever it was built. This holds that on a build named by its absolute path.
dataNamedAlone() {
    local js="$1" name
    name="$(basename "${js%.js}").data"
    grep -q "\"datafile_$name\"" "$js"
}

# "<wasm> <js>", each in bytes after brotli, of the build whose .js is `$1`, and " <audio>" after them for a game at `$2`
# that sounds: the audio program its page packs, which the tool leaves there for such a game and no other.
measureExampleWeb() {
    local audio="$2/out/kyoten/assets/audio_worklet.js"
    if [ -f "$audio" ]; then node tools/web-size.mjs measure "${1%.js}.wasm" "$1" "$audio"
    else node tools/web-size.mjs measure "${1%.js}.wasm" "$1"; fi
}

# The emcc a web build is made with: a build's bytes are its toolchain's as much as its source's, so the record keeps an
# entry per emcc.
emccVersion() { emcc -dumpversion 2>/dev/null | tr -d '\r'; }
