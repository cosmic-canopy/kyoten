# .github/step-times.awk: the gate's steps' times, from its output. tools/test.sh's step lines say when each step started,
# in the gate's seconds (`== <step> (at <n> s)`), and its last, `== the gate's end (at <n> s)`, when it ended: each step's
# time is from its start to the next's, the last's to the gate's end, then the whole run's; a step the output ends in is
# still going, as when CI's time limit stops the gate. CI's summary reads it, a notice anyone can read without signing
# in. POSIX awk, as each runner's awk differs (mawk on Linux, BSD awk on macOS, gawk in msys2).

{ sub(/\r$/, "") }

/^== .* \(at [0-9]+ s\)$/ {
    at = $0
    sub(/^.*\(at /, "", at)
    sub(/ s\)$/, "", at)
    name = $0
    sub(/^== /, "", name)
    sub(/ \(at [0-9]+ s\)$/, "", name)
    if (going) printf "%d s  %s\n", at - since, step
    going = 0
    if (name == "the gate's end") {
        printf "%d s  in all\n", at
        next
    }
    step = name
    since = at
    going = 1
}

END { if (going) printf "%s: started at %d s, still going when the output ended\n", step, since }
