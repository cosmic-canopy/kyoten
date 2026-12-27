# .github/step-times.awk: the gate's steps' times, from its output. tools/test.sh's step lines say when each step started,
# in the gate's seconds (`== <step> (at <n> s)`), and its last, `== the gate's end (at <n> s)`, when it ended: each step's
# time is from its start to the next's, the last's to the gate's end, then the whole run's; a step the output ends in is
# still going, as when CI's time limit stops the gate; and a unit run beside others is listed with the time it says, or as
# still going where the output ends before it does. CI's summary reads it, a notice anyone can read without signing in.
# POSIX awk, as each runner's awk differs (mawk on Linux, BSD awk on macOS, gawk in msys2).

{ sub(/\r$/, "") }

# A unit run beside others says when it starts (`== <unit>, started beside others (at <n> s)`, tools/pool.sh), which is
# listed only if the output ends before it does.
/^== .*, started beside others \(at [0-9]+ s\)$/ {
    at = $0
    sub(/^.*\(at /, "", at)
    sub(/ s\)$/, "", at)
    name = $0
    sub(/^== /, "", name)
    sub(/, started beside others \(at [0-9]+ s\)$/, "", name)
    units[++started] = name
    unitAt[name] = at
    next
}

# As it ends (`== <unit>, ran <n> s beside others (at <n> s)`) it says its own time: it is listed with it, and the step
# it is part of goes on.
/^== .*, ran [0-9]+ s beside others \(at [0-9]+ s\)$/ {
    name = $0
    sub(/^== /, "", name)
    ran = name
    sub(/^.*, ran /, "", ran)
    sub(/ s beside others .*$/, "", ran)
    sub(/, ran [0-9]+ s beside others .*$/, "", name)
    printf "%d s  %s\n", ran, name
    delete unitAt[name]
    next
}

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

END {
    if (going) printf "%s: started at %d s, still going when the output ended\n", step, since
    for (i = 1; i <= started; i++)
        if (units[i] in unitAt) printf "%s: started at %d s, still going when the output ended\n", units[i], unitAt[units[i]]
}
