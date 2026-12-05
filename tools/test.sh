#!/usr/bin/env bash
# tools/test.sh — kyoten's whole suite, and the gate before every commit (AGENTS.kyoten.md § Rules). CI (KYR-13) runs
# this same script.
#
#   tools/test.sh
#
# It runs:
#   - `kama check` on the engine and on its tests program;
#   - the engine's tests (engine/tests/, one program), built debug and release and run natively, then built for wasm,
#     debug and release, and run under node;
#   - the 32 KiB frame guard: tools/fixtures/frame-guard, a game with a 40 KB frame, refused on every target but
#     Windows (natively off Windows, and on wasm, debug and release), and built natively on Windows, where the guard is
#     off;
#   - the kyoten tool (tools/kyoten/, built as `kyoten`) and its tests, one program that runs it on the fixture games
#     in tools/kyoten/tests/fixtures/, natively, with the spin and schedule fixtures' web builds, debug and release,
#     run under node, and the spin fixture's page drawn in each browser tools/browsers.mjs names, debug and release,
#     its frame held (a run that skipped a browser where there is one fails); then the engine's JS held to the spin
#     fixture's release build by tools/closure-names.mjs;
#   - `kyoten check engine/kama.json`: the engine held to the simulation's fence, its tiers and the platform flags
#     (KYR-53), then `kama check`;
#   - each example game that is cloned under examples/games/: `examples/games/fps` checked, then run natively and on
#     wasm, debug and release, its output held to "fps example, on kyoten"; `examples/games/vr` checked. A game that is
#     not cloned is skipped, and says so.
#
# Every wasm leg runs a debug build and a release build, as every native leg does (rendering.md § Decided,
# 2026-11-17): a wasm release runs Closure over its JS since kama 0.9.966 (KR-289), and a game ships that build. A
# release build's JS that still names emscripten's `UTF8ToString` was not run through Closure, and fails.
#
# Run it from msys2 UCRT64 on Windows (`bash -lic`, so emcc and node are on PATH for the wasm legs), or any shell
# elsewhere. Without emcc or node the wasm legs are skipped, and say so.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) EXE=.exe ;;
    *) EXE= ;;
esac
# The compiler is the pin in .kama-pin/, through tools/kama: $KAMA if set, else the pin, else a released kama. It warns
# when the compiler is not the one .kama-version names.
KAMA="$("$ROOT/tools/kama" --which)"

# The engine draws through @kama/graphics on @kama/gpu (rendering.md § Decided, 2026-12-03), so every program on it
# links wgpu-native natively: $KAMA_WGPU_DIR, else @kama/gpu's third_party/wgpu/<platform> beside kyoten, which
# ../kama/tools/fetch-webgpu.sh fills. kama does not copy its DLL beside a program (its KR-350), so its lib/ goes on
# PATH, and on Windows DXC's dxcompiler.dll beside it ($KAMA_DXC_DIR, else @kama/gpu's third_party/dxc/<platform>,
# which its tools/fetch-dxc.sh fills), as @kama/graphics' tools/legs.sh has them.
case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) PLAT="${MSYSTEM:-$(uname -s)}-$(uname -m)" ;;
    *) PLAT="$(uname -s)-$(uname -m)" ;;
esac
export KAMA_WGPU_DIR="${KAMA_WGPU_DIR:-$ROOT/../kama-gpu/third_party/wgpu/$PLAT}"
[ -d "$KAMA_WGPU_DIR/lib" ] || {
    echo "test: no wgpu-native SDK at $KAMA_WGPU_DIR (set KAMA_WGPU_DIR, or fetch one with ../kama/tools/fetch-webgpu.sh)" >&2
    exit 1
}
export PATH="$KAMA_WGPU_DIR/lib:$PATH"
case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
        export KAMA_DXC_DIR="${KAMA_DXC_DIR:-$ROOT/../kama-gpu/third_party/dxc/$PLAT}"
        [ -f "$KAMA_DXC_DIR/dxcompiler.dll" ] || {
            echo "test: no dxcompiler.dll at $KAMA_DXC_DIR (set KAMA_DXC_DIR, or fetch it with ../kama-gpu/tools/fetch-dxc.sh)" >&2
            exit 1
        }
        export PATH="$KAMA_DXC_DIR:$PATH"
        ;;
esac

failed=0
step() { echo; echo "== $*"; }
wasm=0
if command -v emcc >/dev/null 2>&1 && command -v node >/dev/null 2>&1; then wasm=1; fi

TESTS=engine/tests
GAMES=examples/games
OUT="$TESTS/out"
mkdir -p "$OUT"

echo "test: $("$KAMA" --version)"

step "kama check"
"$KAMA" pkg install kama_workspace.json > /dev/null
"$KAMA" check engine/kama.json || failed=1
"$KAMA" pkg install "$TESTS/kama.json" > /dev/null
"$KAMA" check "$TESTS/kama.json" || failed=1

for mode in debug release; do
    step "engine tests, native, $mode"
    flag=""
    [ "$mode" = release ] && flag="--release"
    exe="$OUT/native-$mode/kyotentests$EXE"
    if "$KAMA" build "$TESTS/kama.json" $flag -o "$exe" > "$OUT/build-$mode.log" 2>&1; then
        "$exe" || failed=1
    else
        tail -n 20 "$OUT/build-$mode.log"
        failed=1
    fi
done

# A release build's JS that still names emscripten's `UTF8ToString` was never run through Closure: a root manifest's
# `"release": { "closure": false }` would do that, and the leg would test nothing of what a game ships.
closured() {
    local js="$1" leg="$2"
    if grep -q 'UTF8ToString' "$js"; then
        echo "FAIL $leg: $js still names UTF8ToString, so Closure never ran over it"
        failed=1
    else
        echo "ok   $leg: Closure ran over $js"
    fi
}

for mode in debug release; do
    step "engine tests, wasm, $mode, under node"
    if [ "$wasm" = 1 ]; then
        flag=""
        [ "$mode" = release ] && flag="--release"
        if "$KAMA" build "$TESTS/kama.json" $flag --target WASM -o "$OUT/wasm-$mode/kyotentests.js" \
                > "$OUT/build-wasm-$mode.log" 2>&1; then
            # Under node, emscripten looks for a program's `.data` (the engine's content, which its manifest's
            # `preloadFiles` packs into every program on it) in the working directory, so node runs from the build's folder.
            (cd "$OUT/wasm-$mode" && node kyotentests.js) || failed=1
            if [ "$mode" = release ]; then closured "$OUT/wasm-$mode/kyotentests.js" "engine tests, wasm, release"; fi
        else
            tail -n 20 "$OUT/build-wasm-$mode.log"
            failed=1
        fi
    else
        echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell, bash -lic)"
    fi
done

# The 32 KiB frame guard (components § Decided, question 6, choice 5). The engine's manifest sets it on every target
# but Windows, and a dependency's cflags reach its consumer's build, so it holds for every game without the game
# saying so. tools/fixtures/frame-guard is a game with a 40 KB frame and no flag of its own: its build must be
# refused by the guard, and on Windows, where the guard is off, it must build. tools/fixtures/frame-guard-release has
# that frame in its release build alone: built for the web at --release it must be refused, so the guard holds at the
# level a game ships, and in debug it must build, so a release leg that lost its `--release` fails.
FIXTURE=tools/fixtures/frame-guard
RELEASE_FIXTURE=tools/fixtures/frame-guard-release
guard_build() {
    local label="$1" want="$2" fixture="$3" why="$4"; shift 4
    local log="$OUT/frame-guard-$label.log"
    if "$KAMA" build "$fixture/kama.json" "$@" > "$log" 2>&1; then
        if [ "$want" = built ]; then echo "ok   frame guard, $label: $why"
        else echo "FAIL frame guard, $label: a 40 KB frame built"; failed=1; fi
    elif [ "$want" = refused ] && grep -q "frame-larger-than" "$log"; then
        echo "ok   frame guard, $label: a 40 KB frame is refused"
    else
        tail -n 20 "$log"
        echo "FAIL frame guard, $label: the build failed, but not by the guard"
        failed=1
    fi
}
step "the frame guard"
"$KAMA" pkg install "$FIXTURE/kama.json" > /dev/null
"$KAMA" pkg install "$RELEASE_FIXTURE/kama.json" > /dev/null
case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) guard_build native built "$FIXTURE" "off on Windows, so a 40 KB frame builds" \
        -o "$OUT/frame-guard/native/frameguard$EXE" ;;
    *) guard_build native refused "$FIXTURE" "" -o "$OUT/frame-guard/native/frameguard$EXE" ;;
esac
if [ "$wasm" = 1 ]; then
    guard_build wasm refused "$FIXTURE" "" --target WASM -o "$OUT/frame-guard/wasm/frameguard.js"
    guard_build wasm-release refused "$RELEASE_FIXTURE" "" --release --target WASM \
        -o "$OUT/frame-guard/wasm-release/frameguard.js"
    guard_build wasm-release-fixture-in-debug built "$RELEASE_FIXTURE" \
        "the release fixture's debug build has no 40 KB frame" --target WASM -o "$OUT/frame-guard/wasm-release-debug/frameguard.js"
else
    echo "skip the frame guard on wasm: no emcc or node on PATH"
fi

# The kyoten tool (components § Decided, step 5.3): built as `kyoten`, then its tests, one program that runs the tool
# on the fixture games in tools/kyoten/tests/fixtures/, with the tool, the compiler and the fixtures handed to it. The
# spin and schedule fixtures' web builds, debug and release, run under node when emcc and node are there, and the spin
# fixture's page in each browser tools/browsers.mjs names, debug and release, drawn on the page's canvas, its frame
# printed and held (rendering.md § Decided, 2026-12-03, the drawing part's web half). The program asks
# tools/browsers.mjs for them itself; where it names one, a run holding fewer frames than two a browser fails, so the
# leg is never skipped by accident.
TOOL=tools/kyoten
step "the kyoten tool"
"$KAMA" pkg install "$TOOL/kama.json" > /dev/null
"$KAMA" check "$TOOL/kama.json" || failed=1
"$KAMA" pkg install "$TOOL/tests/kama.json" > /dev/null
"$KAMA" check "$TOOL/tests/kama.json" || failed=1
tool_exe="$TOOL/out/kyoten$EXE"
tool_tests="$TOOL/tests/out/kyotenclitests$EXE"
if "$KAMA" build "$TOOL/kama.json" -o "$tool_exe" > "$OUT/build-tool.log" 2>&1 &&
        "$KAMA" build "$TOOL/tests/kama.json" -o "$tool_tests" > "$OUT/build-tool-tests.log" 2>&1; then
    web=()
    browsed=0
    if [ "$wasm" = 1 ]; then
        web=(--wasm)
        if node tools/browsers.mjs run > /dev/null 2>&1; then
            web+=(--browsers "$ROOT/tools/browsers.mjs")
            browsed="$(node tools/browsers.mjs run | tr -d '\r' | grep -c .)"
        else
            echo "skip spin in a browser: tools/browsers.mjs finds none (pin one under ~/browsers, or set KAMA_BROWSER)"
        fi
    else
        echo "skip the spin fixture on wasm: no emcc or node on PATH"
    fi
    "$tool_tests" "$tool_exe" "$KAMA" "$TOOL/tests/fixtures" ${web[@]+"${web[@]}"} | tee "$OUT/tool-tests.log" || failed=1
    if [ "$browsed" -gt 0 ]; then
        held="$(grep -c "^ok   spin: in .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
        if [ "$held" = "$((browsed * 2))" ]; then
            echo "ok   spin in a browser: $held frames held, debug and release in each browser named"
        else
            echo "FAIL spin in a browser: $held frames held, where $browsed named, debug and release, want $((browsed * 2))"
            failed=1
        fi
    fi
    if [ "$wasm" = 1 ]; then
        # The engine's JS keeps the names the browser reads through Closure, held to the build a game ships.
        node tools/closure-names.mjs engine/js/frame.js "$TOOL/tests/fixtures/spin/out/web-release/spin.js" || failed=1
    fi
    # The engine held to its own rules (KYR-53): the simulation's fence, the tiers and the platform flags, then kama.
    step "kyoten check engine/kama.json"
    "$tool_exe" check engine/kama.json --kama "$KAMA" || failed=1
else
    tail -n 20 "$OUT/build-tool.log" "$OUT/build-tool-tests.log"
    failed=1
fi

# An example's run: build it with the given flags, run it with the given runner, and hold its output to the line it
# must print.
run_example() {
    local game="$1" label="$2" want="$3" out="$4" runner="$5"; shift 5
    local log="$OUT/games/$game-$label.log"
    mkdir -p "$OUT/games"
    if "$KAMA" build "$GAMES/$game/kama.json" "$@" -o "$out" > "$log" 2>&1; then
        local said
        if said="$($runner "$out" 2>&1)" && printf '%s\n' "$said" | grep -qF "$want"; then
            echo "ok   $GAMES/$game, $label: $want"
        else
            printf '%s\n' "$said"
            echo "FAIL $GAMES/$game, $label: no \"$want\""
            failed=1
        fi
    else
        tail -n 20 "$log"
        failed=1
    fi
}
native() { "$1"; }
under_node() { (cd "$(dirname "$1")" && node "$(basename "$1")"); }   # node finds the `.data` in its working directory

for game in fps vr; do
    step "$GAMES/$game"
    if [ ! -f "$GAMES/$game/kama.json" ]; then
        echo "skip $GAMES/$game is not cloned (it is its own repository, kyoten-example-$game)"
        continue
    fi
    "$KAMA" pkg install "$GAMES/$game/kama.json" > /dev/null
    "$KAMA" check "$GAMES/$game/kama.json" || failed=1
    if [ "$game" = fps ]; then
        want="fps example, on kyoten"
        run_example fps native "$want" "$OUT/games/fps/native/fps$EXE" native
        if [ "$wasm" = 1 ]; then
            run_example fps wasm "$want" "$OUT/games/fps/wasm/fps.js" under_node --target WASM
            run_example fps wasm-release "$want" "$OUT/games/fps/wasm-release/fps.js" under_node --release --target WASM
            closured "$OUT/games/fps/wasm-release/fps.js" "examples/games/fps, wasm, release"
        else
            echo "skip $GAMES/fps on wasm: no emcc or node on PATH"
        fi
    fi
done

echo
if [ "$failed" = 0 ]; then echo "test: all passed"; else echo "test: FAILED" >&2; fi
exit "$failed"
