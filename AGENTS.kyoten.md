# kyoten — what is true in THIS repo

`AGENTS.md` is kama's guidance on the kama language, and it is **not** hand-edited. Refresh it with
`kama agents print > AGENTS.md`. `kama agents install` takes a member's `kama.json` and refuses this workspace root.
This file is the project-specific part, and it is the one to edit.

**kyoten** is a game engine written in kama: AI-driven, component-based, web-first with native at parity,
general purpose, MIT OR Apache-2.0. The owner's brief is [docs/VISION.md](docs/VISION.md).

## Where things stand: the spike is done, the first slice is under way

**Learn kyoten's model from [docs/REFERENCE.md](docs/REFERENCE.md)**: the picture of how a game, the engine's tiers
and modules, the world, processors and phases fit together, the vocabulary to use, and the prior art. Use its terms:
a "processor" is a function over components that the scheduler runs (what Bevy, flecs and Unity call a system), and
a "module" is an area of code, one kama module: an engine module such as render or audio, or a game module. kyoten
says neither "system" nor "subsystem". A bare "layer" is a scene's layer; the engine's levels of code are its "tiers",
and a screen layer and a content layer (a content database priority level) are always called so.

**The design spike is done** (KYR-1, 2026-11-07). [docs/SPIKE.md](docs/SPIKE.md) § What the spike decided is its
record, and each design doc's *Decided* holds the decisions with their reasons. **The first slice is under way**
([docs/ROADMAP.md](docs/ROADMAP.md) § NEXT), and **[docs/FIRST-SLICE.md](docs/FIRST-SLICE.md) is where to
start:** § Where it stands says what is built and what the next session does first, then its order of work, the
questions to ask on the way, and the hello cube's checks. A question the spike left open is decided when its row
comes up. **No
engine code is written before the decision it depends on is recorded**, and a decision is the owner's: propose,
compare and measure, then ask.

## Layout

| Path | What it is |
|---|---|
| `kama_workspace.json` | the workspace: every kama project in kyoten's checkout, by folder, and the five packages beside it (web-and-native.md § Decided, 2026-12-13). It lists `engine`, `physics_jolt` and `tools/kyoten`, each with its tests, the tool's fixtures and the gate's (`tools/kyoten/tests/fixtures/*`, `tools/fixtures/*`), `templates/*`, and `examples/games/*` as optional. It names no game, listing folders of them by glob, as the engine names none. `../kama-window`, `../kama-gpu`, `../kama-graphics`, `../kama-jolt` and `../kama-audio` are members for editing across them, and kama-gpu holds the wgpu-native and DXC a native build takes: clone all five beside kyoten. The engine names `@kama/gpu`, `@kama/window` and `@kama/image` `^0.1.0`, `@kama/graphics` `^0.2.0` and `@kama/audio` `^0.2.0`, not yet published, under the local name `audiolib`, since kama takes no list naming `audio` where both a module of the engine and a package have that name; and `physics_jolt/` names `@kama/jolt` `^0.1.0`. Every project listed builds on the five checkouts through `kama_workspace.local.json`, gitignored, which `tools/siblings.sh overrides` writes once a machine and CI after its checkout, again once a package joins (remove the file first), and which no lock records (kama's KR-517). A version the engine needs before it is published is raised in the package's manifest and in the engine's range, the override standing in for it until it is, as the Cargo book's "Working with an unpublished minor version" does |
| `engine/` | the engine, package `kyoten` (`import { kyoten::… }`): one package with modules, and a package of its own for anything standalone or gated (architecture question 2). Each tier is a module, one folder under `engine/src/` (`frame/` is `kyoten::frame`). `engine/content/` is the engine's content layer, the lowest of the stack, packed for the web by the engine's own `preloadFiles` |
| `engine/tests/` | the engine's tests, one program depending on the engine by path |
| `engine/THIRD-PARTY-NOTICES.md` | the notices of code compiled into a program built on kyoten: into every one, musl's, through `reproducible-float`, and three.js's and colour-science's, through `@kama/graphics`; into one that reads a model, meshoptimizer's, and into that and one that names a texture, Basis Universal's and Zstandard's, through `@kama/image`; and into one that sounds, WebKit's compressor's, through `@kama/audio` |
| `physics_jolt/` | kyoten's physics backend on Jolt, package `@kyoten/physics_jolt` (`physics_jolt::Jolt`): `kyoten::physics`' `PhysicsBackend` on `@kama/jolt`, a workspace member. A game names it in its root records and never imports Jolt. Its tests are one program in `physics_jolt/tests/`, and its `THIRD-PARTY-NOTICES.md` holds Jolt's and joltc's, compiled into every game that names it |
| `tools/test.sh` | the whole suite, the gate CI runs on `main`'s newest commit (§ Rules) |
| `tools/gate-parts.txt`, `tools/parts.sh` | the gate dealt to CI's jobs (web-and-native.md § Decided, 2026-12-13): a line a job, the leg, the part and the tool's tests' groups it runs, `engine` naming the one that runs the engine's half and the steps after the tool's tests. `KYOTEN_GATE_PART=<leg>/<n>` runs that line alone, and unset, as on a machine, the gate runs everything. The gate fails a leg whose parts run a group twice or never, and a part ci.yml's matrix does not run, so a leg loses a job by merging two lines and dropping the matrix's entry |
| `.github/workflows/ci.yml` | CI, KYR-13's first part (web-and-native.md § Decided, 2026-12-08): `tools/test.sh` on GitHub's hosted runners, Linux, Windows and macOS, dealt to several jobs a leg by `tools/gate-parts.txt` (2026-12-13), on `main`'s newest commit, a newer push cancelling the run before it and a change to docs alone running nothing, the native legs on a software adapter and the browser legs in the pinned browsers, Edge and Chrome as installed left out by name (`KAMA_BROWSERS_INSTALLED=0`), each first running `tools/fixtures/page`, one line printed, so a browser that cannot start says so in minutes. Each FAIL line is an annotation, readable without signing in, carrying the output printed after it, or before it where nothing follows (`.github/annotate.awk`) |
| `.siblings`, `tools/siblings.sh` | the commits of the repositories kyoten builds beside, the five packages and the example games, which CI checks out (`checkout`). `overrides` writes `kama_workspace.local.json`, each package checked out overridden with its checkout, and `overridden`, which the gate runs, fails naming that command unless it is so. The gate warns when a checkout here differs (`check`), as `tools/kama` warns of the compiler, and `record` writes the commits checked out once each is clean and pushed. Moving one is a commit of kyoten's |
| `tools/pool.sh` | the tool's tests run several at once, each fixture its own process, never two on one folder (web-and-native.md § Decided, 2026-12-27) |
| `tools/objects.sh` | the packages' C objects kept from one run of CI to the next, a stopgap for KY-101 (web-and-native.md § Decided, 2026-12-27) |
| `tools/fetch-browsers.sh` | the pinned browsers, Chrome for Testing and Firefox, fetched for this platform into `$KAMA_BROWSERS`, else `~/browsers`: CI, or a new machine |
| `tools/defender-exclusions.ps1` | Windows Defender's exclusions for the build output, run once a Windows machine as administrator (§ Build) |
| `tools/kyoten/` | the `kyoten` tool, package `@kyoten/cli`, built with `-o kyoten`: it writes a game's generated kama from its records, then runs kama (`generate`, `check`, `build`, `run`, `clean`). For a game that sounds, a web build builds its page's audio program first (audio.md § Decided, 2026-12-29), so such a game is built for the web by the tool and never by kama alone. Its tests are one program in `tools/kyoten/tests/`, run on the fixture games there |
| `templates/<name>/` | kyoten's own test projects, tracked here and always present, so the gate never skips one (the owner, 2026-12-07, [design/examples.md](docs/design/examples.md) § Decided). `templates/hello-cube` is the hello cube, package `hello`, depending on `../../engine` by path: the gate holds its frame, its lines and its web code, and KYR-30's `kyoten new` later writes it out as a new game's first content. A template is never offered as an example game |
| `examples/<kind>/<name>/` | **one separate repository per example**, git-ignored here and optional, kept by kind (the owner, 2026-11-08): games under `examples/games/`, and later kinds such as a simulation or a graphics sample beside it. The games so far are `examples/games/fps` ([kyoten-example-fps](https://github.com/cosmic-canopy/kyoten-example-fps)) and `examples/games/vr` ([kyoten-example-vr](https://github.com/cosmic-canopy/kyoten-example-vr), Meta Quest). Each is a standalone project that depends on `../../../engine` by path. Commit an example in its own repository, never here |
| `docs/VISION.md` | the owner's brief |
| `docs/SPIKE.md` | the design spike: what it decided, then its brief as written |
| `docs/FIRST-SLICE.md` | the kickoff brief for the first slice, from the hello cube to slice B |
| `docs/REFERENCE.md` | the model in one read: the picture, the vocabulary and the prior art, each item decided or proposed. The future SPEC's core, built into kyotenengine.com's docs (KYR-39) |
| `docs/design/` | one doc per area (rendering, audio, networking…): its questions, and under *Decided* the answers with their reasons |
| `docs/research/` | what the peer projects and kama already offer, with pointers |
| `docs/ROADMAP.md` | the order of work (ids `KYR-<n>`) |
| `docs/KAMA_GAPS.md` | what kyoten hits in kama (ids `KY-<n>`) |

## Build

```sh
tools/siblings.sh overrides                         # once a machine: every project here builds on the package checkouts
tools/kama pkg install kama_workspace.json          # every project the workspace lists
tools/kama check engine/kama.json
tools/kama check physics_jolt/kama.json             # Jolt's adapter; its tests are physics_jolt/tests/kama.json
tools/kama build tools/kyoten/kama.json -o tools/kyoten/out/kyoten   # the kyoten tool
tools/kyoten/out/kyoten check <game>/kama.json --kama "$(tools/kama --which)"   # generate, then kama check
tools/kyoten/out/kyoten check engine/kama.json --kama "$(tools/kama --which)"   # the engine's fence, tiers and flags
tools/kama pkg install templates/hello-cube/kama.json   # the hello cube, kyoten's own test project
tools/kyoten/out/kyoten run templates/hello-cube/kama.json --kama "$(tools/kama --which)"   # the hello cube, in a window
tools/kama pkg install examples/games/fps/kama.json # an example, when kyoten-example-fps is cloned there
tools/kyoten/out/kyoten run examples/games/fps/kama.json --kama "$(tools/kama --which)"   # the FPS demo, in a window
tools/test.sh                                       # the whole suite: CI's gate, and a machine's when needed
```

**kyoten builds with its own copy of kama, `.kama-pin/`** (the owner, 2026-11-08: kama "will rebuild as it develops
on this machine so you need to keep your own copy if you want it stable"). `tools/kama` runs it, and so does
`tools/test.sh`. `.kama-version` names the commit it was built from, and the shim warns when the compiler it runs is
another. `$KAMA` overrides it, to try a newer kama before a bump. `../kama` is never the fallback, and never edited
or rebuilt from here.

- **Make the pin from a clean clone, never from `../kama`'s binary,** which may hold uncommitted work and lag its own
  HEAD. Clone `../kama`, check out the commit, build it in UCRT64, and copy the binary with the trees it reads:

  ```sh
  git clone ../kama .scratch/kama-pin-src && git -C .scratch/kama-pin-src checkout <commit>
  (cd .scratch/kama-pin-src && make -j8)                    # in UCRT64; leave cores for kama's own session
  rm -rf .kama-pin && mkdir .kama-pin
  cp .scratch/kama-pin-src/out/UCRT64-x86_64/kama.exe .kama-pin/
  cp -r .scratch/kama-pin-src/lib .scratch/kama-pin-src/include .scratch/kama-pin-src/prelude .kama-pin/
  tools/kama --version                                      # must be .kama-version's, with no warning
  ```

  The binary finds `include/` and `lib/` beside itself, and its prelude is embedded, so `prelude/` is only what an
  editor opens.
- **On macOS** (the Mac Mini, Apple M4, macOS 26.7.3; verified 2026-11-13 on the 0.9.938 pin and again on 0.9.940, the suite green in 2 min 50 s): the same steps in any
  shell, copying `out/Darwin-arm64/kama` (no `.exe`). `tools/test.sh` was green with Windows's counts: the engine's 164
  cases native debug and release and on wasm, the frame guard refused natively and on wasm, the tool's 192, `kyoten
  check`, fps native and wasm, vr checked. What the Mac needs that Windows does not:
  - **emsdk wants Python 3.10 or newer**, and the system's is 3.9: install one with `uv python install 3.13` (uv comes
    through mise) and export `EMSDK_PYTHON` to it, then `source ~/emsdk/emsdk_env.sh`. emsdk 7.0.0 was verified, and 7.0.4 since 2026-12-08, when the Mac moved to it at the owner's word (the emsdk kama's own session on the machine uses; `@kama/gpu`'s bindings checked against its WebGPU header).
  - **A package's native leg that links a Homebrew library finds it** only with `CPATH=/opt/homebrew/include` and
    `LIBRARY_PATH=/opt/homebrew/lib`, which Apple's clang does not search on Apple silicon. kyoten's own build links
    none since `@kama/window` vendors GLFW (its WIN-14, kama-window `28bd396`, in `.siblings` since 2026-12-12).
  - **`@kama/gpu` natively needs wgpu-native for macOS:** `KAMA_WGPU_DIR=$PWD/third_party/wgpu/Darwin-arm64
    WGPU_NATIVE_VERSION=v29.0.1.1 <kama clone>/tools/fetch-webgpu.sh` from `../kama-gpu`.
  - **The screen unlocked, for `@kama/gpu`'s and `@kama/graphics`' gates** (since their surface on macOS, 2027-01-01): macOS
    shows no window of a locked session, so none gives a frame, and their window cases fail, saying so. This Mac locks after
    ten minutes with no input. `KAMA_WINDOW_NO_DISPLAY=1` leaves those cases out. kyoten's gate opens no window.
  - **The pinned browsers** are the same versions, mac-arm64 builds, in `~/browsers` (its `README.md`). Safari has no
    headless mode, so a Safari run waits for the owner.
- **On Linux** (the Linux box: an Ubuntu 24.04 VM on Fedora Silverblue, an RTX 4090 passed through on NVIDIA's 590.48.01,
  kernel 6.17; brought up on 2026-12-13 on the 0.9.1136 pin, the gate in 1 h 44 min). The same steps work in any shell,
  copying `out/Linux-x86_64/kama`; the pin builds in 2 min. CI's Linux leg's apt packages were already there (flex, bison,
  clang, the X11 headers, `mesa-vulkan-drivers`). `tools/test.sh` passed with Windows's counts: the engine's 1,317 cases
  natively and 1,311 on wasm, debug and release; physics_jolt's 31 on each leg; the tool's thirteen groups; and the hello
  cube's and fps's lines and web code to the byte. Each page leg held its frame in both pinned browsers, debug and release.
  What Linux needs that Windows and the Mac do not:
  - **The pinned browsers' WebGPU** (rendering.md § Decided, 2026-12-13). Firefox 160 ships its WebGPU off on Linux, and
    headless Chrome for Testing gives a canvas WebGPU only when its compositor runs on Vulkan. `tools/browsers.mjs`
    passes both on Linux alone. Headless, each then draws on the 4090: Chrome for Testing without
    `--enable-unsafe-swiftshader`, and Firefox always. Ubuntu's AppArmor rule on user namespaces, which CI loosens where
    its browser legs run, needs no change here: Chrome for Testing runs under it.
  - **emsdk 7.0.4 in `~/emsdk`**, moved from 6.0.9 at the owner's word (2026-12-13). The shell's profile does not
    source it, so run `source ~/emsdk/emsdk_env.sh` before the gate.
  - **Xvfb for the packages' native window cases, the desktop's display for their browser legs.** kyoten's gate opens
    no window, but `@kama/gpu`'s, `@kama/graphics`' and `@kama/window`'s do natively, and CI runs them under Xvfb. The
    browser legs run headless and open no window, but Firefox on Linux needs the desktop's display: with none it gives
    a canvas no WebGPU context, and under Xvfb a 600 by 400 canvas copied to a buffer never maps, then says "Context
    lost" and "Invalid buffer", which fails `@kama/gpu`'s `examples/triangle` (rendering.md § Decided, 2026-12-13). CI
    runs no browser leg on Linux. So `@kama/gpu`'s and `@kama/graphics`' gates run twice here:
    `KAMA_BROWSER_LEGS=0 xvfb-run -a -s "-screen 0 1920x1080x24" tools/test.sh`, the window cases kept off the owner's
    desktop, then `KAMA_WINDOW_NO_DISPLAY=1 tools/test.sh`, the browser legs on the desktop's display. `@kama/window`'s
    pages ask for no WebGPU, and its gate has not yet run here.
  - **The kernel stays on 6.17** (2026-12-13): NVIDIA's 590.48.01 driver does not build on the HWE kernel 7.0, so its
    meta-packages are removed until a driver that builds is out. CUDA's `nvidia-fs` builds on neither kernel and is out
    of DKMS. Without the driver the 4090 is lost, and every GPU leg falls back to software.
- **Bump the pin as a commit of its own, at a commit on kama's GitHub `dev`:** every CI clones kama from GitHub and
  checks out the commit `.kama-version` names, so one only in `../kama`'s own clone builds here and fails there at its
  first step (`git -C ../kama ls-remote origin dev` names the pushed head, and a commit at or below it is public).
  Rebuild at the new commit, run the smoke (§ Rules) with no other change, then update `.kama-version` with what moved
  and re-check `docs/KAMA_GAPS.md`'s entries; CI runs the rest.
- **The packages' suites take `KAMA`,** so run them on kyoten's pin:
  `KAMA=$PWD/.kama-pin/kama.exe ../kama-gpu/tools/test.sh`.
- **On Windows, `@kama/gpu`'s and `@kama/graphics`' gates need DXC** (rendering.md § Decided, 2026-11-18): run
  `../kama-gpu/tools/fetch-dxc.sh` once on a machine, which puts Microsoft's pinned `dxcompiler.dll` in
  `../kama-gpu/third_party/dxc/<platform>/`, git-ignored, where both gates look.
- **kyoten's own gate needs them too, since the engine draws through `@kama/graphics`** (rendering.md § Decided,
  2026-12-03): `tools/test.sh` takes wgpu-native from `$KAMA_WGPU_DIR`, else `../kama-gpu/third_party/wgpu/<platform>`
  (`tools/fetch-webgpu.sh` in a kama clone fills it, as for `@kama/gpu`), and on Windows DXC from `$KAMA_DXC_DIR`,
  else `../kama-gpu/third_party/dxc/<platform>`, and puts both on `PATH`, since kama copies no DLL beside a program
  (its KR-350). A program on the engine run by hand natively needs the same `PATH`.
- **On Windows, Defender skips the build output** (the owner, 2026-12-18). Its machine-learning verdict
  `Trojan:Win32/Bearfoos.A!ml` quarantined a freshly built `tools/kyoten/out/kyoten.exe` mid-run on 2026-12-17, as it
  did kama-gdk-windows' `packager.exe` on 2026-12-09, failing every case run after it, which in a mutation run reads as
  a mutation caught. `tools/defender-exclusions.ps1`, run once a machine in a PowerShell run as administrator, excludes
  each `out/` folder that kyoten, a worktree of it beside it, and each `kama-*` package beside it build into, never a
  checkout or its sources, and ends with what Defender holds. Run it again after cloning a package beside kyoten.

**`tools/test.sh` is the suite** (§ Rules). It runs the engine's tests (`engine/tests/`, one program), native debug and
release and on wasm under node, debug and release, Jolt's adapter's tests (`physics_jolt/tests/`) the same way, and the
64 KiB frame guard, a quarter of the web's stack, which the engine pins at 256 KiB (`tools/fixtures/frame-guard`, a
game whose 68 KB frame must be refused off Windows and whose 60 KB one must build, and
`tools/fixtures/frame-guard-cxx`, whose 40 KB frame in C++ must build, since vendored C++ is held by its own suites),
and the `kyoten` tool's tests (`tools/kyoten/tests/`, on its fixture games, natively and with two built for wasm, debug
and release, and spin drawn on the page in each browser `tools/browsers.mjs` names, debug and release, its frame held
as the native one's; a run holding fewer than two frames a browser fails; and sounding heard there as the browser hears
it, debug and release, each browser rendering its sound with no device below it, so nothing is played aloud; and
`tools/closure-names.mjs` holds each file of the engine's JS to a release build that links it), and `kyoten check` on the engine, which holds its modules to the simulation's
fence, the tiers and the platform flags (KYR-53). Then the hello cube, `templates/hello-cube` (KYR-14), a test project
of this repository and never skipped: the tool's tests build it through the tool and hold its frame natively with no
window, debug and release, turned 15 steps later, and on the page in each browser, debug and release (a leg skipped
fails, and so does a template that is not there), and the gate holds its own lines to its `lines.json`
(`tools/game-lines.mjs`) and its web code, built at `--release` as a player gets it, to its `web-size.json`
(`tools/web-size.mjs`: the page's wasm and JS, and the audio program of a game that sounds), both tools held first to
crafted records. That build is named by its absolute path, and its JS
must name its data file alone all the same, as kama names it since 0.9.1081 (KY-73, closed). A record is written on
purpose, with its reason, by `tools/update-lines.sh` or `tools/update-web-size.sh`. Then each cloned example:
`examples/games/fps`, the FPS demo (KYR-11), is built by the tool's tests and played by script (`example_tests.kama`,
on `--input`), natively with no window, debug and release, where its footsteps are listened to as well, in the WAV
`--write-sound` writes, and on the page in each browser, debug and release (a leg skipped fails), checked through the tool, then held to its own two records the same way, each in the example's own
repository, and `examples/games/vr` is checked. The tool's tests take `--only <group>` for one group (`--only example`
is fps alone) or `--only <group>:<fixture>` for one fixture, which `--groups` and `--fixtures` list. The gate runs each
fixture as its own process, as many at once as the machine has cores and memory for (`tools/pool.sh`,
`KYOTEN_GATE_JOBS` to say how many), prints each one's output whole with the seconds it took, holds the lists itself,
and fails a fixture whose run never reaches its tally. **A page test of a game that sounds passes `tools/browsers.mjs
fake`'s flags,** since a headless page starts its sound with no click and would play it aloud. **A fixture is built
once a mode and that program played for each case** (`Setup.buildToPlay` and `play`), since a game reads its content
as it starts: a new case adds a run, and a prefab to the fixture's own records where it needs one, never a build. On
CI each job runs the part of the gate `tools/gate-parts.txt` deals it. A leg with no `emcc` or `node`, or a game that
is not cloned, is skipped, and says so.
Run it from an interactive UCRT64 shell (`bash -lic`) so the wasm legs run.

**Every wasm leg runs a debug build and a release build,** here and in every package, as every native leg does (the
owner, 2026-11-17, [design/rendering.md](docs/design/rendering.md) § Decided): since kama 0.9.966 a wasm release runs
Closure over its JS, which renames every name it cannot prove the browser's, and a game ships that build. A release
leg's JS that still names emscripten's `UTF8ToString` was not run through Closure, and fails. A package's JS glue is
held to its release build by its `tools/closure-names.mjs`, and a name the browser or the page reads is quoted.

On Windows, drive kama from msys2 UCRT64, as kama's own `docs/platforms/windows.md` describes.

**A web build** (`--target WASM`) needs emscripten's `emcc`; kama's CI and the peer games use the latest emsdk. On
Windows, emsdk 6.0.13 is verified (2026-11-01, a kama program built and ran under node, debug and release), and 7.0.3
since 2026-12-07, when the machine's emsdk moved to it, the whole gate green on it, and 7.0.4 since 2026-12-08, when it
moved again outside kyoten's session, as kama was to move past 7.0.3 (the Mac's too, at the owner's word). CI's legs
moved to 7.0.4 with the bump to kama 0.9.1103 (2026-12-09), which carries kama past 7.0.3; each web-size record keeps
its 7.0.3 entries as written. A JS built on Windows ends its lines in CRLF (KY-79), and macOS and Linux write LF: after
brotli kyoten's games' CRLF JS is 66 to 79 B more, the wasm the same, but `@kama/graphics`' cube's was 13 B less, so
an entry written on Windows does not always hold every host, and one written elsewhere usually fails here. Put
`<emsdk>/upstream/emscripten` on `PATH` and set `EMSDK_PYTHON` to emsdk's bundled `python/<version>/python.exe`.
Without it, `emcc.exe` reaches the Windows Store's python alias, and kama reports `emcc failed (exit 9009)`. A UCRT64
shell does not inherit the Windows `PATH` unless `MSYS2_PATH_TYPE=inherit`, so `emsdk activate --permanent` does not
reach it; set both in the shell's own profile.

**A browser run** (the packages' browser legs, kyoten's spin leg, and later the examples') uses pinned browsers in
`~/browsers`, beside emsdk (the owner, 2026-11-11): Chrome for Testing 157.0.8103.50 and Firefox 160.0, never auto-updated, so a red run
can be reproduced. Its `README.md` says where each came from and how it was verified. A leg runs headless, in every
browser each package's `tools/browsers.mjs` names (`KAMA_BROWSER` names one), as the owner decided for WIN-18 on
2026-11-12 and for the drivers on 2026-11-14 ([design/rendering.md](docs/design/rendering.md) § Decided):
- **under `kama run --target WASM --headless`** (kama's KR-377), debug and release: Edge and Chrome as installed, as a player's run, on
  their real GPU; the pinned Firefox 160, whose headless adapter `kama run` gives since 0.9.940 (KY-54, fixed); and, in
  `@kama/gpu`, `@kama/graphics` and kyoten's spin leg, the pinned Chrome for Testing, the web's SwiftShader leg. That one alone takes flags,
  on its own command line (`tools/browsers.mjs flags`, kama 0.9.956's `--chromium-arg`): `--enable-unsafe-webgpu` and
  `--enable-unsafe-swiftshader`, which offer WebGPU SwiftShader, `--disable-features=NetworkServiceSandbox`, without
  which an unzipped Chrome for Testing's sandboxed network service crashes and it loads no page, and `--scale 1.5`.
  `@kama/window`'s runs pass `--scale 1.5`, as its scale cases need. The cases that need trusted input (kama's KR-378)
  are skipped there, each by name;
- **through `@kama/window`'s `tools/webtest.mjs`**, the DevTools-protocol stopgap, in the pinned Chrome for Testing,
  debug and release: every case, with trusted input and a device scale of 1.5, until kama gives trusted input (its
  WIN-24). `@kama/gpu`'s and `@kama/graphics`' drivers are retired.

## Rules

- **The engine is the driver for games, never one game.** Nothing in `engine/` names or special-cases a game.
  A feature a game needs arrives as a pattern or a component every game can use, and the examples consume it
  from the outside.
- **Web first, native at parity.** An engine interface is designed against the browser's own API (WebGPU,
  Web Audio, HTML/CSS, WebRTC/WebSocket); native implements the same interface.
- **Lean on the web** (the owner, 2026-11-02, [design/web-and-native.md](docs/design/web-and-native.md): "each should be
  as lean as possible on the web and rely on the best in class browser APIs for that purpose"). The web build uses the
  browser's own API (the Gamepad API, WebGPU, Web Audio), and a native library (SDL3, GLFW, a mapping database) stays
  native-only, adding nothing to the web build. A proposal for a native library says up front what the web uses instead.
- **N platforms, extensible.** No engine code assumes a fixed list of platforms. Web, desktop, Steam Deck, XR
  (OpenXR natively, WebXR on the web) and, later, consoles each implement the engine's interfaces, and a console's
  implementation may be a private package under NDA (`docs/design/target-platforms.md`).
- **Verify, don't trust.** Compile the snippet, run the command, read the emitted C. A doc is not evidence,
  including these.
- **kama gaps go in [docs/KAMA_GAPS.md](docs/KAMA_GAPS.md)**, each with a minimal repro and the kama version it was
  reproduced on. Never edit `../kama` from here; the gap file is how kama hears about it.
- **Every decision is written down with its reason**: in the design doc it settles, and as a roadmap row when it
  creates work.
- **Production grade, general solutions** (the owner, 2026-11-08). A recommendation is the production answer, or says
  plainly that it is a stopgap and names what replaces it.
- **The bar is the state of the art, and nothing built is held to a budget** ([design/rendering.md](docs/design/rendering.md)
  § Decided). Three.js is a reference for ease of use, never a limit: what Unreal, Unity and Godot can do, kyoten and its
  packages must be able to do (the owner, 2026-11-10). A budget is a measurement, never a cap: a feature enters with
  what it measures, a ratchet fails only on a regression in something built, raising one takes a written reason and is
  never refused, and a method's cost decides a preset's default, never whether it exists (the owner, 2026-11-11).
- **Each doc has one purpose** (the owner, 2026-11-10: "we shouldn't be polluting these foundational documents. Each
  serves a specific purpose and we have several peer repos to reference for patterns"). A fact goes in the one doc
  whose purpose it serves, as § Layout lists them; in a package, `SPEC.md` is the contract, `ROADMAP.md` the order of
  work only, and `AGENTS.*.md` the agent's brief and the record of departures. A status line or a decision's story
  never goes in a SPEC, and an API detail never in a ROADMAP. Before shaping a new doc, read how kama and the peer
  games shape theirs.
- **Code from the owner's games needs no credit line.** FFD, the-mallow-man and kyoten are all Cosmic Canopy projects
  (the owner, 2026-11-08), so code taken from the games carries no attribution. Naming its source is still useful as
  provenance ("from FFD's `PhaseClock`").
- **Work goes on `main`, rebased on origin's before each push** (the owner, 2027-01-02: "you don't need to be working in
  branches I prefer we rebase when doing work for the most part"), here and in every package. A branch is the exception,
  for work that would leave `main` red until another machine does its part, and the record says which part.
- **Test-driven, with one full suite** (the owner, 2026-11-08: "We will need to use test driven development and use a
  full suite of tests as well so we keep kyoten on track and regression free").
  - A change starts with a test that fails without it. A bug is fixed only after a test reproduces it.
  - `tools/test.sh` at the root runs the whole suite: the engine's tests, the generator's, and every example's check
    and run, natively and on wasm. **CI runs it** (KYR-13) on `main`'s newest commit, on every leg, a newer push
    cancelling the run before it ([design/web-and-native.md](docs/design/web-and-native.md) § Decided, 2026-12-08).
  - **Before a push:** each commit's own cases, red first, then green, and the checks of what it touches, natively in
    debug (the owner, 2026-12-13: "assuming CI still does everything and we just selectively run tests during
    development"; [design/web-and-native.md](docs/design/web-and-native.md) § Decided, 2026-12-13): docs alone, none;
    a game's own repository, that game's group (`--only example` is fps); the tool, the tool's tests; the engine or
    `physics_jolt`, its own tests and the tool's; a manifest, a lock or a bump, the smoke, the engine's and the tool's
    tests. Code that reaches a game's web build has its web size measured, since the smoke builds no web code, and a
    browser or a release leg runs here only when the commit is about it. CI runs everything on every push. A commit's
    mutations run after its push, each on the fixture of the case it proves (2026-12-09). The next session starts while
    CI runs, and a red run is fixed first.
  - **No machine of the owner's is a CI runner; each runs the full suite when needed:** to reproduce and fix a red
    run, to test as the work goes, and for what a hosted runner cannot run, a real GPU and Edge and Chrome as
    installed, before a readying.
  - A test that fails is never deleted or loosened to pass. A ratchet is loosened only as a decision, with its reason.
  - **A case green on its first run is proved by mutation:** change the code under it, one mutation at a time, and see
    a case turn red, then restore the code byte for byte. A mutation kama refuses to compile is not caught; a hang is.
    One the tests cannot notice is shown equivalent and dropped, or the tests are sharpened. A switch that makes a
    run skip cases needs a guard that fails the run if it skips one. The count goes in the row's Built record.
  - **A fake or a virtual device covers what a test can,** such as a replaced system read, SDL's virtual pad, a
    headless window, or for a game's own cases the engine's scripted device, `--input <script>` (KYR-84). Real hardware answers only what nothing else can, in one short numbered block of the owner's time
    at a session's start.
- **A test or a probe never takes the focus** (the owner, 2026-11-10: "it fights for focus"). The owner works while
  suites run. A window a test opens takes `quietly()`'s options (`tests/src/quiet.kama` in `@kama/window` and
  `@kama/gpu`), and a C probe sets GLFW's `GLFW_FOCUSED` and `GLFW_FOCUS_ON_SHOW` hints to false. A run that needs no
  real window sets `KAMA_WINDOW_NO_DISPLAY`. Anything that must take the focus, such as a visible browser, waits for
  the owner and says so first.
- **Dependencies are injected** (the owner, 2026-11-08: "best practices like dependency injection").
  - Code takes what it depends on as a parameter, or as an implementation of a `type contract` it is handed. The clock
    takes each frame's time, the frame driver takes the `World`, and `run` takes the `Platform`, so a test hands each
    one a fake: a fixed time, a hand-written world, a headless window.
  - No global mutable state, no service locator, no container. kama has no reflection, and the generator wires the
    world at build time, so the wiring is plain code a reader can follow.
  - This is the decided model's own rule: a processor never reads a clock, and is handed its components and its
    `Time` (frame-phases question 2).
