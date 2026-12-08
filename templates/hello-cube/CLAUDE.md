# The hello cube

kyoten's most basic game, a test project inside kyoten's own repository, so kyoten's `CLAUDE.md`, `AGENTS.md` and
`AGENTS.kyoten.md` (two directories up) apply here: read `../../AGENTS.kyoten.md` and `../../docs/REFERENCE.md`
first.

- It is A1, the hello cube (kyoten's KYR-14), REFERENCE.md's fifteen lines with the package named `hello`. It is
  never an example game: those are their own repositories under `examples/`. `kyoten new` will write it out as a new
  game's first content (KYR-30).
- The engine never special-cases it. It consumes the engine from the outside, as any game does.
- Build through kyoten's tool, which generates the game's code from its records before kama runs (kama alone cannot
  resolve the generated imports, kyoten's KY-28): `kama pkg install kama.json`, then
  `../../tools/kyoten/out/kyoten run kama.json --kama <kama>`.
- kyoten's `tools/test.sh` holds its two records: `lines.json`, its own non-blank lines, comments included (so the
  files carry none), and `web-size.json`, its web code as a player gets it. Each is raised only with a written
  reason, by kyoten's `tools/update-lines.sh` and `tools/update-web-size.sh`.
