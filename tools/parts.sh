# tools/parts.sh — the gate dealt to CI's jobs (web-and-native.md § Decided, 2026-12-13), sourced by tools/test.sh.
#
# tools/gate-parts.txt names, a line a job, `<leg> <n> <what it runs…>`: the kyoten tool's tests' groups, and `engine`,
# the engine's half and the gate's steps after the tool's tests. A line may end in a carriage return, and `#` starts a
# comment line. Each function says what is wrong on stdout, and fails; written in awk and POSIX shell, for every bash a
# runner has (macOS's /bin/bash is 3.2).

# `partList <list> <leg>/<n>`: what that part runs, on one line, in the list's order. Refused: a part not written
# `<leg>/<n>`, one the list does not have or has twice, and one that runs nothing.
partList() {
    local list="$1" part="$2"
    case "$part" in
        */*) ;;
        *) echo "parts: KYOTEN_GATE_PART is '$part', where <leg>/<n>, as $list names them"; return 1 ;;
    esac
    awk -v leg="${part%/*}" -v n="${part#*/}" -v part="$part" -v list="$list" '
        { sub(/\r$/, "") }
        /^[[:space:]]*(#|$)/ { next }
        $1 == leg && $2 == n {
            found++
            runs = ""
            for (i = 3; i <= NF; i++) runs = runs (i > 3 ? " " : "") $i
        }
        END {
            if (found == 0) { print "parts: " list " has no part " part; exit 1 }
            if (found > 1) { print "parts: " list " names part " part " " found " times"; exit 1 }
            if (runs == "") { print "parts: " list "'"'"'s part " part " runs nothing"; exit 1 }
            print runs
        }' "$list"
}

# `partHas <what a part runs> <name>`: whether the part runs it, by whole name. An empty list is the whole gate, which
# runs everything.
partHas() {
    [ -z "$1" ] && return 0
    case " $1 " in *" $2 "*) return 0 ;; esac
    return 1
}

# `partsCover <list> <group>…`: on each leg the list names, its parts run each group once and `engine` once, and name
# nothing else; and no part is written twice. A FAIL line for each that does not, then a failure.
partsCover() {
    local list="$1"
    shift
    awk -v groups="$* engine" -v list="$list" '
        BEGIN { nw = split(groups, want, " "); for (i = 1; i <= nw; i++) known[want[i]] = 1 }
        { sub(/\r$/, "") }
        /^[[:space:]]*(#|$)/ { next }
        {
            leg = $1; part = leg "/" $2
            if (!(leg in legs)) { legs[leg] = 1; order[++nl] = leg }
            if (part in parts) { print "FAIL parts: " list " names part " part " twice"; bad = 1 }
            parts[part] = 1
            for (i = 3; i <= NF; i++) {
                if (!($i in known)) {
                    print "FAIL parts: " list "'"'"'s part " part " names " $i ", which is neither a group of the tool'"'"'s tests nor engine"
                    bad = 1
                    continue
                }
                k = leg SUBSEP $i
                count[k]++
                where[k] = where[k] (where[k] == "" ? "" : " and ") part
            }
        }
        END {
            if (nl == 0) { print "FAIL parts: " list " names no part"; exit 1 }
            for (l = 1; l <= nl; l++) for (i = 1; i <= nw; i++) {
                k = order[l] SUBSEP want[i]
                if (!(k in count)) { print "FAIL parts: on " order[l] ", no part runs " want[i]; bad = 1 }
                else if (count[k] > 1) { print "FAIL parts: on " order[l] ", " want[i] " runs in " where[k]; bad = 1 }
            }
            exit bad
        }' "$list"
}

# `partsMatrix <list> <workflow>`: the workflow's matrix runs one job for each part the list names, and none for a
# part it does not, each entry written `name: <leg>, part: <n>` as ci.yml's are. A FAIL line for each that differs,
# then a failure.
partsMatrix() {
    local list="$1" workflow="$2" named jobs p bad=0
    named="$(awk '{ sub(/\r$/, "") } /^[[:space:]]*(#|$)/ { next } { print $1 "/" $2 }' "$list" | sort -u)"
    jobs="$(tr -d '\r' < "$workflow" | grep -oE 'name: [A-Za-z0-9_.-]+, part: [0-9]+' \
        | sed -E 's|^name: ([^,]+), part: ([0-9]+)$|\1/\2|' | sort)"
    for p in $named; do
        if ! grep -qxF "$p" <<< "$jobs"; then
            echo "FAIL parts: $workflow runs no job for part $p, which $list names, so its groups never run on CI"
            bad=1
        fi
    done
    for p in $(uniq <<< "$jobs"); do
        if ! grep -qxF "$p" <<< "$named"; then
            echo "FAIL parts: $workflow runs a job for part $p, which $list does not name"
            bad=1
        elif [ "$(grep -cxF "$p" <<< "$jobs")" -gt 1 ]; then
            echo "FAIL parts: $workflow runs $(grep -cxF "$p" <<< "$jobs") jobs for part $p"
            bad=1
        fi
    done
    return "$bad"
}
