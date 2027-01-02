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
#   - the 64 KiB frame guard: tools/fixtures/frame-guard, a game with a 68 KB frame, refused on every target but
#     Windows (natively off Windows, and on wasm, debug and release), and built natively on Windows, where the guard is
#     off; with --define WITHIN a 60 KB frame, built on every target; the web's stack pinned at 256 KiB, read from its
#     debug build; and tools/fixtures/frame-guard-cxx, a 40 KB frame in a C++ source, built on every target, since
#     vendored C++ is held by its own suites, and with --define KAMA_FRAME a 68 KB kama frame beside it, refused off
#     Windows;
#   - the kyoten tool (tools/kyoten/, built as `kyoten`) and its tests, one program that runs it on the fixture games
#     in tools/kyoten/tests/fixtures/, a group at a time, each its own process and step (toolGroups), natively, with the spin and schedule fixtures' web builds, debug and release,
#     run under node, and the spin fixture's page drawn in each browser tools/browsers.mjs names, debug and release,
#     its frame held, and the bare fixture's, a world with nothing placed, beside it, and the meshed fixture's, a .glb's
#     barrel and a .gltf's crate, the .gltf's buffer and image each fetched on its own, and the sounding fixture's,
#     heard as the browser hears it and silent on the machine (a run that skipped a browser where there is one fails);
#     then the engine's JS held to a fixture's release build that links it by tools/closure-names.mjs. The same program builds templates/hello-cube through the
#     tool and holds the hello cube's frame (template_tests.kama): natively with no window, debug and release,
#     turned 15 steps later, and on the page in each browser named, debug and release, never skipped.
#     Its `fence:engine` holds the engine to the simulation's fence, its tiers and the platform flags (KYR-53), then
#     runs `kama check` on it, the one place a leg does;
#   - tools/web-size.mjs and tools/game-lines.mjs, a game's ratchets, held to crafted records;
#   - `templates/hello-cube`, the hello cube (the first slice's step 10, KYR-14; examples.md § Decided, 2026-12-07),
#     a test project in this repository: its own lines held to its lines.json (tools/game-lines.mjs) and its web
#     code, built through the kyoten tool at --release as a player gets it, to its web-size.json
#     (tools/web-size.mjs), Closure held to have run over it and its JS to name its data file alone;
#   - each example game that is cloned under examples/games/: `examples/games/fps`, the FPS demo (KYR-11), built
#     and played by script by the tool's tests above (example_tests.kama), natively after a check through the tool,
#     and in each browser named, the page's cases a unit of their own on a copy of the game (`example:fps-page`),
#     debug and release, then held to its own two records the same way;
#     `examples/games/vr` checked. A game that is not cloned is skipped, and says so.
#
# The browser legs run in each browser tools/browsers.mjs names; KAMA_BROWSER_LEGS=0 leaves every one out, each skip
# printed, and =1 fails a run that would skip one, as CI's Linux and Windows runners and its macOS runner set them
# (web-and-native.md § Decided, 2026-12-08, question 14).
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
. tools/examples.sh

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
# A step says when it started, in the gate's seconds (bash's SECONDS), so CI can say where a leg's time goes.
step() { echo; echo "== $* (at $SECONDS s)"; }
# Every failure the gate meets is a FAIL line, which CI annotates as it is printed: kama's own errors, a build's log
# and a program's crash print none. `must` runs a command the gate holds to pass and names it when it does not;
# `logged` does that for a program whose output the gate reads after, printing it as it comes and keeping it in a log;
# `buildFailed` names a failed build, then shows its last lines, which CI's annotation of the FAIL line carries.
must() {
    local what="$1"; shift
    "$@" && return 0
    echo "FAIL $what: exit $?"
    failed=1
}
logged() {
    local what="$1" log="$2" status=0; shift 2
    "$@" 2>&1 | tee "$log" || status="${PIPESTATUS[0]}"
    if [ "$status" != 0 ]; then echo "FAIL $what: exit $status"; failed=1; fi
}
# `quiet` runs a command with its output dropped, so a FAIL line `must` prints for it is not.
quiet() { "$@" > /dev/null; }
buildFailed() {
    local what="$1" log="$2"
    echo "FAIL $what did not build: its log is $log"
    tail -n 20 "$log"
    failed=1
}
# `inDir` runs a program in its own folder, the gate staying where it was.
inDir() { local dir="$1"; shift; (cd "$dir" && "$@"); }
wasm=0
if command -v emcc >/dev/null 2>&1 && command -v node >/dev/null 2>&1; then wasm=1; fi

TESTS=engine/tests
GAMES=examples/games
TEMPLATES=templates
OUT="$TESTS/out"
mkdir -p "$OUT"

# The gate dealt to CI's jobs (web-and-native.md § Decided, 2026-12-13): tools/gate-parts.txt names, a line a job, the
# tool's tests' groups each runs, and `engine`, the engine's half and the steps after the tool's tests, in one job a
# leg. KYOTEN_GATE_PART=<leg>/<n>, which CI sets, runs that line alone; unset, a machine runs the whole gate. `runs`
# says whether this run holds a group, or `engine`.
. tools/parts.sh
PARTS=tools/gate-parts.txt
gatePart="${KYOTEN_GATE_PART:-}"
gateRuns=""
if [ -n "$gatePart" ]; then
    gateRuns="$(partList "$PARTS" "$gatePart")" || { echo "FAIL $gateRuns"; echo "test: FAILED" >&2; exit 1; }
    echo "test: part $gatePart of $PARTS: $gateRuns"
fi
runs() { partHas "$gateRuns" "$1"; }
# The spans `engine` runs, counted as each ends: the gate's end holds a part that runs it to both, and any other to none.
engineSpans=0

echo "test: $("$KAMA" --version)"

# The gate's own failure lines: a failure that prints no FAIL line goes unannotated in CI, as a failed build of the
# kyoten tool did on CI's macOS leg (2026-12-08), where a log that was not there then stopped the gate under `set -e`.
step "the gate's failure lines (must, logged, quiet, buildFailed, inDir), crafted"
gateCase() {
    local name="$1" want="$2" got="$3"
    if [ "$got" = "$want" ]; then echo "ok   gate: $name"
    else echo "FAIL gate: $name: said '$got', where '$want'"; failed=1; fi
}
gateCase "a command that passes says nothing" "failed=0" "$(failed=0; must "a pass" true; echo "failed=$failed")"
gateCase "a command that fails is named with its exit status, and the gate goes on" \
    "FAIL a refusal: exit 3"$'\n'"failed=1" "$(failed=0; must "a refusal" sh -c 'exit 3'; echo "failed=$failed")"
gateCase "a quiet command's output is dropped, and its failure still named" \
    "FAIL a quiet refusal: exit 4"$'\n'"failed=1" \
    "$(failed=0; must "a quiet refusal" quiet sh -c 'echo said; exit 4'; echo "failed=$failed")"
gateCase "a logged program is printed as it runs and kept in its log" "said"$'\n'"said"$'\n'"failed=0" \
    "$(failed=0; logged "a pass" "$OUT/crafted-run.log" echo said; cat "$OUT/crafted-run.log"; echo "failed=$failed")"
gateCase "a logged program that fails is named with its own exit status, after its output" \
    "said"$'\n'"FAIL a crash: exit 134"$'\n'"said"$'\n'"failed=1" \
    "$(failed=0; logged "a crash" "$OUT/crafted-run.log" sh -c 'echo said; exit 134'
       cat "$OUT/crafted-run.log"; echo "failed=$failed")"
printf 'line %s\n' 1 2 3 > "$OUT/crafted-build.log"
gateCase "a failed build is named, then shows its log's end, which CI's annotation carries, and the gate goes on" \
    "FAIL the crafted program did not build: its log is $OUT/crafted-build.log"$'\nline 1\nline 2\nline 3\n'"failed=1" \
    "$(failed=0; buildFailed "the crafted program" "$OUT/crafted-build.log"; echo "failed=$failed")"
# CI's annotations (.github/annotate.awk): each FAIL line carries the lines after it, a failed run's own output.
annotated() { awk -v title=t -f .github/annotate.awk; }
gateCase "CI annotates a FAIL line with the lines after it, up to the next verdict, and passes every line through" \
    "ok   a"$'\n'"FAIL b: exit 1"$'\n'"said 50%"$'\n'"::error title=t::FAIL b: exit 1%0Asaid 50%25"$'\n'"== next" \
    "$(printf 'ok   a\nFAIL b: exit 1\nsaid 50%%\n== next\n' | annotated)"
gateCase "CI annotates the last FAIL line at the output's end, each line's carriage return dropped" \
    "::error title=t::FAIL c%0Ax%0Ay" "$(printf 'FAIL c\nx\r\ny\n' | annotated | grep '^::error')"
gateCase "CI annotates a FAIL line that nothing follows with the lines before it, back to the last verdict: a failed command's own errors" \
    "::error title=t::FAIL b: exit 1%0Aprinted before it:%0Aa.c:1: error%0Acc: exit 1" \
    "$(printf 'said\nok   a\na.c:1: error\ncc: exit 1\nFAIL b: exit 1\n\n== next\nsaid\n' | annotated | grep '^::error')"
gateCase "CI's annotation of a second FAIL line carries none of the first one's lines" \
    $'::error title=t::FAIL b%0Aprinted before it:%0Ax\n::error title=t::FAIL c' "$(printf 'x\nFAIL b\nFAIL c\n' | annotated | grep '^::error')"
gateCase "CI's annotation keeps a FAIL line's last 24 lines, each cut to 150 characters" \
    "::error title=t::FAIL d$(for i in $(seq 8 30); do printf '%%0Al%s' "$i"; done)%0A$(printf '%150s' '' | tr ' ' y)" \
    "$({ echo "FAIL d"; seq 1 30 | sed 's/^/l/'; printf '%200s\n' '' | tr ' ' y; } | annotated | grep '^::error')"
gateCase "a program runs in its own folder, and the gate stays where it was" "$ROOT/$OUT"$'\n'"$ROOT" \
    "$(inDir "$OUT" pwd; pwd)"
# Each step says when it started, in the gate's seconds, and CI's summary lists each step's time from them
# (.github/step-times.awk), a notice anyone can read without signing in: where a leg's time goes, even when CI's time
# limit stops it.
stepTimes() { awk -f .github/step-times.awk; }
gateCase "a step says when it started, in the gate's seconds" "a step, timed" \
    "$(step "a step" | grep -Eqx '== a step \(at [0-9]+ s\)' && echo "a step, timed")"
gateCase "each step's time is from its start to the next's, the last's to the gate's end, then the whole run's" \
    $'100 s  one\n250 s  two\n50 s  three\n400 s  in all' \
    "$(printf '== one (at 0 s)\nok   x\n== two (at 100 s)\n== three (at 350 s)\nFAIL y\n== the gate'"'"'s end (at 400 s)\ntest: FAILED\n' | stepTimes)"
gateCase "a step the output ends in is still going, as when CI's time limit stops the gate" \
    $'100 s  one\ntwo: started at 100 s, still going when the output ended' \
    "$(printf '== one (at 0 s)\n== two (at 100 s)\nok   y\n' | stepTimes)"
gateCase "a unit run beside others is listed with the time it says, and the step it is part of goes on" \
    $'70 s  one:a\n100 s  units\n10 s  after\n110 s  in all' \
    "$(printf '== units (at 0 s)\n== one:a, ran 70 s beside others (at 80 s)\nok   x\n== after (at 100 s)\n== the gate'"'"'s end (at 110 s)\n' | stepTimes)"
gateCase "a unit still running when the output ends is named with when it started, and one that ended is not named so" \
    $'70 s  one:a\nunits: started at 0 s, still going when the output ended\none:b: started at 1 s, still going when the output ended\ntwo:c: started at 80 s, still going when the output ended' \
    "$(printf '== units (at 0 s)\n== one:a, started beside others (at 0 s)\n== one:b, started beside others (at 1 s)\r\n== one:a, ran 70 s beside others (at 80 s)\nok   x\n== two:c, started beside others (at 80 s)\n' | stepTimes)"
gateCase "a line like a step's with no time is not one, and a carriage return is dropped" \
    $'9 s  one\n1 s  two\n10 s  in all' \
    "$(printf '== one (at 0 s)\r\n== no time\n== two (at 9 s)\r\n== the gate'"'"'s end (at 10 s)\r\n' | stepTimes)"

# The pool the tool's tests run in (tools/pool.sh), crafted: what runs at once, what never does, and how each unit's end
# is told. A crafted unit notes when it starts and ends in `order`.
. tools/pool.sh
poolUnit() {
    echo "starts $1" >> "$OUT/crafted-pool/order"
    echo "$1 says one"
    case "$1" in
        *:exits) exit 3 ;;
        *:killed) sh -c 'kill -9 $PPID' ;;
        # The shell that would leave its status, one above, killed instead: msys2's ps has no -o, and its /proc has ppid.
        *:lost) sh -c 'if [ -r "/proc/$PPID/ppid" ]; then kill -9 "$(cat "/proc/$PPID/ppid")"; else kill -9 $(ps -o ppid= -p "$PPID"); fi' ;;
        *:long) sleep 1 ;;
    esac
    echo "$1 says two"
    echo "ends $1" >> "$OUT/crafted-pool/order"
}
poolSaid() { echo "$1 ended with $3: $(tr '\n' ',' < "$2")"; }
poolBegun() { echo "$1 is started" >> "$OUT/crafted-pool/begun"; }
# `poolCase <width> <list>`: the crafted units run, then the order they started and ended in.
poolCase() {
    rm -rf "$OUT/crafted-pool"; mkdir -p "$OUT/crafted-pool"
    printf '%b' "$2" > "$OUT/crafted-pool/list"
    POOL_TICK=0.1 poolRun "$1" "$OUT/crafted-pool" "$OUT/crafted-pool/list" poolUnit poolSaid poolBegun
    tr '\n' ',' < "$OUT/crafted-pool/order"
}
gateCase "one unit at a time runs them in the list's order, each printed whole as it ends" \
    $'g:long ended with 0: g:long says one,g:long says two,\ng:b ended with 0: g:b says one,g:b says two,\nstarts g:long,ends g:long,starts g:b,ends g:b,' \
    "$(poolCase 1 'g:long x\ng:b y\n')"
gateCase "two units that share a folder never run at once, and one that shares none runs beside the first" \
    "starts g:long,starts g:c,ends g:c,ends g:long,starts g:b,ends g:b," \
    "$(poolCase 3 'g:long x\ng:b y x\ng:c z\n' | tail -n 1)"
gateCase "each unit's start is told as it starts, not one waiting on a folder another holds" \
    "g:long is started,g:c is started,g:b is started," \
    "$(poolCase 3 'g:long x\ng:b y x\ng:c z\n' > /dev/null; tr '\n' ',' < "$OUT/crafted-pool/begun")"
gateCase "a unit's own exit status is told, and the rest run on" \
    $'g:exits ended with 3: g:exits says one,\ng:b ended with 0: g:b says one,g:b says two,' \
    "$(poolCase 1 'g:exits x\ng:b y\n' | head -n 2)"
gateCase "a unit killed ends with 137, and the rest run on" \
    $'g:killed ended with 137: g:killed says one,\ng:b ended with 0: g:b says one,g:b says two,' \
    "$(poolCase 1 'g:killed x\ng:b y\n' 2>/dev/null | head -n 2)"
gateCase "a unit that is gone and left no status ends with 137, and the rest run on" \
    $'g:lost ended with 137\ng:b ended with 0' \
    "$(poolCase 1 'g:lost x\ng:b y\n' 2>/dev/null | sed -n 's/^\(g:[a-z]* ended with [0-9]*\):.*/\1/p')"
gateCase "as many units run at once as there are cores, and no more than the free memory holds, never none" \
    "4 3 1 1" "$(poolWidth 4 15000) $(poolWidth 3 7168) $(poolWidth 20 3000) $(poolWidth 4 900)"
rm -rf "$OUT/crafted-pool"; mkdir -p "$OUT/crafted-pool/one" "$OUT/crafted-pool/two" "$OUT/crafted-pool/three"
printf '{ "dependencies": { "kyoten": { "path": "../../../../../engine" }, "two": { "path": "../two" } } }\r\n' > "$OUT/crafted-pool/one/kama.json"
printf '{ "dependencies": {\n "three": { "path": "../three" },\n "one": { "path": "../one" } } }\n' > "$OUT/crafted-pool/two/kama.json"
printf '{ }\n' > "$OUT/crafted-pool/three/kama.json"
gateCase "a unit's folders are its fixture's own and each fixture it depends on by path, and theirs, once each" \
    "one two three|three|nowhere" \
    "$(poolFolders "$OUT/crafted-pool" one)|$(poolFolders "$OUT/crafted-pool" three)|$(poolFolders "$OUT/crafted-pool" nowhere)"

# `toolUnits <log folder> <fixtures> <tests program> <its arguments…>` runs the kyoten tool's tests, each fixture's cases
# (`--fixtures`, whose list the gate also holds, below, so one the program drops fails) its own process, several at once:
# KYOTEN_GATE_JOBS of them, else as many as this machine has room for (poolWidth). As each ends its output is printed
# whole, kept in its own log and appended to `tool-tests.log`, which the gate's counts read, under a line saying how long
# it ran, which CI's step times list, and a line as it starts, so they name one still running when CI's time limit stops
# the gate; one whose run does not reach its tally line fails, as does a program that names
# none. A part of the gate (KYOTEN_GATE_PART, above) runs the groups it holds alone.
#
# The longest first, so none is left running alone at the end; any other follows in the program's order.
LONGEST="browser:filed browser:sounding example:fps-page example:fps browser:meshed browser:spin browser:bare template:hello-cube content:filed content:modeled staged:staged worlds:worlds spin:spin physical:physical content:meshed content:sounding schedule:schedule bare:bare fence:engine"
toolUnit() { "$toolProg" "${toolArgs[@]}" --only "$1"; }
toolUnitStarted() { step "the kyoten tool's tests: $1, started beside others"; }
toolUnitEnded() {
    local unit="$1" log="$2" status="$3" took="$4"
    step "the kyoten tool's tests: $unit, ran $took s beside others"
    cat "$log"
    cat "$log" >> "$toolLogs/tool-tests.log"
    if [ "$status" != 0 ]; then echo "FAIL the tool's tests, $unit: exit $status"; failed=1; fi
    if ! grep -Eq "^kyoten tool tests, only $unit: [0-9]+ cases, [0-9]+ failed" "$log"; then
        echo "FAIL the tool's tests, $unit: the run never reached its tally, \`kyoten tool tests, only $unit: <n> cases\`"
        failed=1
    fi
    # The engine's answer is lent to every fixture (tests/src/setup.kama), and spin's cases alone erase it to have kama
    # asked: one asked again anywhere else is minutes lost in each fixture, and no case of theirs would notice.
    if [ "$unit" != spin:spin ] && grep -q "^asked: kyoten, by " "$log"; then
        echo "FAIL the tool's tests, $unit: kama was asked about the engine again, its lent answer not taken"
        failed=1
    fi
}
toolUnits() {
    local fixtures="$2" units u width cores n=0 total=0
    toolLogs="$1"; toolProg="$3"
    shift 3
    toolArgs=("$@")
    : > "$toolLogs/tool-tests.log"
    : > "$toolLogs/tool-units.txt"
    units="$("$toolProg" --fixtures | tr -d '\r')" || units=""
    for u in $LONGEST; do grep -qxF "$u" <<< "$units" && echo "$u"; done > "$toolLogs/tool-order.txt" || true
    for u in $units; do
        total=$((total + 1))
        grep -qxF "$u" "$toolLogs/tool-order.txt" || echo "$u" >> "$toolLogs/tool-order.txt"
    done
    while read -r u; do
        runs "${u%%:*}" || continue
        n=$((n + 1))
        echo "$u $(poolFolders "$fixtures" "${u#*:}")" >> "$toolLogs/tool-units.txt"
    done < "$toolLogs/tool-order.txt"
    cores="$(poolCores)"
    width="${KYOTEN_GATE_JOBS:-$(poolWidth "$cores" "$(poolFreeMB)")}"
    if [ "$n" -gt 0 ]; then
        step "the kyoten tool's tests, $width at a time"
        # Each build's own C compilers: the cores shared out, and never one, at which kama keeps no object for the next.
        (
            failed=0
            export KAMA_BUILD_JOBS="${KAMA_BUILD_JOBS:-$(((cores + width - 1) / width > 2 ? (cores + width - 1) / width : 2))}"
            poolRun "$width" "$toolLogs" "$toolLogs/tool-units.txt" toolUnit toolUnitEnded toolUnitStarted
            exit "$failed"
        ) || failed=1
    fi
    if [ "$total" = 0 ]; then
        echo "FAIL the tool's tests named no fixture: \`--fixtures\` failed or printed none"
        failed=1
    elif [ -z "$gatePart" ]; then
        echo "ok   the tool's tests ran each of their $n fixtures"
    else
        echo "ok   the tool's tests ran the $n of their $total fixtures part $gatePart holds"
    fi
}
# A tests program for the cases below: `--fixtures` names `one:a`, `one:b` and `two:c`, and a fixture's run prints a case
# and its tally. FAKE_FIXTURES replaces the list and FAKE_LIST_EXIT the listing's status, and FAKE_QUIET, FAKE_EXIT and
# FAKE_OTHER name one that prints nothing, exits 3, or tallies as another.
fakeTests() {
    if [ "$1" = --fixtures ]; then printf '%s' "${FAKE_FIXTURES-$'one:a\none:b\ntwo:c\n'}"; return "${FAKE_LIST_EXIT:-0}"; fi
    local u="" tallied
    while [ $# -gt 0 ]; do [ "$1" = --only ] && u="$2"; shift; done
    [ "$u" = "${FAKE_QUIET:-}" ] && return 0
    tallied="$u"
    [ "$u" = "${FAKE_OTHER:-}" ] && tallied=another
    echo "ok   $u: a case"
    [ "$u" = "${FAKE_ASKED:-}" ] && echo "asked: kyoten, by fixtures/${u#*:}/kama.json"
    echo "kyoten tool tests, only $tallied: 1 cases, 0 failed"
    [ "$u" = "${FAKE_EXIT:-}" ] && return 3
    return 0
}
# `unitsRun [<part> <its list>]` runs them one at a time, as the whole gate or as that part, whatever part this run is.
unitsRun() {
    local part="${1:-}" list="${2:-}"
    mkdir -p "$OUT/crafted-units"
    (failed=0; gatePart="$part"; gateRuns="$list"; LONGEST="${FAKE_LONGEST:-}"; POOL_TICK=0.1; KYOTEN_GATE_JOBS=1
     toolUnits "$OUT/crafted-units" "$OUT/crafted-pool" fakeTests a b; echo "failed=$failed") \
        | sed -E 's/ \(at [0-9]+ s\)$//; s/, ran [0-9]+ s beside others$/, ran/; s/, started beside others$/, started/'
}
gateCase "the tool's tests run each fixture's cases, its own process, in the order the program names them" \
    $'\n== the kyoten tool\'s tests, 1 at a time\n\n== the kyoten tool\'s tests: one:a, started\n\n== the kyoten tool\'s tests: one:a, ran\nok   one:a: a case\nkyoten tool tests, only one:a: 1 cases, 0 failed\n\n== the kyoten tool\'s tests: one:b, started\n\n== the kyoten tool\'s tests: one:b, ran\nok   one:b: a case\nkyoten tool tests, only one:b: 1 cases, 0 failed\n\n== the kyoten tool\'s tests: two:c, started\n\n== the kyoten tool\'s tests: two:c, ran\nok   two:c: a case\nkyoten tool tests, only two:c: 1 cases, 0 failed\nok   the tool\'s tests ran each of their 3 fixtures\nfailed=0' \
    "$(unitsRun)"
gateCase "the longest run first, a name the program does not have left out, and the rest in its order" \
    $'== the kyoten tool\'s tests: two:c, ran\n== the kyoten tool\'s tests: one:a, ran\n== the kyoten tool\'s tests: one:b, ran' \
    "$(FAKE_LONGEST="two:gone two:c" unitsRun | grep ', ran$')"
gateCase "each run's output is kept in one log, for the gate's counts" \
    "ok   one:a: a case|ok   one:b: a case|ok   two:c: a case|" \
    "$(unitsRun > /dev/null; grep '^ok' "$OUT/crafted-units/tool-tests.log" | tr '\n' '|')"
gateCase "a run that never reaches its tally fails, naming it" \
    "FAIL the tool's tests, two:c: the run never reached its tally, \`kyoten tool tests, only two:c: <n> cases\`"$'\n'"failed=1" \
    "$(FAKE_QUIET=two:c unitsRun | grep -E '^FAIL|^failed=')"
gateCase "a run that tallies another fixture fails, naming it" \
    "FAIL the tool's tests, two:c: the run never reached its tally, \`kyoten tool tests, only two:c: <n> cases\`"$'\n'"failed=1" \
    "$(FAKE_OTHER=two:c unitsRun | grep -E '^FAIL|^failed=')"
gateCase "a run that fails is named with its exit status" \
    "FAIL the tool's tests, one:a: exit 3"$'\n'"failed=1" \
    "$(FAKE_EXIT=one:a unitsRun | grep -E '^FAIL|^failed=')"
gateCase "a run that has kama asked about the engine again fails, naming it, and spin's own does not" \
    "FAIL the tool's tests, two:c: kama was asked about the engine again, its lent answer not taken"$'\n'"failed=1"$'\n'"failed=0" \
    "$(FAKE_ASKED=two:c unitsRun | grep -E '^FAIL|^failed='
       FAKE_FIXTURES=$'spin:spin\n' FAKE_ASKED=spin:spin unitsRun | grep -E '^FAIL|^failed=')"
gateCase "a tests program that names no fixture fails the run" \
    "FAIL the tool's tests named no fixture: \`--fixtures\` failed or printed none"$'\n'"failed=1" \
    "$(FAKE_FIXTURES="" unitsRun)"
gateCase "a tests program whose listing fails names no fixture, whatever it printed" \
    "FAIL the tool's tests named no fixture: \`--fixtures\` failed or printed none"$'\n'"failed=1" \
    "$(FAKE_LIST_EXIT=2 unitsRun)"
gateCase "a part runs the groups it holds alone" \
    $'== the kyoten tool\'s tests: two:c, ran\nok   the tool\'s tests ran the 1 of their 3 fixtures part leg/1 holds\nfailed=0' \
    "$(unitsRun leg/1 "engine two" | grep -E ', ran$|^ok   the tool|^failed=')"
gateCase "a part holding none of the program's groups runs none, and says so" \
    "ok   the tool's tests ran the 0 of their 3 fixtures part leg/2 holds"$'\n'"failed=0" "$(unitsRun leg/2 engine)"
gateCase "a part's tests program that names no fixture still fails" \
    "FAIL the tool's tests named no fixture: \`--fixtures\` failed or printed none"$'\n'"failed=1" \
    "$(FAKE_FIXTURES="" unitsRun leg/1 "engine one")"

# The packages' C objects CI keeps from run to run (tools/objects.sh), crafted: each comes back as it was, with what kama
# judges it by, and a game's own never does.
crafted="$OUT/crafted-objects"
rm -rf "$crafted"; mkdir -p "$crafted/game/out/.kama-cache/app"
for f in csrc__sdl.c.o csrc__sdl.c.o.stamp csrc__sdl.c.o.d main.o; do echo "$f" > "$crafted/game/out/.kama-cache/app/$f"; done
gateCase "the packages' C objects kept are put back with their stamps, and a game's own are not" \
    $'objects: kept 1\nobjects: restored 1\ncsrc__sdl.c.o csrc__sdl.c.o.d csrc__sdl.c.o.stamp csrc__sdl.c.o.stamp' \
    "$(cd "$crafted" && "$ROOT/tools/objects.sh" keep ../crafted-objects.tar && rm -rf game \
       && "$ROOT/tools/objects.sh" restore ../crafted-objects.tar \
       && echo "$(cd game/out/.kama-cache/app && LC_ALL=C ls | tr '\n' ' ')$(cat game/out/.kama-cache/app/csrc__sdl.c.o.stamp)")"
gateCase "a run with no archive kept restores none, and goes on" "objects: none kept"$'\n'"exit 0" \
    "$(cd "$crafted" && "$ROOT/tools/objects.sh" restore no-such.tar; echo "exit $?")"
gateCase "a folder with no object keeps an archive of none" "objects: kept 0"$'\n'"objects: restored 0" \
    "$(rm -rf "$crafted/none"; mkdir -p "$crafted/none"; cd "$crafted/none" && "$ROOT/tools/objects.sh" keep ../none.tar && "$ROOT/tools/objects.sh" restore ../none.tar)"

# The gate dealt to CI's jobs (tools/parts.sh, tools/gate-parts.txt): a part's line says what it runs, and each leg's
# parts run each of the tool's tests' groups once and `engine` once, and name nothing else; CI's matrix runs each part
# the list names, and none other, so a group never goes unrun however the jobs are shaped again. Held on crafted lists,
# then the list against ci.yml here, and against the tests program's groups once it is built (below).
partsCases() {
    local d="$OUT/crafted-parts"
    rm -rf "$d"; mkdir -p "$d"
    printf '# a crafted list\n\nwin 1 example spin\nwin 2 engine bare\r\nmac 1 engine example\nmac 2 spin bare\n' > "$d/good.txt"
    gateCase "a part's line names what it runs, in order, past comments, blank lines and a carriage return" \
        "engine bare"$'\n'"exit 0" "$(partList "$d/good.txt" win/2; echo "exit $?")"
    gateCase "a part the list does not have is refused, naming it and the list" \
        "parts: $d/good.txt has no part win/3"$'\n'"exit 1" "$(partList "$d/good.txt" win/3; echo "exit $?")"
    gateCase "a part not written <leg>/<n> is refused, saying how to write it" \
        "parts: KYOTEN_GATE_PART is 'win', where <leg>/<n>, as $d/good.txt names them"$'\n'"exit 1" \
        "$(partList "$d/good.txt" win; echo "exit $?")"
    printf 'win 1\nwin 2 engine\n' > "$d/empty.txt"
    gateCase "a part that runs nothing is refused" "parts: $d/empty.txt's part win/1 runs nothing"$'\n'"exit 1" \
        "$(partList "$d/empty.txt" win/1; echo "exit $?")"
    printf 'win 1 engine example\nwin 1 spin bare\n' > "$d/twice.txt"
    gateCase "a part written twice is refused" "parts: $d/twice.txt names part win/1 2 times"$'\n'"exit 1" \
        "$(partList "$d/twice.txt" win/1; echo "exit $?")"
    gateCase "a part's list holds its own names alone, not one a longer name holds or a part of one" "yes no no" \
        "$(partHas "spin bare" bare && echo yes || echo no) $(partHas "spin barest" bare && echo yes || echo no) $(partHas spin sp && echo yes || echo no)"
    gateCase "no part, the whole gate, holds everything" "yes" "$(partHas "" anything && echo yes || echo no)"
    gateCase "each leg's parts running each group once and engine once say nothing" "exit 0" \
        "$(partsCover "$d/good.txt" example spin bare; echo "exit $?")"
    printf 'win 1 example\nwin 2 engine\nmac 1 engine example spin bare\n' > "$d/missing.txt"
    gateCase "a group no part of a leg runs fails, naming the leg and the group" \
        "FAIL parts: on win, no part runs spin"$'\n'"FAIL parts: on win, no part runs bare"$'\n'"exit 1" \
        "$(partsCover "$d/missing.txt" example spin bare; echo "exit $?")"
    printf 'win 1 engine example spin\nwin 2 spin bare\n' > "$d/both.txt"
    gateCase "a group two parts of a leg run fails, naming both" \
        "FAIL parts: on win, spin runs in win/1 and win/2"$'\n'"exit 1" \
        "$(partsCover "$d/both.txt" example spin bare; echo "exit $?")"
    printf 'win 1 example spin\nwin 2 bare\n' > "$d/noengine.txt"
    gateCase "a leg whose parts never run engine fails" "FAIL parts: on win, no part runs engine"$'\n'"exit 1" \
        "$(partsCover "$d/noengine.txt" example spin bare; echo "exit $?")"
    printf 'win 1 engine example spin\nwin 2 engine bare\n' > "$d/twoengines.txt"
    gateCase "a leg whose parts run engine twice fails" "FAIL parts: on win, engine runs in win/1 and win/2"$'\n'"exit 1" \
        "$(partsCover "$d/twoengines.txt" example spin bare; echo "exit $?")"
    printf 'win 1 engine example spin bare drawn\n' > "$d/unknown.txt"
    gateCase "a name that is neither a group nor engine fails, naming it" \
        "FAIL parts: $d/unknown.txt's part win/1 names drawn, which is neither a group of the tool's tests nor engine"$'\n'"exit 1" \
        "$(partsCover "$d/unknown.txt" example spin bare; echo "exit $?")"
    gateCase "a part written twice fails the list" "FAIL parts: $d/twice.txt names part win/1 twice"$'\n'"exit 1" \
        "$(partsCover "$d/twice.txt" example spin bare; echo "exit $?")"
    : > "$d/none.txt"
    gateCase "a list naming no part fails" "FAIL parts: $d/none.txt names no part"$'\n'"exit 1" \
        "$(partsCover "$d/none.txt" example spin bare; echo "exit $?")"
    # A workflow's matrix, each entry written `name: <leg>, part: <n>`, as ci.yml's are.
    matrix() { printf 'jobs:\n  gate:\n    strategy:\n      matrix:\n        include:\n'; local e; for e in "$@"; do printf '          - { os: x, name: %s, part: %s, legs: 0 }\n' "${e%/*}" "${e#*/}"; done; }
    matrix win/1 win/2 mac/1 mac/2 > "$d/ci-good.yml"
    gateCase "a matrix running each part the list names, and none other, says nothing" "exit 0" \
        "$(partsMatrix "$d/good.txt" "$d/ci-good.yml"; echo "exit $?")"
    matrix win/1 win/2 mac/1 > "$d/ci-missing.yml"
    gateCase "a part the matrix runs no job for fails, since its groups would never run on CI" \
        "FAIL parts: $d/ci-missing.yml runs no job for part mac/2, which $d/good.txt names, so its groups never run on CI"$'\n'"exit 1" \
        "$(partsMatrix "$d/good.txt" "$d/ci-missing.yml"; echo "exit $?")"
    matrix win/1 win/2 win/3 mac/1 mac/2 > "$d/ci-extra.yml"
    gateCase "a job for a part the list does not name fails" \
        "FAIL parts: $d/ci-extra.yml runs a job for part win/3, which $d/good.txt does not name"$'\n'"exit 1" \
        "$(partsMatrix "$d/good.txt" "$d/ci-extra.yml"; echo "exit $?")"
    matrix win/1 win/1 win/2 mac/1 mac/2 > "$d/ci-twice.yml"
    gateCase "two jobs for one part fail" "FAIL parts: $d/ci-twice.yml runs 2 jobs for part win/1"$'\n'"exit 1" \
        "$(partsMatrix "$d/good.txt" "$d/ci-twice.yml"; echo "exit $?")"
    printf 'win 12 engine example spin bare\n' > "$d/twelve.txt"
    matrix win/12 > "$d/ci-twelve.yml"
    gateCase "a part numbered past 9 is read whole from the matrix" "exit 0" \
        "$(partsMatrix "$d/twelve.txt" "$d/ci-twelve.yml"; echo "exit $?")"
}
step "the gate's parts (tools/parts.sh, crafted, then $PARTS against ci.yml's matrix)"
partsCases
if partsMatrix "$PARTS" .github/workflows/ci.yml; then
    echo "ok   parts: ci.yml's matrix runs a job for each part $PARTS names, and none other"
else
    failed=1
fi
# `toolProgramCases <tests program> <tool> <kama> <fixtures>`, run once the tool and its tests are built (below): the
# program names its groups, and each group's fixtures as `group:fixture`, in the order they run, from the same lines
# that run them, and refuses a name none has before it runs anything. Both lists are held here, so a group or a fixture
# dropped from the program fails rather than leaving the gate unseen. `--only <group>:<fixture>` runs that fixture's
# cases alone, after its group's own setup, so a mutation runs on the fixture of the case it proves (web-and-native.md
# § Decided, 2026-12-09, question 7): `refusal:nogen` and `fence:jolted` have no setup, and `staged:wrongstage`'s group
# installs `solver`. Each tally below counts that fixture's own cases, so a case added to one of the three raises its
# count here, as `d210549`'s answer cached for `solver` raised wrongstage's to 5: run these cases with it.
toolProgramCases() {
    local prog="$1" tool="$2" kama="$3" fixtures="$4"
    gateCase "the tool's tests name their 13 groups, one a line, in the order they run" \
        "spin bare browser schedule worlds content refusal staged hooked physical fence template example" \
        "$("$prog" --groups | tr -d '\r' | tr '\n' ' ' | sed 's/ $//')"
    gateCase "the tool's tests name each group's fixtures, group:fixture, one a line, in the order they run" \
        "spin:spin bare:bare browser:spin browser:bare browser:filed browser:meshed browser:sounding schedule:schedule worlds:worlds content:filed content:modeled content:meshed content:sounding refusal:lostdep refusal:names refusal:components refusal:processors refusal:zones refusal:nogen refusal:nopreload refusal:nested refusal:kinship refusal:misaimed refusal:misfiled refusal:misheard refusal:unpacked staged:staged staged:unstaged staged:miswired staged:misstaged staged:wrongstage staged:farstaged hooked:mishooked physical:physical fence:fence fence:flags fence:jolted fence:tiers fence:engine template:hello-cube example:fps example:fps-page" \
        "$("$prog" --fixtures | tr -d '\r' | tr '\n' ' ' | sed 's/ $//')"
    gateCase "the tool's tests refuse a lone argument that is neither --groups nor --fixtures" "exit 2" \
        "$("$prog" --group > /dev/null 2>&1; echo "exit $?")"
    gateCase "the tool's tests refuse a group none is named, running nothing" \
        "kyotenclitests: no group is named \`no-such-group\`: \`--groups\` lists them"$'\n'"exit 2" \
        "$("$prog" "$tool" "$kama" "$fixtures" --only no-such-group 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the tool's tests refuse a fixture its group does not have, naming the group's, running nothing" \
        "kyotenclitests: group \`staged\` has no fixture \`no-such\`: its fixtures are staged, unstaged, miswired, misstaged, wrongstage, farstaged"$'\n'"exit 2" \
        "$("$prog" "$tool" "$kama" "$fixtures" --only staged:no-such 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the tool's tests refuse a fixture of a group none is named, running nothing" \
        "kyotenclitests: no group is named \`no-such\`: \`--groups\` lists them"$'\n'"exit 2" \
        "$("$prog" "$tool" "$kama" "$fixtures" --only no-such:spin 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the tool's tests refuse an --only naming no fixture after its colon" "exit 2" \
        "$("$prog" "$tool" "$kama" "$fixtures" --only staged: > /dev/null 2>&1; echo "exit $?")"
    gateCase "--only <group>:<fixture> runs that fixture's cases alone, its tally naming both" \
        "kyoten tool tests, only refusal:nogen: 2 cases, 0 failed" \
        "$("$prog" "$tool" "$kama" "$fixtures" --only refusal:nogen 2>&1 | tr -d '\r' | grep -v '^ok   nogen: ')"
    gateCase "--only <group>:<fixture> runs its group's own setup, then that fixture's cases alone" \
        "kyoten tool tests, only staged:wrongstage: 5 cases, 0 failed" \
        "$("$prog" "$tool" "$kama" "$fixtures" --only staged:wrongstage 2>&1 | tr -d '\r' | grep -Ev '^ok   (solver|wrongstage): ')"
    gateCase "--only <group>:<fixture> runs one fence fixture's cases alone" \
        "kyoten tool tests, only fence:jolted: 5 cases, 0 failed" \
        "$("$prog" "$tool" "$kama" "$fixtures" --only fence:jolted 2>&1 | tr -d '\r' | grep -v '^ok   jolted: ')"
}

# The repositories kyoten builds beside, at the commits .siblings records (KYR-13; web-and-native.md § Decided,
# 2026-12-08): CI checks each out where the gate finds it, and here the gate warns when one is not the commit recorded,
# as tools/kama warns of the compiler. tools/siblings.sh held first to crafted repositories, then this machine's warned of.
step "the repositories beside kyoten (tools/siblings.sh, crafted, then .siblings)"
SIB="$ROOT/$OUT/siblings"   # absolute, since a remote named by a relative path is read from inside the repository
rm -rf "$SIB"
mkdir -p "$SIB/remote" "$SIB/root"
git init -q --bare "$SIB/remote/pkg.git"
git init -q "$SIB/pkg"
sibCommit() { git -C "$SIB/pkg" -c user.name=gate -c user.email=gate@kyoten.invalid commit -q --allow-empty -m "$1"; }
sibCommit one
git -C "$SIB/pkg" remote add origin "$SIB/remote/pkg.git"
git -C "$SIB/pkg" push -q origin HEAD:refs/heads/main 2>/dev/null
git -C "$SIB/pkg" fetch -q origin
pushed="$(git -C "$SIB/pkg" rev-parse HEAD)"
sibCommit two
local_="$(git -C "$SIB/pkg" rev-parse HEAD)"
short() { printf '%s' "${1:0:12}"; }
sibRecord() { printf '# the repositories beside a crafted root\n%s\n' "$1" > "$SIB/root/.siblings"; }
sibRun() { KYOTEN_SIBLINGS_ROOT="$SIB/root" "$ROOT/tools/siblings.sh" "$@" 2>&1; echo "exit $?"; }
sibCase() {
    local name="$1" want="$2" got="$3"
    got="${got//$SIB\//<sib>/}"
    if [ "$got" = "$want" ]; then echo "ok   siblings: $name"
    else echo "FAIL siblings: $name: said '$got', where '$want'"; failed=1; fi
}
sibRecord "../pkg pkg $pushed"
sibCase "check: a checkout at another commit than the record warns, naming both" \
    "warning: ../pkg is at $(short "$local_"), where .siblings records $(short "$pushed"): CI builds the commit recorded"$'\nexit 0' \
    "$(sibRun check)"
git -C "$SIB/pkg" checkout -q --detach "$pushed"
sibCase "check: a clean checkout at the commit recorded says nothing" "exit 0" "$(sibRun check)"
touch "$SIB/pkg/loose"
sibCase "check: a checkout holding changes not committed warns" \
    "warning: ../pkg holds changes not committed, which CI builds without"$'\nexit 0' "$(sibRun check)"
sibCase "record: a checkout holding changes is refused, and the record is left as it was" \
    "siblings: ../pkg holds changes not committed: commit and push them first"$'\nexit 1\n'"../pkg pkg $pushed" \
    "$(sibRun record; grep -v '^#' "$SIB/root/.siblings")"
rm "$SIB/pkg/loose"
sibRecord "examples/games/absent pkg $pushed"
sibCase "check: a repository not checked out here is named" \
    "note: examples/games/absent is not checked out here"$'\nexit 0' "$(sibRun check)"
git -C "$SIB/pkg" checkout -q --detach "$local_"
sibRecord "../pkg pkg $pushed"
sibCase "record: a commit no remote branch holds is refused, since CI could not fetch it" \
    "siblings: ../pkg is at $(short "$local_"), which no remote branch holds: push it first"$'\nexit 1' "$(sibRun record)"
git -C "$SIB/pkg" push -q origin HEAD:refs/heads/main 2>/dev/null
git -C "$SIB/pkg" fetch -q origin
sibCase "record: a clean, pushed checkout's commit is written, the comments kept" \
    "siblings: ../pkg pkg $(short "$local_")"$'\nexit 0\n'"# the repositories beside a crafted root"$'\n'"../pkg pkg $local_" \
    "$(sibRun record; cat "$SIB/root/.siblings")"
sibCase "record: a commit already recorded says nothing" "exit 0" "$(sibRun record)"
sibRecord "../fresh pkg $pushed"
sibCase "checkout: each repository is cloned at its commit where it belongs" \
    "siblings: ../fresh at $(short "$pushed"), from <sib>/remote/pkg.git"$'\nexit 0\n'"$pushed" \
    "$(KYOTEN_SIBLINGS_BASE="$SIB/remote" sibRun checkout; git -C "$SIB/fresh" rev-parse HEAD 2>&1)"
sibCase "checkout: a path already there is refused, left as it was" \
    "siblings: ../fresh is already there: checkout makes each where nothing is"$'\nexit 1' \
    "$(KYOTEN_SIBLINGS_BASE="$SIB/remote" sibRun checkout)"
# A package fetched beside another it names builds on it: kama reads the workspace's overrides for the projects inside its
# folder and not for one beside it (KY-112), which would look for a version not published yet in the registry.
sibLib() { # repository, its kama.json: a repository of one commit holding it, its commit printed
    git init -q --bare "$SIB/remote/$1.git"
    git init -q "$SIB/made-$1"
    printf '%s\n' "$2" > "$SIB/made-$1/kama.json"
    git -C "$SIB/made-$1" -c core.safecrlf=false add kama.json
    git -C "$SIB/made-$1" -c user.name=gate -c user.email=gate@kyoten.invalid commit -q -m "$1"
    git -C "$SIB/made-$1" push -q "$SIB/remote/$1.git" HEAD:refs/heads/main 2>/dev/null
    git -C "$SIB/made-$1" rev-parse HEAD
}
base="$(sibLib base '{ "name": "@y/base", "version": "0.1.0", "kind": "library" }')"
over="$(sibLib over '{ "name": "@y/over", "version": "0.1.0", "kind": "library", "dependencies": { "@y/base": { "version": "^0.1.0" } } }')"
top="$(sibLib top '{ "name": "@y/top", "version": "0.1.0", "kind": "library", "dependencies": { "@y/base": { "version": "^0.1.0" }, "o": { "package": "@y/over", "version": "^0.1.0" } } }')"
sibRecord "../base base $base
../over over $over
../top top $top"
sibCase "checkout: a package naming others fetched beside it is overridden with them, one naming none left alone" \
    "siblings: ../base at $(short "$base"), from <sib>/remote/base.git"$'\n'"siblings: ../over at $(short "$over"), from <sib>/remote/over.git"$'\n'"siblings: ../top at $(short "$top"), from <sib>/remote/top.git"$'\n'"siblings: ../over builds on @y/base beside it"$'\n'"siblings: ../top builds on @y/base and @y/over beside it"$'\nexit 0\n''absent'$'\n''{ "overrides": { "@y/base": { "path": "../base" } } }'$'\n''{ "overrides": { "@y/base": { "path": "../base" }, "@y/over": { "path": "../over" } } }' \
    "$(KYOTEN_SIBLINGS_BASE="$SIB/remote" sibRun checkout; cat "$SIB/base/kama.local.json" 2>/dev/null || echo absent; cat "$SIB/over/kama.local.json" "$SIB/top/kama.local.json" 2>&1)"
# The workspace's overrides (web-and-native.md § Decided, 2026-12-13): kama_workspace.local.json, beside the root's
# kama_workspace.json, overrides each package .siblings records with its checkout, so every project the workspace
# lists builds on it. Two packages checked out, an example game, which is a program and never overridden, and a
# package not checked out here.
mkdir -p "$SIB/lib" "$SIB/two" "$SIB/root/examples/games/ex"
printf '{\n  "name": "@x/lib",\n  "version": "0.1.1",\n  "kind": "library"\n}\n' > "$SIB/lib/kama.json"
printf '{ "name": "@x/two", "version": "0.1.0", "kind": "library", "dependencies": { "@x/lib": { "version": "^0.1.1" } } }\n' > "$SIB/two/kama.json"
printf '{ "name": "ex", "version": "0.1.0", "kind": "executable" }\n' > "$SIB/root/examples/games/ex/kama.json"
sibRecord "../lib lib $pushed
../two two $pushed
examples/games/ex ex $pushed
../gone gone $pushed"
sibLocal="$SIB/root/kama_workspace.local.json"
rm -f "$sibLocal"
sibCase "overridden: no kama_workspace.local.json is refused, naming the command that writes it" \
    "note: ../gone is not checked out here"$'\n'"siblings: no kama_workspace.local.json, so every project the workspace lists builds on the registry's copy of each package: write it with tools/siblings.sh overrides"$'\nexit 1' \
    "$(sibRun overridden)"
sibCase "overrides: each package checked out is overridden with its checkout, the example and the one not checked out left out" \
    "note: ../gone is not checked out here"$'\n'"siblings: kama_workspace.local.json overrides @x/lib with ../lib"$'\n'"siblings: kama_workspace.local.json overrides @x/two with ../two"$'\nexit 0\n'"{"$'\n'"  \"overrides\": {"$'\n'"    \"@x/lib\": { \"path\": \"../lib\" },"$'\n'"    \"@x/two\": { \"path\": \"../two\" }"$'\n'"  }"$'\n'"}" \
    "$(sibRun overrides; cat "$sibLocal")"
sibCase "overridden: a file overriding each package says nothing" \
    "note: ../gone is not checked out here"$'\nexit 0' "$(sibRun overridden)"
sibCase "overrides: a file already overriding each package is left as it is" \
    "note: ../gone is not checked out here"$'\nexit 0\n'"$(cat "$sibLocal")" "$(sibRun overrides; cat "$sibLocal")"
printf '{"overrides":{\n  "@x/audio": {"path": "../audio"},\n  "@x/two":{ "path":"../two" }, "@x/lib": {\n    "path": "../lib"\n  }\n}}\n' > "$sibLocal"
sibCase "overridden: a file spaced otherwise, holding the machine's own overrides as well, is enough" \
    "note: ../gone is not checked out here"$'\nexit 0' "$(sibRun overridden)"
printf '{ "overrides": { "@x/lib": { "path": "xx/lib" }, "@x/two": { "path": "../elsewhere" } } }\n' > "$sibLocal"
sibCase "overridden: a package overridden with another folder is named, one its path would match as a pattern too" \
    "note: ../gone is not checked out here"$'\n'"siblings: kama_workspace.local.json does not override @x/lib with ../lib: add it, or remove the file and write it with tools/siblings.sh overrides"$'\n'"siblings: kama_workspace.local.json does not override @x/two with ../two: add it, or remove the file and write it with tools/siblings.sh overrides"$'\nexit 1' \
    "$(sibRun overridden)"
mkdir -p "$SIB/c^++(x)—"
printf '{ "name": "@x/cpp", "version": "0.1.0", "kind": "library" }\n' > "$SIB/c^++(x)—/kama.json"
sibRecord "../c^++(x)— cpp $pushed"
printf '{ "overrides": { "@x/cpp": { "path": "../c^++(x)—" } } }\n' > "$sibLocal"
sibCase "overridden: a package whose path holds a pattern's own characters is matched as itself" \
    "exit 0" "$(sibRun overridden)"
printf '{ "overrides": { "@x/cpp": { "path": "../c^x" } } }\n' > "$sibLocal"
sibCase "overridden: a path a pattern's characters would match otherwise is named" \
    "siblings: kama_workspace.local.json does not override @x/cpp with ../c^++(x)—: add it, or remove the file and write it with tools/siblings.sh overrides"$'\nexit 1' \
    "$(sibRun overridden)"
sibRecord "../lib lib $pushed
../two two $pushed
examples/games/ex ex $pushed
../gone gone $pushed"
printf '{ "overrides": { "@x/lib": { "path": "../lib" } } }\n' > "$sibLocal"
sibCase "overrides: a file that misses a package is refused, and left as it was" \
    "note: ../gone is not checked out here"$'\n'"siblings: kama_workspace.local.json is already there and does not override @x/two with ../two: add it, or remove the file to have it written"$'\nexit 1\n'"$(cat "$sibLocal")" \
    "$(sibRun overrides; cat "$sibLocal")"
sibRecord "examples/games/ex ex $pushed"
rm -f "$sibLocal"
sibCase "overrides: with no package checked out, nothing is written" \
    "siblings: no package .siblings records is checked out here, so there is nothing to override"$'\nexit 0\n'"absent" \
    "$(sibRun overrides; [ -e "$sibLocal" ] && echo present || echo absent)"
sibCase "overridden: with no package checked out, nothing is needed" "exit 0" "$(sibRun overridden)"
"$ROOT/tools/siblings.sh" check
must "the workspace's overrides name each package checked out (tools/siblings.sh overridden)" \
    "$ROOT/tools/siblings.sh" overridden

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

step "kama check"
must "kama pkg install kama_workspace.json" quiet "$KAMA" pkg install kama_workspace.json
# The engine's half, in the part that runs `engine` (tools/gate-parts.txt): its tests and Jolt's adapter's, natively
# and on wasm, debug and release, and the frame guard.
# The engine is checked once a leg, by the tool's tests' `fence:engine` (`kyoten check`, which runs `kama check` on it in
# every configuration it has), and its tests by the four builds below, which analyze the same configurations, so a check
# of their own runs only where the web's two builds do not (web-and-native.md § Decided, 2026-12-27, the audit).
if runs engine; then
    must "kama pkg install $TESTS/kama.json" quiet "$KAMA" pkg install "$TESTS/kama.json"
    [ "$wasm" = 1 ] || must "kama check $TESTS/kama.json" "$KAMA" check "$TESTS/kama.json"

    # On Windows the release build leaves kama's `-ffunction-sections` out, through clang's own CCC_OVERRIDE_OPTIONS: a
    # release is one C file, each function three sections of its object, and msys2's GNU ld misreads every section past
    # the 32,767th (KY-105). A manifest's `cflags` come before kama's flag, so none can turn it off. A stopgap: it goes
    # once msys2 ships a binutils newer than 2.47, whose ld reads them, or kama keeps under the limit itself.
    for mode in debug release; do
        step "engine tests, native, $mode"
        flag=""
        clangLess=()
        if [ "$mode" = release ]; then
            flag="--release"
            [ -n "$EXE" ] && clangLess=(env "CCC_OVERRIDE_OPTIONS=#x-ffunction-sections")
        fi
        exe="$OUT/native-$mode/kyotentests$EXE"
        if ${clangLess[@]+"${clangLess[@]}"} "$KAMA" build "$TESTS/kama.json" $flag -o "$exe" > "$OUT/build-$mode.log" 2>&1; then
            must "engine tests, native, $mode" "$exe"
        else
            buildFailed "engine tests, native, $mode" "$OUT/build-$mode.log"
        fi
    done

    for mode in debug release; do
        step "engine tests, wasm, $mode, under node"
        if [ "$wasm" = 1 ]; then
            flag=""
            [ "$mode" = release ] && flag="--release"
            if "$KAMA" build "$TESTS/kama.json" $flag --target WASM -o "$OUT/wasm-$mode/kyotentests.js" \
                    > "$OUT/build-wasm-$mode.log" 2>&1; then
                # Under node, emscripten looks for a program's `.data` (the engine's content, which its manifest's
                # `preloadFiles` packs into every program on it) in the working directory, so node runs from the build's folder.
                must "engine tests, wasm, $mode" inDir "$OUT/wasm-$mode" node kyotentests.js
                if [ "$mode" = release ]; then closured "$OUT/wasm-$mode/kyotentests.js" "engine tests, wasm, release"; fi
            else
                buildFailed "engine tests, wasm, $mode" "$OUT/build-wasm-$mode.log"
            fi
        else
            echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell, bash -lic)"
        fi
    done

    # Jolt's adapter, @kyoten/physics_jolt (physics.md § Decided, 2026-12-06, question 8): its tests are one program on the
    # adapter and the engine, natively and on wasm, debug and release. A walk's hash is held to the one recorded natively
    # on Windows, so each leg also holds Jolt's determinism across platforms on the adapter's own moves.
    PJ=physics_jolt
    PJ_OUT="$PJ/tests/out"
    mkdir -p "$PJ_OUT"
    step "kama check $PJ"
    must "kama pkg install $PJ/tests/kama.json" quiet "$KAMA" pkg install "$PJ/tests/kama.json"
    must "kama check $PJ/kama.json" "$KAMA" check "$PJ/kama.json"
    must "kama check $PJ/tests/kama.json" "$KAMA" check "$PJ/tests/kama.json"
    for mode in debug release; do
        step "$PJ tests, native, $mode"
        flag=""
        [ "$mode" = release ] && flag="--release"
        exe="$PJ_OUT/native-$mode/physicsjolttests$EXE"
        if "$KAMA" build "$PJ/tests/kama.json" $flag -o "$exe" > "$PJ_OUT/build-$mode.log" 2>&1; then
            must "$PJ tests, native, $mode" "$exe"
        else
            buildFailed "$PJ tests, native, $mode" "$PJ_OUT/build-$mode.log"
        fi
    done
    for mode in debug release; do
        step "$PJ tests, wasm, $mode, under node"
        if [ "$wasm" = 1 ]; then
            flag=""
            [ "$mode" = release ] && flag="--release"
            if "$KAMA" build "$PJ/tests/kama.json" $flag --target WASM -o "$PJ_OUT/wasm-$mode/physicsjolttests.js" \
                    > "$PJ_OUT/build-wasm-$mode.log" 2>&1; then
                # The engine's content rides in every program on it, so node runs from the build's folder, as above.
                must "$PJ tests, wasm, $mode" inDir "$PJ_OUT/wasm-$mode" node physicsjolttests.js
                if [ "$mode" = release ]; then closured "$PJ_OUT/wasm-$mode/physicsjolttests.js" "$PJ tests, wasm, release"; fi
            else
                buildFailed "$PJ tests, wasm, $mode" "$PJ_OUT/build-wasm-$mode.log"
            fi
        else
            echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell, bash -lic)"
        fi
    done

    # The 64 KiB frame guard (components § Decided, question 6, choice 5, and its entry of 2026-12-08), a quarter of the
    # web's stack, which the engine's manifest pins at 256 KiB. The engine's manifest sets the guard on every target but
    # Windows, and a dependency's cflags reach its consumer's build, so it holds for every game without the game saying so.
    # tools/fixtures/frame-guard is a game with a 68 KB frame and no flag of its own: its build must be refused by the
    # guard, and on Windows, where the guard is off, it must build. Built with --define WITHIN its frame is 60 KB, under
    # the guard, and it must build on every target, so the two hold the guard between 60,000 and 68,000 bytes; its debug
    # web build must state the pinned stack, 262144 bytes, as emscripten's stack check names it.
    # tools/fixtures/frame-guard-release has the 68 KB frame in its release build alone: built for the web at --release
    # it must be refused, so the guard holds at the level a game ships, and in debug it must build, so a release leg that
    # lost its `--release` fails. tools/fixtures/frame-guard-cxx has a 40 KB frame in a C++ source, as Jolt's deepest
    # queries do (48,256 bytes in EPA): the guard holds kama's code and C, and vendored C++ is held by its own suites on
    # the 256 KiB web stack, so the engine's cxxflags quiet the guard on C++ alone (components § Decided, 2026-12-07), and
    # it must build on every target, debug and release. Built with --define KAMA_FRAME it has a 68 KB kama frame too, which
    # must be refused off Windows, so the guard is shown holding kama's C with C++ in the same build. A refusal counts only
    # when no C++ file was refused.
    FIXTURE=tools/fixtures/frame-guard
    RELEASE_FIXTURE=tools/fixtures/frame-guard-release
    CXX_FIXTURE=tools/fixtures/frame-guard-cxx
    guard_build() {
        local label="$1" want="$2" fixture="$3" why="$4"; shift 4
        local log="$OUT/frame-guard-$label.log"
        if "$KAMA" build "$fixture/kama.json" "$@" > "$log" 2>&1; then
            if [ "$want" = built ]; then echo "ok   frame guard, $label: $why"
            else echo "FAIL frame guard, $label: a 68 KB frame built"; failed=1; fi
        elif [ "$want" = refused ] && grep -q "frame-larger-than" "$log" && ! grep -q "\.cpp:.*frame-larger-than" "$log"; then
            echo "ok   frame guard, $label: a 68 KB frame is refused"
        else
            echo "FAIL frame guard, $label: the build failed, but not by the guard"
            tail -n 20 "$log"
            failed=1
        fi
    }
    step "the frame guard"
    must "kama pkg install $FIXTURE/kama.json" quiet "$KAMA" pkg install "$FIXTURE/kama.json"
    must "kama pkg install $RELEASE_FIXTURE/kama.json" quiet "$KAMA" pkg install "$RELEASE_FIXTURE/kama.json"
    must "kama pkg install $CXX_FIXTURE/kama.json" quiet "$KAMA" pkg install "$CXX_FIXTURE/kama.json"
    case "$(uname -s)" in
        MINGW*|MSYS*|CYGWIN*) guard_build native built "$FIXTURE" "off on Windows, so a 68 KB frame builds" \
            -o "$OUT/frame-guard/native/frameguard$EXE" ;;
        *) guard_build native refused "$FIXTURE" "" -o "$OUT/frame-guard/native/frameguard$EXE"
           guard_build native-cxx-with-kama-frame refused "$CXX_FIXTURE" "" --define KAMA_FRAME \
               -o "$OUT/frame-guard/native-cxx-kama/frameguardcxx$EXE" ;;
    esac
    guard_build native-within built "$FIXTURE" "a 60 KB frame builds, under the 64 KiB guard" --define WITHIN \
        -o "$OUT/frame-guard/native-within/frameguard$EXE"
    guard_build native-cxx built "$CXX_FIXTURE" "a 40 KB frame in C++ builds, held by its own suites" \
        -o "$OUT/frame-guard/native-cxx/frameguardcxx$EXE"
    if [ "$wasm" = 1 ]; then
        guard_build wasm refused "$FIXTURE" "" --target WASM -o "$OUT/frame-guard/wasm/frameguard.js"
        guard_build wasm-within built "$FIXTURE" "a 60 KB frame builds, under the 64 KiB guard" --define WITHIN \
            --target WASM -o "$OUT/frame-guard/wasm-within/frameguard.js"
        # The web's stack, as emscripten's stack check names it in a debug build: the engine pins it at 256 KiB, so the
        # guard stays a quarter of it whatever kama's default becomes.
        stack="$(grep -o "STACK_SIZE (currently set to [0-9]*)" "$OUT/frame-guard/wasm-within/frameguard.js" 2>/dev/null \
            | head -n 1 | grep -o "[0-9]*" || true)"
        if [ "$stack" = 262144 ]; then echo "ok   frame guard, wasm-stack: the web's stack is pinned at 262144 bytes"
        else
            echo "FAIL frame guard, wasm-stack: the web's stack is '${stack:-not stated}', not the 262144 bytes the engine pins"
            failed=1
        fi
        guard_build wasm-release refused "$RELEASE_FIXTURE" "" --release --target WASM \
            -o "$OUT/frame-guard/wasm-release/frameguard.js"
        guard_build wasm-release-fixture-in-debug built "$RELEASE_FIXTURE" \
            "the release fixture's debug build has no 68 KB frame" --target WASM -o "$OUT/frame-guard/wasm-release-debug/frameguard.js"
        guard_build wasm-cxx built "$CXX_FIXTURE" "a 40 KB frame in C++ builds, held by its own suites" \
            --target WASM -o "$OUT/frame-guard/wasm-cxx/frameguardcxx.js"
        guard_build wasm-cxx-release built "$CXX_FIXTURE" "a 40 KB frame in C++ builds at --release, held by its own suites" \
            --release --target WASM -o "$OUT/frame-guard/wasm-cxx-release/frameguardcxx.js"
        guard_build wasm-cxx-with-kama-frame refused "$CXX_FIXTURE" "" --define KAMA_FRAME --target WASM \
            -o "$OUT/frame-guard/wasm-cxx-kama/frameguardcxx.js"
    else
        echo "skip the frame guard on wasm: no emcc or node on PATH"
    fi
    engineSpans=$((engineSpans + 1))
else
    echo "skip the engine's half (its tests, Jolt's adapter's and the frame guard): part $gatePart runs $gateRuns"
fi

# `fetchCases <fetch-browsers.sh>`: the pinned Firefox never updates itself (KYR-13; kama-graphics bd42661). The script
# writes Firefox's enterprise policy DisableAppUpdate beside a pinned Firefox, fetched or already there, and refuses a
# Firefox there that is no longer the pinned version, read from its own application.ini, as this Windows machine's had
# updated itself (2026-12-09), naming the folder to remove. Held on crafted folders holding the pinned versions in each
# platform's layout (KAMA_BROWSERS_PLATFORM), so nothing is fetched; each browser's program is an empty file, which
# tools/browsers.mjs then names.
fetchCases() {
    local script="$1" root="$ROOT/$OUT/fetch-browsers" chrome firefox policy n=0
    chrome="$(sed -n 's/^CHROME=//p' "$script")"
    firefox="$(sed -n 's/^FIREFOX=//p' "$script")"
    policy='{ "policies": { "DisableAppUpdate": true } }'
    rm -rf "$root"
    # A crafted folder, its Firefox of the version given (the pin's unless one is named), each application.ini as Firefox
    # writes it, the Windows one with CRLF line endings, so its layout's case holds the version read without its CR.
    craft() {
        local d="$1" version="${2:-$firefox}" c="$1/chrome-$chrome" f="$1/firefox-$firefox"
        mkdir -p "$c/chrome-linux64" "$c/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS" "$c/chrome-win64" \
                 "$f/firefox" "$f/Firefox.app/Contents/Resources" "$f/Firefox.app/Contents/MacOS" "$f/core"
        : > "$c/chrome-linux64/chrome"; : > "$c/chrome-win64/chrome.exe"
        : > "$c/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing"
        : > "$f/firefox/firefox"; : > "$f/Firefox.app/Contents/MacOS/firefox"; : > "$f/core/firefox.exe"
        printf '[App]\nVendor=Mozilla\nName=Firefox\nVersion=%s\n' "$version" > "$f/firefox/application.ini"
        printf '[App]\nVendor=Mozilla\nName=Firefox\nVersion=%s\n' "$version" > "$f/Firefox.app/Contents/Resources/application.ini"
        printf '[App]\r\nVendor=Mozilla\r\nName=Firefox\r\nVersion=%s\r\n' "$version" > "$f/core/application.ini"
    }
    # What a run on folder <d> as platform <p> says of itself, its exit status, then the policy beside the Firefox in the
    # layout <app>, or "no policy": the folder written as <dir>.
    fetched() {
        local d="$1" p="$2" app="$3" said status=0
        said="$(unset KAMA_BROWSER KAMA_BROWSER_LEGS; KAMA_BROWSERS_INSTALLED=0 KAMA_BROWSERS="$d" KAMA_BROWSERS_PLATFORM="$p" \
                "$script" 2>&1)" || status=$?
        grep '^fetch-browsers: ' <<< "$said" | tr -d '\r' | sed "s|$d|<dir>|g" || true
        echo "exit $status"
        cat "$d/firefox-$firefox/$app/distribution/policies.json" 2>/dev/null || echo "no policy"
    }
    local p app
    for p in Linux:firefox Darwin:Firefox.app/Contents/Resources MINGW64_NT-10.0:core; do
        app="${p#*:}"
        n=$((n + 1)); craft "$root/$n"
        gateCase "fetch-browsers writes Firefox's policy against updating itself beside a pinned Firefox, ${p%%:*}'s layout" \
            "fetch-browsers: Firefox $firefox never updates itself (<dir>/firefox-$firefox/$app/distribution/policies.json)"$'\n'"exit 0"$'\n'"$policy" \
            "$(fetched "$root/$n" "${p%%:*}" "$app")"
    done
    gateCase "fetch-browsers writes nothing beside a Firefox whose policy is there" "exit 0"$'\n'"$policy" \
        "$(fetched "$root/1" Linux firefox)"
    printf '{ "policies": {} }\n' > "$root/1/firefox-$firefox/firefox/distribution/policies.json"
    gateCase "fetch-browsers writes the policy again over one that says otherwise" \
        "fetch-browsers: Firefox $firefox never updates itself (<dir>/firefox-$firefox/firefox/distribution/policies.json)"$'\n'"exit 0"$'\n'"$policy" \
        "$(fetched "$root/1" Linux firefox)"
    n=$((n + 1)); craft "$root/$n" 161.0.1
    gateCase "fetch-browsers refuses a Firefox that updated itself, naming its version and the folder to remove, writing no policy" \
        "fetch-browsers: the Firefox in <dir>/firefox-$firefox is 161.0.1, not the pinned $firefox: it updated itself: remove <dir>/firefox-$firefox and run this again"$'\n'"exit 1"$'\n'"no policy" \
        "$(fetched "$root/$n" Linux firefox)"
    n=$((n + 1)); craft "$root/$n"; rm "$root/$n/firefox-$firefox/firefox/application.ini"
    gateCase "fetch-browsers refuses a Firefox with no application.ini, naming the folder to remove" \
        "fetch-browsers: Firefox $firefox has no <dir>/firefox-$firefox/firefox/application.ini to say its version: remove <dir>/firefox-$firefox and run this again"$'\n'"exit 1"$'\n'"no policy" \
        "$(fetched "$root/$n" Linux firefox)"
    n=$((n + 1)); craft "$root/$n"; : > "$root/$n/firefox-$firefox/firefox/distribution"
    gateCase "fetch-browsers refuses a Firefox whose policy it cannot write, naming the folder to remove" \
        "fetch-browsers: could not write <dir>/firefox-$firefox/firefox/distribution/policies.json, which keeps Firefox $firefox from updating itself: remove <dir>/firefox-$firefox and run this again"$'\n'"exit 1"$'\n'"no policy" \
        "$(fetched "$root/$n" Linux firefox)"
}

# The browsers the gate names (tools/browsers.mjs): KAMA_BROWSERS_INSTALLED=0 leaves Edge and Chrome as installed out,
# since they run as a player's, on a real GPU, which a hosted runner has none of (web-and-native.md § Decided,
# 2026-12-08); the pinned browsers stay, Chrome for Testing on SwiftShader. Held with nothing pinned: it names none.
step "the browsers the gate names (tools/browsers.mjs)"
if command -v node >/dev/null 2>&1; then
    mkdir -p "$OUT/browsers-none"
    said="$(unset KAMA_BROWSER KAMA_BROWSER_LEGS
            KAMA_BROWSERS_INSTALLED=0 KAMA_BROWSERS="$OUT/browsers-none" node tools/browsers.mjs run 2>/dev/null; echo "exit $?")"
    if [ "$said" = "exit 3" ]; then
        echo "ok   browsers: KAMA_BROWSERS_INSTALLED=0 names no browser as installed, so with none pinned it names none"
    else
        echo "FAIL browsers: KAMA_BROWSERS_INSTALLED=0 with none pinned said '$said', where 'exit 3'"
        failed=1
    fi
    if [ "${KAMA_BROWSERS_INSTALLED:-}" = 0 ]; then
        echo "skip Edge and Chrome as installed: KAMA_BROWSERS_INSTALLED=0, a runner with no GPU (web-and-native.md § Decided, 2026-12-08)"
    fi
    # tools/fetch-browsers.sh fills the folder tools/browsers.mjs reads, $KAMA_BROWSERS unset: under msys2 its $HOME
    # is msys2's own, not the Windows profile node reads, and a fetch there was never found. $HOME is a crafted folder
    # here, so the case holds whatever home the shell was started with; elsewhere node reads $HOME too.
    samePath() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }
    pinned="$(unset KAMA_BROWSERS; HOME="$ROOT/$OUT/home" node tools/browsers.mjs dir 2>/dev/null | tr -d '\r' || true)"
    gateCase "tools/browsers.mjs names the folder it reads the pinned browsers from" "a folder" "${pinned:+a folder}"
    gateCase "tools/fetch-browsers.sh fills the folder tools/browsers.mjs reads" "$(samePath "$pinned")" \
        "$(samePath "$(unset KAMA_BROWSERS; HOME="$ROOT/$OUT/home" tools/fetch-browsers.sh --dir)")"
    if command -v cygpath >/dev/null 2>&1; then
        gateCase "under msys2, tools/fetch-browsers.sh writes that folder as msys2's tools take it" "/" \
            "$(unset KAMA_BROWSERS; tools/fetch-browsers.sh --dir | cut -c1)"
    fi
    fetchCases tools/fetch-browsers.sh
    # What each browser is started with (tools/browsers.mjs' kamaRunFlags, on each platform node names). On Linux,
    # Firefox ships its WebGPU off, so it is turned on by pref; and Chrome for Testing's compositor runs on Vulkan,
    # without which its canvas gets no WebGPU (rendering.md § Decided, 2026-12-13, the Linux box).
    ffPath="$OUT/browsers-fake/firefox-160.0/core/firefox.exe"
    cftPath="$OUT/browsers-fake/chrome-157.0.8103.50/chrome-win64/chrome.exe"
    flagsOn() {
        node --input-type=module -e "import { kamaRunFlags } from './tools/browsers.mjs';
            console.log(kamaRunFlags(process.argv[1], process.argv[2]).join(' '));" "$2" "$1" | tr -d '\r'
    }
    cftFlags="--scale 1.5 --chromium-arg --enable-unsafe-webgpu --chromium-arg --enable-unsafe-swiftshader --chromium-arg --disable-features=NetworkServiceSandbox"
    gateCase "on Linux, Firefox turns its WebGPU on" "--firefox-pref dom.webgpu.enabled=true" "$(flagsOn linux "$ffPath")"
    gateCase "on Windows, Firefox takes no flag" "" "$(flagsOn win32 "$ffPath")"
    gateCase "on macOS, Firefox takes no flag" "" "$(flagsOn darwin "$ffPath")"
    gateCase "on Linux, the pinned Chrome for Testing composites on Vulkan, so its canvas gets WebGPU" \
        "$cftFlags --chromium-arg --enable-features=Vulkan --chromium-arg --use-angle=vulkan" "$(flagsOn linux "$cftPath")"
    gateCase "on Windows, the pinned Chrome for Testing takes no Vulkan flag" "$cftFlags" "$(flagsOn win32 "$cftPath")"
    gateCase "on macOS, the pinned Chrome for Testing takes no Vulkan flag" "$cftFlags" "$(flagsOn darwin "$cftPath")"
    gateCase "Edge runs at a scale of 1.5, as a player's does otherwise" "--scale 1.5" \
        "$(flagsOn win32 "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe")"
    # A page that sounds renders with no device below it, so a test makes no sound, and keeps the rule that
    # holds a page's sound until its first click (audio.md § Decided, 2026-12-29).
    soundFlags() { node tools/browsers.mjs "$1" "$2" | tr -d '\r' | tr '\n' ' ' | sed 's/ $//'; }
    gateCase "Firefox renders a test's sound with no device" "--firefox-pref media.cubeb.force_mock_context=true" "$(soundFlags fake "$ffPath")"
    gateCase "a Chromium renders a test's sound with no device" "--chromium-arg --disable-audio-output" "$(soundFlags fake "$cftPath")"
    gateCase "Firefox's own rule holds a page's sound until its first click" \
        "--firefox-pref media.autoplay.default=1 --firefox-pref media.autoplay.block-webaudio=true" "$(soundFlags gesture "$ffPath")"
    gateCase "a Chromium's own rule does too" "--chromium-arg --autoplay-policy=document-user-activation-required" "$(soundFlags gesture "$cftPath")"
else
    echo "skip no node on PATH"
fi

# The browser legs, and what the gate says when they do not run (browserLegs, below): KAMA_BROWSER_LEGS=0 leaves every
# one out, each skip printed, as CI's Linux and Windows runners run; =1 fails a leg that would be skipped, as CI's macOS
# runner runs, which holds them (web-and-native.md § Decided, 2026-12-08, question 14); unset, each machine runs the
# browsers it has. Held on a crafted folder with one pinned Firefox in it, and on an empty one.
step "the browser legs switch (KAMA_BROWSER_LEGS, browserLegs), crafted"
LEGS_LEFT_OUT="KAMA_BROWSER_LEGS=0, left out on this runner (web-and-native.md § Decided, 2026-12-08)"
browserLegs() {
    browsers=""
    if ! command -v node >/dev/null 2>&1; then
        if [ "${KAMA_BROWSER_LEGS:-}" = 1 ]; then echo "FAIL the browser legs: KAMA_BROWSER_LEGS=1, and there is no node on PATH"; failed=1
        else echo "skip the browser legs: no node on PATH"; fi
        return 0
    fi
    local said status=0
    said="$(node tools/browsers.mjs run 2> "$OUT/browsers-run.err")" || status=$?
    case "$status" in
        0)  if [ "$wasm" = 1 ]; then browsers="$(tr -d '\r' <<< "$said")"
            elif [ "${KAMA_BROWSER_LEGS:-}" = 1 ]; then
                echo "FAIL the browser legs: KAMA_BROWSER_LEGS=1, and there is no emcc on PATH to build their pages"; failed=1
            else echo "skip the browser legs: no emcc or node on PATH"; fi ;;
        3)  echo "skip the browser legs: tools/browsers.mjs finds no browser (pin one under ~/browsers, or set KAMA_BROWSER)" ;;
        4)  for leg in "spin and bare" "the hello cube" "fps"; do echo "skip $leg in a browser: $LEGS_LEFT_OUT"; done ;;
        5)  echo "FAIL the browser legs: KAMA_BROWSER_LEGS=1, and tools/browsers.mjs finds no browser"; failed=1 ;;
        *)  echo "FAIL tools/browsers.mjs run: exit $status: $(head -n 1 "$OUT/browsers-run.err" | tr -d '\r')"; failed=1 ;;
    esac
}
if command -v node >/dev/null 2>&1; then
    fake="$OUT/browsers-fake/firefox-160.0"
    mkdir -p "$fake/core" "$fake/firefox" "$fake/Firefox.app/Contents/MacOS" "$OUT/browsers-none"
    : > "$fake/core/firefox.exe"; : > "$fake/firefox/firefox"; : > "$fake/Firefox.app/Contents/MacOS/firefox"
    # A case: its name, what the gate must say, then KAMA_BROWSER_LEGS (or "unset"), the pinned folder, $wasm, and the
    # browser KAMA_BROWSER names, if any.
    legsCase() {
        local name="$1" want="$2" legs="$3" pinned="$4" haswasm="$5" named="${6:-}"
        gateCase "$name" "$want" "$(failed=0; wasm="$haswasm"
            if [ -n "$named" ]; then export KAMA_BROWSER="$named"; else unset KAMA_BROWSER; fi
            export KAMA_BROWSERS_INSTALLED=0 KAMA_BROWSERS="$pinned"
            if [ "$legs" = unset ]; then unset KAMA_BROWSER_LEGS; else export KAMA_BROWSER_LEGS="$legs"; fi
            browserLegs > "$OUT/legs-said.txt"
            cat "$OUT/legs-said.txt"; echo "failed=$failed named=$(grep -c . <<< "$browsers" || true)")"
    }
    leftOut="skip spin and bare in a browser: $LEGS_LEFT_OUT"$'\n'"skip the hello cube in a browser: $LEGS_LEFT_OUT"
    leftOut+=$'\n'"skip fps in a browser: $LEGS_LEFT_OUT"
    legsCase "unset, a pinned browser is named" "failed=0 named=1" unset "$OUT/browsers-fake" 1
    legsCase "unset, none pinned: the legs are skipped, saying so" \
        "skip the browser legs: tools/browsers.mjs finds no browser (pin one under ~/browsers, or set KAMA_BROWSER)"$'\n'"failed=0 named=0" \
        unset "$OUT/browsers-none" 1
    legsCase "0 leaves every browser leg out though one is pinned, each skip printed" "$leftOut"$'\n'"failed=0 named=0" \
        0 "$OUT/browsers-fake" 1
    legsCase "0 leaves them out with no emcc too, saying why" "$leftOut"$'\n'"failed=0 named=0" 0 "$OUT/browsers-fake" 0
    legsCase "0 leaves out a browser KAMA_BROWSER names" "$leftOut"$'\n'"failed=0 named=0" 0 "$OUT/browsers-none" 1 \
        "$fake/core/firefox.exe"
    legsCase "unset, KAMA_BROWSER alone is named" "failed=0 named=1" unset "$OUT/browsers-none" 1 "$fake/core/firefox.exe"
    legsCase "1 with a pinned browser names it" "failed=0 named=1" 1 "$OUT/browsers-fake" 1
    legsCase "1 with none pinned fails" \
        "FAIL the browser legs: KAMA_BROWSER_LEGS=1, and tools/browsers.mjs finds no browser"$'\n'"failed=1 named=0" \
        1 "$OUT/browsers-none" 1
    legsCase "1 with no emcc fails, a skipped leg" \
        "FAIL the browser legs: KAMA_BROWSER_LEGS=1, and there is no emcc on PATH to build their pages"$'\n'"failed=1 named=0" \
        1 "$OUT/browsers-fake" 0
    legsCase "unset with no emcc skips, saying so" "skip the browser legs: no emcc or node on PATH"$'\n'"failed=0 named=0" \
        unset "$OUT/browsers-fake" 0
    legsCase "another value is refused, never read as unset" \
        "FAIL tools/browsers.mjs run: exit 2: browsers: KAMA_BROWSER_LEGS is '2', where 0, 1 or unset"$'\n'"failed=1 named=0" \
        2 "$OUT/browsers-fake" 1
else
    echo "skip no node on PATH"
fi

# The kyoten tool (components § Decided, step 5.3): built as `kyoten`, then its tests, one program that runs the tool
# on the fixture games in tools/kyoten/tests/fixtures/, with the tool, the compiler and the fixtures handed to it. The
# spin and schedule fixtures' web builds, debug and release, run under node when emcc and node are there, and the spin
# fixture's page in each browser tools/browsers.mjs names, debug and release, drawn on the page's canvas, its frame
# printed and held (rendering.md § Decided, 2026-12-03, the drawing part's web half), and the filed fixture's, its
# files fetched from the tool's asset host (content-delivery-tool.md § Decided, 2026-12-20). The program asks
# tools/browsers.mjs for them itself; where it names one, a run holding fewer frames than two a browser fails, so the
# leg is never skipped by accident.
TOOL=tools/kyoten
step "the kyoten tool"
must "kama pkg install $TOOL/kama.json" quiet "$KAMA" pkg install "$TOOL/kama.json"
must "kama pkg install $TOOL/tests/kama.json" quiet "$KAMA" pkg install "$TOOL/tests/kama.json"
# Each part builds both programs, whose builds analyze them; the check beside them, which reads a file nothing imports
# too, runs once a leg.
if runs engine; then
    must "kama check $TOOL/kama.json" "$KAMA" check "$TOOL/kama.json"
    must "kama check $TOOL/tests/kama.json" "$KAMA" check "$TOOL/tests/kama.json"
fi
tool_exe="$TOOL/out/kyoten$EXE"
tool_tests="$TOOL/tests/out/kyotenclitests$EXE"
tool_built=0
if ! "$KAMA" build "$TOOL/kama.json" -o "$tool_exe" > "$OUT/build-tool.log" 2>&1; then
    buildFailed "the kyoten tool" "$OUT/build-tool.log"
elif ! "$KAMA" build "$TOOL/tests/kama.json" -o "$tool_tests" > "$OUT/build-tool-tests.log" 2>&1; then
    buildFailed "the kyoten tool's tests" "$OUT/build-tool-tests.log"
else
    tool_built=1
fi
if [ "$tool_built" = 1 ]; then
    web=()
    browsed=0
    if [ "$wasm" = 1 ]; then web=(--wasm); else echo "skip the spin fixture on wasm: no emcc or node on PATH"; fi
    browserLegs
    if [ -n "$browsers" ]; then
        web+=(--browsers "$ROOT/tools/browsers.mjs")
        browsed="$(grep -c . <<< "$browsers")"
    fi
    # Each browser named is held below, a frame per leg; a run held to its browser legs that named one and counts none
    # would hold none of them.
    if [ -n "$browsers" ] && [ "$browsed" = 0 ]; then
        echo "FAIL the browser legs: tools/browsers.mjs named a browser, and the gate counts none to hold"
        failed=1
    fi
    # What kama says of the engine, asked once here and lent to each fixture (tests/src/setup.kama), which takes minutes
    # to analyze and is the same for all: `bare` asks, and the tests' program lends what `out/answers/` holds.
    # Before any run of that program on a fixture, the program's own cases below among them: on a checkout with no answer
    # kept, as CI's is, `staged:wrongstage` asks again there, and its case fails.
    step "the engine's components, asked of kama once for every fixture"
    answer="$TOOL/tests/fixtures/bare/out/kyoten/components/kyoten.json"
    must "kama pkg install bare" quiet "$KAMA" pkg install "$TOOL/tests/fixtures/bare/kama.json"
    must "kyoten generate bare" quiet "$tool_exe" generate "$TOOL/tests/fixtures/bare/kama.json" --kama "$KAMA"
    mkdir -p "$TOOL/tests/out/answers"
    if [ -f "$answer" ]; then cp "$answer" "$TOOL/tests/out/answers/kyoten.json"
    else echo "FAIL the engine's components: no answer kept at $answer"; failed=1; fi
    if runs engine; then toolProgramCases "$tool_tests" "$tool_exe" "$KAMA" "$TOOL/tests/fixtures"; fi
    # Each leg's parts run each of the program's groups once, and `engine` once (tools/gate-parts.txt), so a group it
    # gains is never left unrun.
    if partsCover "$PARTS" $("$tool_tests" --groups | tr -d '\r'); then
        echo "ok   parts: each leg's parts in $PARTS run each of the tool's tests' groups once, and engine once"
    else
        failed=1
    fi
    # Each fixture's cases their own process, several at once (toolUnits, above); CI's step times say what each costs.
    toolUnits "$OUT" "$TOOL/tests/fixtures" "$tool_tests" "$tool_exe" "$KAMA" "$TOOL/tests/fixtures" \
        ${web[@]+"${web[@]}"} --templates "$TEMPLATES" --examples "$GAMES"
    # fps, where kyoten-example-fps is cloned: played natively, debug and release, and in each browser named,
    # debug and release, so a leg skipped by accident fails.
    if runs example && [ -f "$GAMES/fps/kama.json" ]; then
        held="$(grep -c "^ok   fps: natively, .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
        if [ "$held" = 2 ]; then
            echo "ok   fps natively: played, debug and release"
        else
            echo "FAIL fps natively: $held legs played, want 2, debug and release"
            failed=1
        fi
        if [ "$browsed" -gt 0 ]; then
            held="$(grep -c "^ok   fps: in .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
            if [ "$held" = "$((browsed * 2))" ]; then
                echo "ok   fps in a browser: $held frames held, debug and release in each browser named"
            else
                echo "FAIL fps in a browser: $held frames held, where $browsed named, debug and release, want $((browsed * 2))"
                failed=1
            fi
        fi
    fi
    # The hello cube, templates/hello-cube: its frame held natively, debug and release, and in each browser named,
    # debug and release, so a leg skipped by accident fails, as a template that is not there does.
    if runs template; then
        held="$(grep -c "^ok   the hello cube: natively, .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
        if [ "$held" = 2 ]; then
            echo "ok   the hello cube natively: $held frames held, debug and release"
        else
            echo "FAIL the hello cube natively: $held frames held, want 2, debug and release"
            failed=1
        fi
        if [ "$browsed" -gt 0 ]; then
            held="$(grep -c "^ok   the hello cube: in .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
            if [ "$held" = "$((browsed * 2))" ]; then
                echo "ok   the hello cube in a browser: $held frames held, debug and release in each browser named"
            else
                echo "FAIL the hello cube in a browser: $held frames held, where $browsed named, debug and release, want $((browsed * 2))"
                failed=1
            fi
        fi
    fi
    if runs browser && [ "$browsed" -gt 0 ]; then
        held="$(grep -c "^ok   spin: in .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
        if [ "$held" = "$((browsed * 2))" ]; then
            echo "ok   spin in a browser: $held frames held, debug and release in each browser named"
        else
            echo "FAIL spin in a browser: $held frames held, where $browsed named, debug and release, want $((browsed * 2))"
            failed=1
        fi
        # The bare world's frame, a world with nothing placed, on the page beside spin's (the sixty-third session).
        held="$(grep -c "^ok   bare: in .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
        if [ "$held" = "$((browsed * 2))" ]; then
            echo "ok   bare in a browser: $held frames held, debug and release in each browser named"
        else
            echo "FAIL bare in a browser: $held frames held, where $browsed named, debug and release, want $((browsed * 2))"
            failed=1
        fi
        # filed's files fetched on the page from the tool's asset host (content-delivery-tool.md § Decided, 2026-12-20,
        # questions 24 to 26), each leg's run saying where they were served.
        held="$(grep -c "^ok   filed: in .*: the tool says where it serves them" "$OUT/tool-tests.log" || true)"
        if [ "$held" = "$((browsed * 2))" ]; then
            echo "ok   filed in a browser: $held runs fetched its files, debug and release in each browser named"
        else
            echo "FAIL filed in a browser: $held runs fetched its files, where $browsed named, debug and release, want $((browsed * 2))"
            failed=1
        fi
        # meshed's two models drawn on the page, the .gltf's buffer and image each fetched on its own
        # (content-delivery-tool.md § Decided, 2026-12-26, question 50).
        held="$(grep -c "^ok   meshed: in .*: the frame written is a PNG" "$OUT/tool-tests.log" || true)"
        if [ "$held" = "$((browsed * 2))" ]; then
            echo "ok   meshed in a browser: $held frames held, debug and release in each browser named"
        else
            echo "FAIL meshed in a browser: $held frames held, where $browsed named, debug and release, want $((browsed * 2))"
            failed=1
        fi
        # sounding heard on the page as the browser hears it, on the audio program the tool builds (audio.md § Decided,
        # 2026-12-29).
        held="$(grep -c "^ok   sounding: in .*: the page's sound output plays a source" "$OUT/tool-tests.log" || true)"
        if [ "$held" = "$((browsed * 2))" ]; then
            echo "ok   sounding in a browser: $held runs heard, debug and release in each browser named"
        else
            echo "FAIL sounding in a browser: $held runs heard, where $browsed named, debug and release, want $((browsed * 2))"
            failed=1
        fi
    fi
    if runs spin && [ "$wasm" = 1 ]; then
        # The engine's JS keeps the names the browser reads through Closure, held to the build a game ships.
        must "spin's release build keeps engine/js/frame.js's names" \
            node tools/closure-names.mjs engine/js/frame.js "$TOOL/tests/fixtures/spin/out/web-release/spin.js"
    fi
    if runs content && [ "$wasm" = 1 ]; then
        # The page's fetch, held to filed's release build, since a game that names no file links none of it.
        must "filed's release build keeps engine/js/files.js's names" \
            node tools/closure-names.mjs engine/js/files.js "$TOOL/tests/fixtures/filed/out/web-release/filed.js"
        # And the page's audio program made a URL, held to sounding's, since a game that names no sound links none of it.
        must "sounding's release build keeps engine/js/audio.js's names" \
            node tools/closure-names.mjs engine/js/audio.js "$TOOL/tests/fixtures/sounding/out/web-release/sounding.js"
    fi
fi

if runs engine; then
    # The examples' ratchets (the first slice's step 10; KYR-13, a size ratchet per example; KYR-14, the hello cube's
    # lines): tools/web-size.mjs, from @kama/graphics, held to the crafted records @kama/graphics holds it to, and
    # tools/game-lines.mjs to its own. A record is held to its last entry: a measurement above it fails, saying by how
    # much, and one below it passes, saying to lower it.
    step "the examples' ratchets hold a measurement to its record (tools/web-size.mjs, tools/game-lines.mjs, crafted)"
    if ! command -v node >/dev/null 2>&1; then
        echo "skip no node on PATH"
    else
        RATCHETS="$OUT/ratchets"
        rm -rf "$RATCHETS"
        # A case: its name, what it must say, what it said, and the folder its paths are written relative to, as <dir>.
        ratchetCase() {
            local name="$1" want="$2" got="$3" dir="${4:-}"
            [ -z "$dir" ] || got="${got//$dir\//<dir>/}"
            if [ "$got" = "$want" ]; then
                echo "ok   $name"
            else
                echo "FAIL $name: said '$got', where '$want'"
                failed=1
            fi
        }
        # web-size: one case is its name, what `check` must say and its status, the record ('-' for none), and the
        # measurement, wasm and JS, and for a game that sounds its audio program, in bytes of brotli, on emcc 6.0.13.
        sizeCases=0
        sizeCase() {
            local name="$1" want="$2" dir="$RATCHETS/size/$((++sizeCases))"
            mkdir -p "$dir"
            [ "$3" = - ] || printf '%s' "$3" > "$dir/record.json"
            ratchetCase "web-size: $name" "$want" \
                "$(node tools/web-size.mjs check "$dir/record.json" "$4" "$5" 6.0.13 ${6+"$6"} 2>&1; echo "exit $?")" "$dir"
        }
        entry() {
            printf '{"date":"2026-11-20","kama":"0.9.978","emcc":"%s","wasm":%s,"js":%s,"code":%s,"why":"%s"}' \
                "${5:-6.0.13}" "$1" "$2" "$3" "$4"
        }
        one="{\"measures\":\"a build\",\"history\":[$(entry 100 50 150 'the first measurement')]}"
        lower='lower the record (tools/update-web-size.sh <game> "<why>")'
        raise='raising the record takes a written reason (tools/update-web-size.sh <game> "<why>")'
        sizeCase "a build its record's size passes" \
            $'ok   150 B of web code (wasm 100 B, JS 50 B) on emcc 6.0.13, as its record says\nexit 0' "$one" 100 50
        sizeCase "a build a byte over its record fails, saying by how much" \
            "FAIL 151 B of web code (wasm 101 B, JS 50 B) on emcc 6.0.13, 1 B over its record's 150 B: $raise"$'\nexit 1' \
            "$one" 101 50
        sizeCase "a build under its record passes, saying to lower the record" \
            "ok   140 B of web code (wasm 100 B, JS 40 B) on emcc 6.0.13, 10 B under its record's 150 B: $lower"$'\nexit 0' \
            "$one" 100 40
        sizeCase "the record is its last entry, not its largest" \
            "FAIL 160 B of web code (wasm 100 B, JS 60 B) on emcc 6.0.13, 10 B over its record's 150 B: $raise"$'\nexit 1' \
            "{\"measures\":\"a build\",\"history\":[$(entry 150 50 200 'before'),$(entry 100 50 150 'smaller')]}" 100 60
        sizeCase "the record is the last entry for the build's own emcc, not another's" \
            $'ok   150 B of web code (wasm 100 B, JS 50 B) on emcc 6.0.13, as its record says\nexit 0' \
            "{\"measures\":\"a build\",\"history\":[$(entry 100 50 150 'here'),$(entry 90 40 130 'another machine' 7.0.0)]}" 100 50
        sizeCase "a record with no entry for the build's emcc fails" \
            $'FAIL the record at <dir>/record.json has no entry for emcc 6.0.13 (it has 7.0.0): write one with tools/update-web-size.sh <game> "<why>"\nexit 1' \
            "{\"measures\":\"a build\",\"history\":[$(entry 100 50 150 'another machine' 7.0.0)]}" 100 50
        sizeCase "a record with no entry at all fails" \
            $'FAIL the record at <dir>/record.json has no entry for emcc 6.0.13 (it has none): write one with tools/update-web-size.sh <game> "<why>"\nexit 1' \
            '{"measures":"a build","history":[]}' 100 50
        sizeCase "no record fails" \
            $'FAIL no record at <dir>/record.json: write one with tools/update-web-size.sh <game> "<why>"\nexit 1' - 100 50
        sizeCase "a record that is not JSON fails" $'FAIL the record at <dir>/record.json is not JSON\nexit 1' '{"history": [' 100 50
        sizeCase "a record whose entry gives no reason fails" \
            $'FAIL the record\'s last entry for emcc 6.0.13, of 2026-11-20, gives no reason\nexit 1' \
            "{\"measures\":\"a build\",\"history\":[$(entry 100 50 150 '')]}" 100 50
        sizeCase "a record whose code is not its wasm plus its JS fails" \
            $'FAIL the record\'s last entry for emcc 6.0.13, of 2026-11-20, says 151 B of code, where its wasm and JS are 150 B\nexit 1' \
            "{\"measures\":\"a build\",\"history\":[$(entry 100 50 151 'off by one')]}" 100 50
        sizeCase "a measurement with a part of nothing fails" \
            $'FAIL a part of the build measured nothing: wasm 100 B, JS 0 B\nexit 1' "$one" 100 0
        sizeCase "a measurement that is not two byte counts fails" \
            $'FAIL the measurement is not two byte counts: \'abc\' and \'50\'\nexit 1' "$one" abc 50
        sounds='{"measures":"a build","history":[{"date":"2026-12-29","kama":"0.9.1232","emcc":"6.0.13","wasm":100,"js":50,"audio":30,"code":180,"why":"it sounds"}]}'
        sizeCase "the audio program of a game that sounds is counted" \
            $'ok   180 B of web code (wasm 100 B, JS 50 B, audio program 30 B) on emcc 6.0.13, as its record says\nexit 0' "$sounds" 100 50 30
        sizeCase "an audio program a byte larger fails, as any of its code does" \
            "FAIL 181 B of web code (wasm 100 B, JS 50 B, audio program 31 B) on emcc 6.0.13, 1 B over its record's 180 B: $raise"$'\nexit 1' "$sounds" 100 50 31
        sizeCase "a game that begins to sound is over a record made before it did" \
            "FAIL 180 B of web code (wasm 100 B, JS 50 B, audio program 30 B) on emcc 6.0.13, 30 B over its record's 150 B: $raise"$'\nexit 1' "$one" 100 50 30
        sizeCase "a record whose code leaves its audio program out fails" \
            $'FAIL the record\'s last entry for emcc 6.0.13, of 2026-12-29, says 150 B of code, where its wasm, JS and audio program are 180 B\nexit 1' \
            "${sounds/180/150}" 100 50 30
        sizeCase "a game whose record counts its audio program, and whose build has none, fails" \
            "FAIL the record's last entry for emcc 6.0.13, of 2026-12-29, counts a page's audio program, and this build has none: it is not built, or the game sounds no more, which takes a record of its own (tools/update-web-size.sh <game> \"<why>\")"$'\nexit 1' "$sounds" 100 50
        sizeCase "an audio program of nothing fails" $'FAIL a part of the build measured nothing: its audio program 0 B\nexit 1' "$sounds" 100 50 0
        sizeCase "an audio program that is no byte count fails" $'FAIL the audio program\'s measurement is not a byte count: \'x\'\nexit 1' "$sounds" 100 50 x
        # `record` writes the record: with a reason, an entry the check then holds; with none, nothing.
        dir="$RATCHETS/size/record"
        mkdir -p "$dir"
        ratchetCase "web-size: a record with no reason is refused" $'FAIL a record takes a written reason\nexit 1' \
            "$(node tools/web-size.mjs record "$dir/record.json" 100 50 0.9.978 6.0.13 '' 2>&1; echo "exit $?")"
        ratchetCase "web-size: a record refused writes nothing" "absent" "$([ -e "$dir/record.json" ] && echo present || echo absent)"
        node tools/web-size.mjs record "$dir/record.json" 100 50 0.9.978 6.0.13 'the first measurement' > /dev/null 2>&1 || true
        node tools/web-size.mjs record "$dir/record.json" 90 50 0.9.978 6.0.13 'smaller' > /dev/null 2>&1 || true
        node tools/web-size.mjs record "$dir/record.json" 95 45 0.9.978 7.0.0 'another machine' > /dev/null 2>&1 || true
        ratchetCase "web-size: a record with a reason is appended as the last entry for its emcc, which the check then holds" \
            $'ok   140 B of web code (wasm 90 B, JS 50 B) on emcc 6.0.13, as its record says\nexit 0' \
            "$(node tools/web-size.mjs check "$dir/record.json" 90 50 6.0.13 2>&1; echo "exit $?")"
        ratchetCase "web-size: each record is kept, in order, with its emcc and reason" \
            "6.0.13:150:the first measurement,6.0.13:140:smaller,7.0.0:140:another machine" \
            "$(node -e 'const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); console.log(r.history.map(e => e.emcc + ":" + e.code + ":" + e.why).join(","))' "$dir/record.json" 2>&1 || true)"
        ratchetCase "web-size: a record that changes nothing is refused" \
            $'FAIL the record already says 140 B (wasm 90 B, JS 50 B) for emcc 6.0.13\nexit 1' \
            "$(node tools/web-size.mjs record "$dir/record.json" 90 50 0.9.978 6.0.13 'again' 2>&1; echo "exit $?")"

        node tools/web-size.mjs record "$dir/record.json" 90 50 0.9.978 6.0.13 'it sounds' 30 > /dev/null 2>&1 || true
        ratchetCase "web-size: a game that sounds is recorded with its audio program, which the check then holds" \
            $'ok   170 B of web code (wasm 90 B, JS 50 B, audio program 30 B) on emcc 6.0.13, as its record says\nexit 0' \
            "$(node tools/web-size.mjs check "$dir/record.json" 90 50 6.0.13 30 2>&1; echo "exit $?")"
        printf 'wasm' > "$dir/a.wasm"; printf 'js' > "$dir/a.js"; printf 'audio' > "$dir/w.js"
        ratchetCase "web-size: each file is measured, an audio program only where there is one" "2 3" \
            "$(node tools/web-size.mjs measure "$dir/a.wasm" "$dir/a.js" | wc -w | tr -d ' ') $(node tools/web-size.mjs measure "$dir/a.wasm" "$dir/a.js" "$dir/w.js" | wc -w | tr -d ' ')"

        # game-lines: a crafted game, whose own files are two kama files and three records, beside what is not counted: a
        # generated file of each kind, the manifest, and an asset under content/.
        game="$RATCHETS/game"
        mkdir -p "$game/src/cube" "$game/src/generated" "$game/content/scenes/a"
        printf '{ "name": "g" }\n' > "$game/kama.json"
        printf 'import { run };\n\nfn uint8 main() { return run(); }\n' > "$game/src/app.kama"
        printf '// a comment is a line\n  \nfn void f() { }\n\t\nfn void g() { }' > "$game/src/cube/cube.kama"
        printf '{ "processors": {} }\n' > "$game/src/cube/cube.records.json"
        printf '{ "prefabs": {},\n\n  "bindings": {} }\n' > "$game/content/cube.records.json"
        printf '{ "place": {} }\n' > "$game/content/scenes/a/zone.0.0.records.json"
        printf 'fn void x() { }\nfn void y() { }\n' > "$game/src/generated/actions.kama"
        printf 'fn void z() { }\n' > "$game/src/g.generated.kama"
        printf 'not a record\nat all\n' > "$game/content/notes.txt"
        files='content/cube.records.json 2, content/scenes/a/zone.0.0.records.json 1, src/app.kama 2, src/cube/cube.kama 3, src/cube/cube.records.json 1'
        ratchetCase "game-lines: a game's own lines are every non-blank line of its kama and its records, a comment's and a last line with no line feed too, and nothing generated, the manifest or an asset" \
            $'9\ncontent/cube.records.json 2\ncontent/scenes/a/zone.0.0.records.json 1\nsrc/app.kama 2\nsrc/cube/cube.kama 3\nsrc/cube/cube.records.json 1\nexit 0' \
            "$(node tools/game-lines.mjs count "$game" 2>&1; echo "exit $?")"
        linesCase() {
            local name="$1" want="$2" record="$3" dir="$RATCHETS/lines/$((++linesCases))"
            mkdir -p "$dir"
            [ "$record" = - ] || printf '%s' "$record" > "$dir/record.json"
            ratchetCase "game-lines: $name" "$want" \
                "$(node tools/game-lines.mjs check "$dir/record.json" "$game" 2>&1; echo "exit $?")" "$dir"
        }
        linesCases=0
        lentry() { printf '{"date":"2026-12-04","lines":%s,"why":"%s"}' "$1" "$2"; }
        lraise='raising the record takes a written reason (tools/update-lines.sh <game> "<why>")'
        llower='lower the record (tools/update-lines.sh <game> "<why>")'
        linesCase "a game its record's count passes" "ok   9 lines ($files), as its record says"$'\nexit 0' \
            "{\"history\":[$(lentry 9 first)]}"
        linesCase "a game a line over its record fails, saying by how much" \
            "FAIL 9 lines ($files), 1 over its record's 8: $lraise"$'\nexit 1' "{\"history\":[$(lentry 8 first)]}"
        linesCase "a game under its record passes, saying to lower the record" \
            "ok   9 lines ($files), 1 under its record's 10: $llower"$'\nexit 0' "{\"history\":[$(lentry 10 first)]}"
        linesCase "the record is its last entry, not its largest" \
            "FAIL 9 lines ($files), 1 over its record's 8: $lraise"$'\nexit 1' \
            "{\"history\":[$(lentry 12 before),$(lentry 8 smaller)]}"
        linesCase "no record fails" \
            $'FAIL no record at <dir>/record.json: write one with tools/update-lines.sh <game> "<why>"\nexit 1' -
        linesCase "a record with no entry fails" \
            $'FAIL the record at <dir>/record.json has no entry: write one with tools/update-lines.sh <game> "<why>"\nexit 1' \
            '{"history":[]}'
        linesCase "a record that is not JSON fails" $'FAIL the record at <dir>/record.json is not JSON\nexit 1' '{"history": ['
        linesCase "a record whose entry gives no reason fails" \
            $'FAIL the record\'s last entry, of 2026-12-04, gives no reason\nexit 1' "{\"history\":[$(lentry 9 '')]}"
        linesCase "a record whose entry gives no count fails" \
            $'FAIL the record\'s last entry, of 2026-12-04, does not give its lines as a count\nexit 1' \
            '{"history":[{"date":"2026-12-04","lines":"9","why":"a string"}]}'
        dir="$RATCHETS/lines/record"
        mkdir -p "$dir"
        ratchetCase "game-lines: a record with no reason is refused" $'FAIL a record takes a written reason\nexit 1' \
            "$(node tools/game-lines.mjs record "$dir/record.json" "$game" '' 2>&1; echo "exit $?")"
        ratchetCase "game-lines: a record refused writes nothing" "absent" "$([ -e "$dir/record.json" ] && echo present || echo absent)"
        ratchetCase "game-lines: a record with a reason is written, and the check then holds it" \
            "ok   9 lines ($files), as its record says"$'\nexit 0' \
            "$(node tools/game-lines.mjs record "$dir/record.json" "$game" 'the first count' > /dev/null 2>&1
               node tools/game-lines.mjs check "$dir/record.json" "$game" 2>&1; echo "exit $?")"
        ratchetCase "game-lines: a record that changes nothing is refused" \
            "FAIL the record already says 9 lines ($files)"$'\nexit 1' \
            "$(node tools/game-lines.mjs record "$dir/record.json" "$game" 'again' 2>&1; echo "exit $?")"
        printf 'fn void h() { }\n' >> "$game/src/app.kama"
        ratchetCase "game-lines: a line added is a new count, which a record with a reason keeps after the first" \
            "9:the first count,10:a line added"$'\nexit 0' \
            "$(node tools/game-lines.mjs record "$dir/record.json" "$game" 'a line added' > /dev/null 2>&1
               node -e 'const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); console.log(r.history.map(e => e.lines + ":" + e.why).join(","))' "$dir/record.json" 2>&1; echo "exit $?")"
    fi

    # A game's two ratchets (the first slice's step 10, KYR-14): its own lines held to its lines.json, and its web code,
    # built through the kyoten tool at --release as a player gets it, to its web-size.json, Closure held to have run over
    # it and its JS to name its data file alone, whatever folder it was built in.
    heldGame() {
        local game="$1" name js wasmBytes jsBytes audioBytes
        name="$(basename "$game")"
        must "$game's lines against its lines.json" node tools/game-lines.mjs check "$game/lines.json" "$game"
        if [ "$wasm" != 1 ]; then
            echo "skip $game's web code: no emcc or node on PATH"
            return
        fi
        KYOTEN="$tool_exe"
        js="$OUT/games/$name/web-release/$name.js"
        if buildExampleWeb "$game" "$js" "$OUT/games/$name-web-release.log"; then
            closured "$js" "$game, wasm, release"
            if dataNamedAlone "$js"; then
                echo "ok   $game, wasm, release: its JS names its data file alone, not the folder it was built in"
            else
                echo "FAIL $game, wasm, release: its JS names its data file by a folder ($(grep -o 'datafile_[^"]*' "$js" | head -1)), so it ships that folder and measures differently wherever it is built"
                failed=1
            fi
            read -r wasmBytes jsBytes audioBytes <<< "$(measureExampleWeb "$js" "$game")"
            must "$game's web code against its web-size.json" \
                node tools/web-size.mjs check "$game/web-size.json" "$wasmBytes" "$jsBytes" "$(emccVersion)" ${audioBytes:+"$audioBytes"}
        else
            echo "FAIL $game, wasm, release did not build through the tool: its log is $OUT/games/$name-web-release.log"
            failed=1
        fi
    }

    # The hello cube (the first slice's step 10, KYR-14; examples.md § Decided, 2026-12-07): a test project in this
    # repository, so never skipped. Built through the tool, checked and drawn natively and in each browser by the tool's
    # tests above (template_tests.kama); here its two ratchets.
    step "$TEMPLATES/hello-cube"
    if [ -f "$TEMPLATES/hello-cube/kama.json" ]; then
        must "kama pkg install $TEMPLATES/hello-cube/kama.json" quiet "$KAMA" pkg install "$TEMPLATES/hello-cube/kama.json"
        heldGame "$TEMPLATES/hello-cube"
    else
        echo "FAIL $TEMPLATES/hello-cube is not there: it is this repository's own, and the gate never skips it"
        failed=1
    fi

    # The example games, each its own repository, cloned or skipped. fps is the FPS demo (the first slice's step 12),
    # checked, built and played by script by the tool's tests above (example_tests.kama); here held to its own two records.
    for game in fps vr; do
        step "$GAMES/$game"
        if [ ! -f "$GAMES/$game/kama.json" ]; then
            echo "skip $GAMES/$game is not cloned (it is its own repository, kyoten-example-$game)"
            continue
        fi
        must "kama pkg install $GAMES/$game/kama.json" quiet "$KAMA" pkg install "$GAMES/$game/kama.json"
        if [ "$game" = vr ]; then
            must "kama check $GAMES/$game/kama.json" "$KAMA" check "$GAMES/$game/kama.json"
            continue
        fi
        heldGame "$GAMES/fps"
    done
    engineSpans=$((engineSpans + 1))
else
    echo "skip the ratchets, the hello cube's records and the example games: part $gatePart runs $gateRuns"
fi
step "the gate's end"
# The part that runs `engine` ran the engine's half and the steps after the tool's tests, and no other part ran either
# (tools/gate-parts.txt), so neither is ever skipped by the part's switch, nor run twice.
if runs engine && [ "$engineSpans" != 2 ]; then
    echo "FAIL parts: ${gatePart:-the whole gate} runs engine, and $engineSpans of its two spans ran"
    failed=1
elif ! runs engine && [ "$engineSpans" != 0 ]; then
    echo "FAIL parts: $gatePart does not run engine, and $engineSpans of its two spans ran"
    failed=1
fi
if [ "$failed" = 0 ]; then echo "test: all passed"; else echo "test: FAILED" >&2; fi
exit "$failed"
