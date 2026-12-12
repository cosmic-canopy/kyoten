# The hello cube

The smallest game on [kyoten](https://kyotenengine.com): a white cube at the origin turns about its vertical axis at
2 radians a second, and faster while the up arrow or a pad's right shoulder is held. The engine supplies everything
else: the window or the page's canvas, the camera 4 m back, the sun and the ambient light, the cube's lit material,
and player 1 on the keyboard and the first pad pressed. The same code runs natively and in the browser.

It is a test project first. kyoten's gate draws it natively and in each browser, debug and release, and holds its
lines and its web code to the two records here, so the engine's most basic game is checked on every commit. It is
also what `kyoten new` will write out as a new game's first content (kyoten's KYR-30). The example games, which show
how to make a kind of game, are repositories of their own under `examples/`.

## What the game writes

Fifteen lines, in five files:

| File | What it says |
|---|---|
| `src/app.kama` | `main`, which calls the `run` kyoten generates beside it |
| `src/cube/cube.kama` | `Spin`, a component, and `turn`, a processor: each step it turns the cube by its rate, and adds to the rate while `faster` is held |
| `src/cube/cube.records.json` | `turn` runs in the Update phase; `faster` is a digital action |
| `content/cube.records.json` | the `cube` prefab: a box `Mesh`, `Spin` at 2, driven by player 1; and `faster`'s bindings |
| `content/scenes/hello/zone.0.0.records.json` | the scene's one zone, which places the cube |

The files carry no comments, since every non-blank line counts. `lines.json` and `web-size.json` are the two
records: the count and the web code's size the game last had, and why. Each is raised only with a written reason, by
kyoten's `tools/update-lines.sh` and `tools/update-web-size.sh`. Their history begins in `kyoten-example-fps`, where
the hello cube was first built, its package named `fps` there.

## Building it

A game builds through the `kyoten` tool, which writes the game's generated code from its records, then runs kama.
From kyoten's root:

```sh
kama pkg install kama_workspace.json
kama build tools/kyoten/kama.json -o tools/kyoten/out/kyoten
kama pkg install templates/hello-cube/kama.json
tools/kyoten/out/kyoten run templates/hello-cube/kama.json --kama "$(command -v kama)"                  # a window
tools/kyoten/out/kyoten run templates/hello-cube/kama.json --kama "$(command -v kama)" --target WASM      # a page
```

It depends on the engine by path (`"kyoten": { "path": "../../engine" }`), with the packages the engine depends on
cloned beside kyoten. Natively the program needs wgpu-native's library on `PATH`, and on Windows DXC's
`dxcompiler.dll` beside it, as kyoten's `AGENTS.kyoten.md` § Build says. After `--`, a run takes kyoten's options:
`--no-window` runs with no window, `--fixed-fps 60 --quit-after 30` runs 30 frames of exactly a 60th of a second,
and `--write-frame <file>` draws the last one and writes it as a PNG.
