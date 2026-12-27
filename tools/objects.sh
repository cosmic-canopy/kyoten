#!/usr/bin/env bash
# tools/objects.sh: the packages' C objects, kept from one run of CI to the next (web-and-native.md § Decided, 2026-12-27).
#
#   tools/objects.sh keep <archive>       every one a debug build under this folder left, in one tar file
#   tools/objects.sh restore <archive>    put back where each was; an archive that is not there restores none
#
# More than half of a game's objects are its packages' vendored C (SDL 3, GLFW), the same on every push, and each game
# here compiles its own, since kama keeps a build's objects beside its output (KY-101, whose fix retires this). Only
# those are kept, `csrc__*`, each with the stamp and the list of files kama judges it by: kama takes an object again only
# where the command, the compiler and the content of each file it read are what the stamp says, so one kept from
# another commit is compiled again and never linked wrong. What a stamp leaves out is the system's own headers, so CI
# keeps an archive for each version of a runner's image.
set -euo pipefail

usage() { echo "usage: tools/objects.sh keep|restore <archive>" >&2; exit 2; }
[ $# = 2 ] || usage
case "$1" in
    keep)
        # No link is followed: a project's .kama/deps links to the packages it depends on.
        find . -type f -path '*/.kama-cache/*' -name 'csrc__*' -print0 | tar --null -T - -cf "$2"
        echo "objects: kept $(tar -tf "$2" | grep -c '\.o$' || true)"
        ;;
    restore)
        if [ ! -f "$2" ]; then echo "objects: none kept"; exit 0; fi
        tar -xf "$2"
        echo "objects: restored $(tar -tf "$2" | grep -c '\.o$' || true)"
        ;;
    *) usage ;;
esac
