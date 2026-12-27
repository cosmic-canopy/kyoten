# tools/pool.sh — the kyoten tool's tests run several at once (KYR-13; web-and-native.md § Decided, 2026-12-09 question 7
# and 2026-12-27), sourced by tools/test.sh.
#
# A unit is one fixture's cases, `<group>:<fixture>`, its own process. Two units never run at once when both build or
# write one folder, and otherwise as many run as the machine has room for. Each unit's output goes to its own log, which
# is printed whole as the unit ends, so no two are ever mixed. Written for every bash a runner has (macOS's /bin/bash is
# 3.2, with no `wait -n` and no associative arrays). It waits by looking once a second for the file a unit leaves as it
# ends, and holds no pipe: a unit runs for minutes, and under msys2 a fifo that outlives its writers has hung a whole
# suite as it exits (kama's KR-382).

# `poolFolders <fixtures> <fixture>`: the folders a unit on that fixture may build or write, on one line: the fixture's
# own, then each fixture its kama.json depends on by path, and theirs, read from the manifests, so a fixture that gains a
# dependency needs nothing here.
poolFolders() {
    local root="$1" todo="$2" seen="" at deps
    while [ -n "$todo" ]; do
        at="${todo%% *}"
        if [ "$at" = "$todo" ]; then todo=""; else todo="${todo#* }"; fi
        case " $seen " in *" $at "*) continue ;; esac
        seen="$seen${seen:+ }$at"
        [ -f "$root/$at/kama.json" ] || continue
        deps="$(sed -nE 's|.*"path": *"\.\./([^/"]+)".*|\1|p' "$root/$at/kama.json" | tr '\n' ' ')"
        deps="${deps% }"
        [ -n "$deps" ] && todo="${todo:+$todo }$deps"
    done
    echo "$seen"
}

# `poolWidth <cores> <free MB>`: how many units run at once: one a core, and no more than memory holds at 2,200 MB each,
# kama's front end on a game taking up to about 1,100 (measured 2026-12-27) and the C compilers beside it as much again.
poolWidth() {
    local cores="$1" room=$(($2 / 2200))
    [ "$room" -lt "$cores" ] && cores="$room"
    [ "$cores" -lt 1 ] && cores=1
    echo "$cores"
}

# This machine's cores, and the memory it has free, in MB: what is available now, since other work may share a machine,
# and on macOS, whose free memory leaves out what it can take back, all of it.
poolCores() { nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1; }
poolFreeMB() {
    if [ -r /proc/meminfo ]; then
        awk '/^MemAvailable:/ { a = $2 } /^MemFree:/ { f = $2 } END { print int((a ? a : f) / 1024) }' /proc/meminfo
    else
        echo $(($(sysctl -n hw.memsize 2>/dev/null || echo 0) / 1048576))
    fi
}

# `poolRun <width> <log folder> <list> <run> <ended> <started>`: run each unit `list` names, a line each,
# `<unit> <folder>…`, starting them in its order, passing over one that shares a folder with a unit running. `<run>
# <unit>` is run in the background, its output in `<log folder>/<unit>.log`, the colon a `-`; as each ends, `<ended>
# <unit> <log> <status> <seconds>` is called here, one at a time, as `<started> <unit>` is when each starts: a unit is
# printed only when it ends, so one that never does is known by its start. A unit killed before it could leave its status
# ends with 137.
poolRun() {
    local width="$1" dir="$2" list="$3" run="$4" ended="$5" started="$6"
    local n=0 i j left running=0 unit folders f clash moved status log
    local units locks state pids began
    units=(); locks=(); state=(); pids=(); began=()
    while read -r unit folders; do
        [ -n "$unit" ] || continue
        units[n]="$unit"; locks[n]=" $folders "; state[n]=waiting; n=$((n + 1))
    done < "$list"
    left="$n"
    while [ "$left" -gt 0 ]; do
        moved=0
        i=0
        while [ "$i" -lt "$n" ]; do
            log="$dir/${units[i]//:/-}.log"
            if [ "${state[i]}" = running ]; then
                status=""
                if [ -f "$log.status" ]; then
                    status="$(cat "$log.status")"
                elif ! kill -0 "${pids[i]}" 2>/dev/null && [ ! -f "$log.status" ]; then
                    status=137
                fi
                if [ -n "$status" ]; then
                    wait "${pids[i]}" 2>/dev/null || true
                    rm -f "$log.status"
                    state[i]=ended; running=$((running - 1)); left=$((left - 1)); moved=1
                    "$ended" "${units[i]}" "$log" "$status" "$((SECONDS - began[i]))"
                fi
            fi
            i=$((i + 1))
        done
        i=0
        while [ "$i" -lt "$n" ] && [ "$running" -lt "$width" ]; do
            if [ "${state[i]}" = waiting ]; then
                clash=0
                j=0
                while [ "$j" -lt "$n" ]; do
                    if [ "${state[j]}" = running ]; then
                        for f in ${locks[i]}; do
                            case "${locks[j]}" in *" $f "*) clash=1 ;; esac
                        done
                    fi
                    j=$((j + 1))
                done
                if [ "$clash" = 0 ]; then
                    log="$dir/${units[i]//:/-}.log"
                    rm -f "$log" "$log.status"
                    { s=0; ("$run" "${units[i]}") > "$log" 2>&1 || s=$?; echo "$s" > "$log.partial"; mv "$log.partial" "$log.status"; } &
                    pids[i]=$!; began[i]=$SECONDS; state[i]=running; running=$((running + 1)); moved=1
                    "$started" "${units[i]}"
                fi
            fi
            i=$((i + 1))
        done
        [ "$moved" = 0 ] && sleep "${POOL_TICK:-1}"
    done
    return 0
}
