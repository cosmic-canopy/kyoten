#!/usr/bin/env bash
# tools/siblings.sh — the repositories kyoten builds beside, at the commits .siblings records (KYR-13;
# web-and-native.md § Decided, 2026-12-08). The engine names @kama/graphics, @kama/gpu, @kama/window and @kama/audio by
# version, and physics_jolt @kama/jolt, and every project the workspace lists builds on their checkouts through the
# workspace's overrides, kama_workspace.local.json, which `overrides` writes from the record (web-and-native.md § Decided,
# 2026-12-13). kama-gpu's third_party/ is where CI fetches wgpu-native and DXC. The example games are each their own
# repository. A checkout here is whatever was last checked out, so the record says which commit of each CI builds.
#
#   tools/siblings.sh check       # warn for each checkout not at the commit recorded, or holding changes; never fails
#   tools/siblings.sh checkout    # clone each at its commit where it belongs, from $KYOTEN_SIBLINGS_BASE (CI), each
#                                 # package overridden with the ones it names, beside it
#   tools/siblings.sh record      # write each checkout's commit into the record: each clean, and on a remote branch
#   tools/siblings.sh overrides   # write kama_workspace.local.json, each package checked out overridden with its checkout
#   tools/siblings.sh overridden  # fail, naming the fix, unless kama_workspace.local.json overrides each package so
#
# .siblings holds a line per repository, `<path> <repository> <commit>`: the path from kyoten's root, the repository
# under $KYOTEN_SIBLINGS_BASE (https://github.com by default, so `cosmic-canopy/kama-gpu`), and the full commit. `#`
# starts a comment. $KYOTEN_SIBLINGS_ROOT names another root, for the gate's own cases.
set -euo pipefail

ROOT="${KYOTEN_SIBLINGS_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
RECORD="$ROOT/.siblings"
BASE="${KYOTEN_SIBLINGS_BASE:-https://github.com}"
[ -f "$RECORD" ] || { echo "siblings: no record at $RECORD" >&2; exit 1; }

# The record's entries, one `<path> <repository> <commit>` a line, comments and blank lines left out.
entries() { grep -v '^[[:space:]]*\(#\|$\)' "$RECORD"; }

short() { printf '%s' "${1:0:12}"; }

check() {
    local path repo commit at
    while read -r path repo commit; do
        if ! git -C "$ROOT/$path" rev-parse --git-dir > /dev/null 2>&1; then
            echo "note: $path is not checked out here" >&2
            continue
        fi
        at="$(git -C "$ROOT/$path" rev-parse HEAD)"
        if [ "$at" != "$commit" ]; then
            echo "warning: $path is at $(short "$at"), where .siblings records $(short "$commit"): CI builds the commit recorded" >&2
        elif [ -n "$(git -C "$ROOT/$path" status --porcelain)" ]; then
            echo "warning: $path holds changes not committed, which CI builds without" >&2
        fi
    done < <(entries)
}

checkout() {
    local path repo commit dest url
    while read -r path repo commit; do
        dest="$ROOT/$path"
        if [ -e "$dest" ]; then
            echo "siblings: $path is already there: checkout makes each where nothing is" >&2
            exit 1
        fi
        url="$BASE/$repo.git"
        git init -q "$dest"
        git -C "$dest" fetch -q --depth 1 "$url" "$commit"
        git -C "$dest" checkout -q --detach FETCH_HEAD
        echo "siblings: $path at $(short "$commit"), from $url"
    done < <(entries)
    besides
}

# Each package just checked out builds on the ones it names that were too, through a kama.local.json of its own, which each
# of them ignores in git. kama reads the workspace's overrides for the projects inside the workspace's folder and not for
# one beside it (KY-112), so @kama/gpu would look in the registry for a @kama/window not published yet. Only `checkout`
# writes them, where nothing was: on a machine, what a package's own folder builds on is for whoever works there.
besides() {
    local list name path other at over said
    list="$(packages)"
    while read -r name path; do
        over="" said=""
        while read -r other at; do
            [ "$other" != "$name" ] && [ "$(dirname "$at")" = "$(dirname "$path")" ] || continue
            grep -Fq "\"$other\"" "$ROOT/$path/kama.json" || continue
            over="$over${over:+, }\"$other\": { \"path\": \"../$(basename "$at")\" }"
            said="$said${said:+ and }$other"
        done <<< "$list"
        [ -n "$over" ] || continue
        printf '{ "overrides": { %s } }\n' "$over" > "$ROOT/$path/kama.local.json"
        echo "siblings: $path builds on $said beside it"
    done <<< "$list"
}

# Each checkout's commit, written in place of the one recorded: only a clean checkout whose commit a remote branch
# holds, since CI fetches it from there. Nothing is written unless every checkout qualifies.
record() {
    local path repo commit at lines=() line
    while read -r path repo commit; do
        if ! git -C "$ROOT/$path" rev-parse --git-dir > /dev/null 2>&1; then
            echo "siblings: $path is not checked out here: its commit is kept" >&2
            lines+=("$path $repo $commit")
            continue
        fi
        if [ -n "$(git -C "$ROOT/$path" status --porcelain)" ]; then
            echo "siblings: $path holds changes not committed: commit and push them first" >&2
            exit 1
        fi
        at="$(git -C "$ROOT/$path" rev-parse HEAD)"
        if [ -z "$(git -C "$ROOT/$path" branch -r --contains "$at" 2>/dev/null)" ]; then
            echo "siblings: $path is at $(short "$at"), which no remote branch holds: push it first" >&2
            exit 1
        fi
        [ "$at" = "$commit" ] || echo "siblings: $path $repo $(short "$at")"
        lines+=("$path $repo $at")
    done < <(entries)
    local tmp="$RECORD.tmp" i=0
    : > "$tmp"
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            ''|'#'*|[[:space:]]*) printf '%s\n' "$line" >> "$tmp" ;;
            *) printf '%s\n' "${lines[$i]}" >> "$tmp"; i=$((i + 1)) ;;
        esac
    done < "$RECORD"
    mv "$tmp" "$RECORD"
}

# The workspace's overrides, beside kama_workspace.json: never committed and never locked, so CI writes them after
# `checkout`, and each machine once. kama reads them for every project the workspace lists (KR-517).
LOCAL="$ROOT/kama_workspace.local.json"

# Each package the record names and this machine has checked out, a line `<name> <path>`: an entry whose checkout's
# kama.json is a library's, by the name kama knows it by. An example game is a program, and is never overridden.
packages() {
    local path repo commit manifest name
    while read -r path repo commit; do
        if [ ! -d "$ROOT/$path" ]; then
            echo "note: $path is not checked out here" >&2
            continue
        fi
        manifest="$ROOT/$path/kama.json"
        [ -f "$manifest" ] || continue
        grep -Eq '"kind"[[:space:]]*:[[:space:]]*"library"' "$manifest" || continue
        name="$(grep -Eo -m1 '"name"[[:space:]]*:[[:space:]]*"[^"]+"' "$manifest" | sed -E 's/.*"([^"]+)"$/\1/')"
        [ -n "$name" ] && printf '%s %s\n' "$name" "$path"
    done < <(entries)
}

# Whether the workspace's overrides send `name` to `path`, however the file is spaced or laid over lines; whatever else
# it overrides is the machine's own.
# `literal` writes a name or a path so ERE reads each byte as itself: a letter or a digit as it is, a backslash and a
# caret escaped, and every other byte in brackets, which every grep reads alike. A backslash before a byte ERE does not
# treat as special, `\/`, is one grep 3.8 and on warns of, and `+`, `?`, `(` and `|` left bare are ERE's own.
literal() { printf '%s' "$1" | LC_ALL=C sed -e 's/[^[:alnum:]\\^]/[&]/g' -e 's/[\\^]/\\&/g'; }
sends() {
    tr -d '\r\n' < "$LOCAL" |
        LC_ALL=C grep -Eq "\"$(literal "$1")\"[[:space:]]*:[[:space:]]*\{[[:space:]]*\"path\"[[:space:]]*:[[:space:]]*\"$(literal "$2")\""
}

overrides() {
    local list name path first=1 missing=0
    list="$(packages)"
    if [ -z "$list" ]; then
        echo "siblings: no package .siblings records is checked out here, so there is nothing to override"
        return 0
    fi
    if [ -f "$LOCAL" ]; then
        while read -r name path; do
            sends "$name" "$path" && continue
            echo "siblings: kama_workspace.local.json is already there and does not override $name with $path: add it, or remove the file to have it written" >&2
            missing=1
        done <<< "$list"
        [ "$missing" = 0 ] || exit 1
        return 0
    fi
    {
        printf '{\n  "overrides": {\n'
        while read -r name path; do
            [ "$first" = 1 ] || printf ',\n'
            first=0
            printf '    "%s": { "path": "%s" }' "$name" "$path"
        done <<< "$list"
        printf '\n  }\n}\n'
    } > "$LOCAL.tmp"
    mv "$LOCAL.tmp" "$LOCAL"
    while read -r name path; do
        echo "siblings: kama_workspace.local.json overrides $name with $path"
    done <<< "$list"
}

overridden() {
    local list name path missing=0
    list="$(packages)"
    [ -n "$list" ] || return 0
    if [ ! -f "$LOCAL" ]; then
        echo "siblings: no kama_workspace.local.json, so every project the workspace lists builds on the registry's copy of each package: write it with tools/siblings.sh overrides" >&2
        exit 1
    fi
    while read -r name path; do
        sends "$name" "$path" && continue
        echo "siblings: kama_workspace.local.json does not override $name with $path: add it, or remove the file and write it with tools/siblings.sh overrides" >&2
        missing=1
    done <<< "$list"
    [ "$missing" = 0 ] || exit 1
}

case "${1:-}" in
    check) check ;;
    checkout) checkout ;;
    record) record ;;
    overrides) overrides ;;
    overridden) overridden ;;
    *) echo "usage: tools/siblings.sh check | checkout | record | overrides | overridden" >&2; exit 2 ;;
esac
