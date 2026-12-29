# .github/annotate.awk: the gate's output passed through as it comes, each FAIL line also an annotation, which anyone
# can read without signing in (GitHub's `::error` workflow command). An annotation carries the lines printed after its
# FAIL line, up to the next verdict: a failed run's own output, where the reason is. Where nothing follows it, it
# carries those printed before it, back to the last verdict: the errors of a command the gate holds to pass, which end
# before the gate names it. The last 24 are kept, each cut to 150 characters, since GitHub cuts an annotation near 4,000.
# Called with `-v title=<the job's name>`; POSIX awk, as each runner's awk differs (mawk on Linux, BSD awk on macOS,
# gawk in msys2).

function esc(s) {
    sub(/\r$/, "", s)
    gsub(/%/, "%25", s)
    return s
}

# The last 24 of the `count` lines kept in `ring`, each on a line of its own.
function lines(ring, count,   i, out) {
    out = ""
    for (i = (count > 24 ? count - 23 : 1); i <= count; i++) out = out "%0A" esc(substr(ring[(i - 1) % 24], 1, 150))
    return out
}

function flush(   body) {
    if (fail == "") return
    body = esc(substr(fail, 1, 300))
    if (said) body = body lines(kept, n)
    else if (ledBy) body = body "%0Aprinted before it:" lines(led, ledBy)
    print "::error title=" title "::" body
    fflush()
    fail = ""
    n = 0
    said = 0
}

/^(ok   |skip |FAIL|== |test: )/ { flush() }
{ print; fflush() }
/^FAIL/ { fail = $0; ledBy = m; for (i in before) led[i] = before[i]; m = 0; next }
/^(ok   |skip |== |test: )/ { m = 0; next }
fail != "" { kept[n % 24] = $0; n++; if ($0 !~ /^[ \t\r]*$/) said = 1; next }
!/^[ \t\r]*$/ { before[m % 24] = $0; m++ }
END { flush() }
