# tools/examples.sh — what tools/test.sh and the record scripts share about an example game (sourced, never run): its
# web build as a player gets it, its measurement, and the emcc that built it (the first slice's step 10, KYR-14). An
# example is its own repository, cloned under examples/games/, and its records sit in it: web-size.json, its web code
# held by tools/web-size.mjs, and lines.json, its own lines held by tools/game-lines.mjs. The gate holds an example to
# them; tools/update-web-size.sh and tools/update-lines.sh write them, each with its reason.
#
# Each takes the kama binary as $KAMA and the built kyoten tool as $KYOTEN, as the gate has them.

# The game at `$1` built for the web through the kyoten tool at --release, as a player gets it, into `$2` (its .js; the
# .wasm and .data beside it). The build's log goes to `$3`. It is built from inside its output folder and named there
# by file name alone, so its JS names its data file alone, as `dataNamedAlone` holds (KY-73), and the same build
# measures the same wherever it is made.
buildExampleWeb() {
    local game="$1" js="$2" log="$3" at tool here
    mkdir -p "$(dirname "$js")" "$(dirname "$log")"
    at="$(cd "$(dirname "$js")" && pwd)"
    here="$(pwd)"
    case "$KYOTEN" in /*) tool="$KYOTEN" ;; *) tool="$here/$KYOTEN" ;; esac
    case "$game" in /*) ;; *) game="$here/$game" ;; esac
    case "$log" in /*) ;; *) log="$here/$log" ;; esac
    if ! (cd "$at" && "$tool" build "$game/kama.json" --kama "$KAMA" --release --target WASM -o "$(basename "$js")") \
            > "$log" 2>&1; then
        tail -20 "$log"
        return 1
    fi
}

# Whether the build whose .js is `$1` names its data file alone (`datafile_<name>.data`). emscripten's file packager
# writes the data file's path into the JS as the build was given it (kyoten's KY-73), so a build named by a folder ships
# that folder, the build machine's own when the path is absolute, and measures differently wherever it was built.
dataNamedAlone() {
    local js="$1" name
    name="$(basename "${js%.js}").data"
    grep -q "\"datafile_$name\"" "$js"
}

# "<wasm> <js>", each in bytes after brotli, of the build whose .js is `$1`.
measureExampleWeb() { node tools/web-size.mjs measure "${1%.js}.wasm" "$1"; }

# The emcc a web build is made with: a build's bytes are its toolchain's as much as its source's, so the record keeps an
# entry per emcc.
emccVersion() { emcc -dumpversion 2>/dev/null | tr -d '\r'; }
