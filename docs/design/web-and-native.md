# Web first, native at parity

**Status:** questions 1–6 and 8 decided on 2026-11-07; 7 on 2026-12-08, CI brought forward as KYR-13's first part.

## What the vision asks

- **Web first, and light on the web.** It uses the browser's best-in-class features (HTML/CSS, Web Audio, WebGPU,
  and so on) rather than shipping heavy replacements to it.
- **Native implements the same interfaces where needed**, for full cross-platform compatibility.
- **Each system is built on a general-purpose library** (the owner, 2026-11-02; [architecture.md](architecture.md) §
  Decided): "each should be as lean as possible on the web and rely on the best in class browser APIs for that
  purpose". The graphics library is its own package on `@kama/gpu`, and audio and networking follow it.
- **N platforms, extensible** ([target-platforms.md](target-platforms.md)): the web and desktop native are the first
  two implementations of the platform interface, not the only ones, so nothing here may assume there are two.

## What already exists

From [../research/kama-for-engines.md](../research/kama-for-engines.md) §§ 2–3:

- **One source builds to wasm through emscripten** (`--target WASM`). `std::app::run` drives the frame from
  `requestAnimationFrame` on the web and from a loop natively. Browser APIs are bound with `jsLibraries` (JS glue a
  package ships) and C prototypes, and std's own glue uses a pull model: JS events enqueue and kama polls.
- **Threads on the web have a price.** A wasm program that spawns runs `main` on a **worker**
  (`PROXY_TO_PTHREAD`). That needs COOP/COEP headers (which kama says break a cross-origin WebSocket; disputed, see
  question 2), and the worker has no
  `document`, so no DOM or canvas there. A WebGPU client has already died reading `getContext` on a worker. Nothing in
  kama designs the split between the page thread and workers for an engine; kyoten has to.
- **The platform packages are designed but unbuilt:** `@kama/gpu` (KR-25, RAII WebGPU handles, typed `acquire`),
  `@kama/window` (KR-26, window plus one event ring; html5.h on the web, GLFW natively; headless for tests and replay),
  `@kama/http` (KR-173). **kyoten builds `@kama/window` and `@kama/gpu`** (the owner, 2026-11-02; KYR-51, KYR-52).
  **Nothing exists for audio.** `@kama/ui` (HTML documents: the DOM on the web, RmlUi
  natively) is on the registry, and the-mallow-man and cosmic-forge use it.
- **The peers built their own platform layers** (GLFW plus emscripten html5, wgpu-native against the browser's
  WebGPU). See [../research/peer-games.md](../research/peer-games.md) § platform split.
- Every wasm call into a browser API is a JS crossing; WebGPU on the web is emscripten's `emdawnwebgpu`, which
  implements `webgpu.h` in JS. **KYR-5 measured it, and the build size**
  ([../research/web-baseline.md](../research/web-baseline.md)):
  - **Question 6:** an empty wasm-to-JS call costs about 5 ns, a `draw` 31 ns, a mesh draw 359 ns, and a call with
    `uint64` arguments 116–133 ns. Most of a call is the browser's own WebGPU work, so the number of calls is what to
    design around.
  - **Question 4:** a WebGPU triangle is 22.5 KB brotli as kama builds it, and 17.5 KB with Closure and
    `ENVIRONMENT=web`; emdawnwebgpu is most of it. The doc lists candidate budgets for the owner to choose from.
    kama's release build does not run Closure ([../KAMA_GAPS.md](../KAMA_GAPS.md) KY-6).

## The questions

1. **Where is the seam?** *(Decided 2026-11-07, below.)* Designed against the browser's API (WebGPU, Web Audio, DOM events, WebRTC), with native
   implementing each one, per the rule. Which interfaces are kyoten's own, and which does kyoten take from kama's
   packages once they exist (`@kama/gpu`, `@kama/window`, `@kama/ui`)? Does kyoten build them, wait for them, or build
   them *as* those packages?
2. **The web thread topology.** *(Decided 2026-11-07, below.)* This is the hardest web question, and it decides the frame model's parallelism on
   the web ([frame-phases.md](frame-phases.md)). Options:
   - a single-threaded wasm `main` on the page thread, with no parallel phases on the web at first;
   - `main` on a worker, rendering through an OffscreenCanvas transferred to it, and the DOM driven by messages;
   - the page thread owning input, DOM and audio scheduling, with simulation workers fed through SharedArrayBuffer.
   Which one, and is COOP/COEP acceptable for every game kyoten hosts ([marketplace.md](marketplace.md))?
   - *Found 2026-11-04* ([frame-phases.md](frame-phases.md) § Decided, question 2):
     - The Gamepad API is `[Exposed=Window]`, so a gamepad is read on the page thread in every topology, once a frame.
     - rAF pauses in a hidden tab, so a networked game needs a policy for its clock there.
   - *Narrowed 2026-11-04* ([frame-phases.md](frame-phases.md) § Decided, questions 7 and 8): a web build is
     single-threaded by default, and threads come from a build-time switch a game turns on by measurement. So this
     question picks the topology a *threaded* web build gets, and whether kyoten's hosting serves the COOP/COEP headers
     it needs. Whether those headers break a cross-origin WebSocket is disputed (frame-phases question 8), and question
     7's browser leg should settle it.
3. **UI in HTML/CSS.** *(Decided 2026-11-07, below.)* The game's UI is the browser's DOM on the web. Natively: RmlUi
   through `@kama/ui`, as the peers do, or a webview? Is a game's UI the same HTML on both?
4. **"Light on the web": what is the budget?** *(Decided 2026-11-07, below.)* The wasm and JS size of the examples ([examples.md](examples.md))
   on their first slice, and a number to hold it to.
5. **What does native gain beyond parity?** *(Decided 2026-11-07, below.)* Threads without COOP/COEP, files, raw UDP. How does a game ask for a
   capability one target lacks (kama's `@compileFor` gates whole declarations, so per-platform types)?
6. **The cost of crossing into JS.** *(Decided 2026-11-07, below.)* Measure the `wgpu*` call cost on the web before designing a renderer that makes
   thousands of calls per frame ([rendering.md](rendering.md)).
7. **CI for the web.** *(Decided 2026-12-08, below.)* kama's wasm leg runs under node, not a browser. kyoten needs a browser leg (headless Chrome)
   to test COOP/COEP, workers and WebGPU for real.
8. **A third family: the headset.** *(Decided 2026-11-07, below.)* Meta Quest is either a browser (WebXR) or an Android
   device (OpenXR). kama's Android target shipped in 0.9.830, and its installable app (KR-283) is next ([xr.md](xr.md)).
   Does the seam's design leave room for it from the start?

## Decided

- **2026-11-07, the owner: questions 1, 4, 5 and 6.** "All of this sounds good to me so far." Question 2 is next, then
  3 and 8; 7 waits for KYR-13.
  - **Question 1: the seam has two levels.**
    - **Below, the libraries:** `@kama/window`, `@kama/gpu`, `@kama/graphics`, `@kama/ui`, and audio's later. Each is
      a general kama package shaped after the browser's API (WebGPU, DOM events, HTML/CSS, Web Audio), with native
      implementing the same API. kyoten builds them *as* those packages, in their own repositories (decided for window,
      gpu and graphics: KYR-51, KYR-52, KYR-9), so any kama program can use them. A platform's implementation lives
      here, and how platforms plug in is target-platforms questions 1–4; nothing assumes two.
    - **Above, the engine modules' interfaces are kyoten's own:** input, render, audio, net, physics and UI present
      components, records, world components and processors, which components question 8 part a promises a game. A
      library sits behind a module, and a borrowed backend (Jolt, RmlUi) behind that; replacing either changes no game.
      **This confirms the proposal of 2026-11-05** (SPIKE's standing direction) that each engine module's interface is
      kyoten's from the start.
    - **A game never sees wgpu handles, html5 events or GLFW,** only `Mesh`, `Camera`, `Actions` and their kind. **The
      escape hatch:** an Output processor may call `@kama/graphics` directly to draw something of its own, since Output
      is outside the simulation.
  - **Question 4: "light on the web" is a ratchet with a gauge.**
    - **The ratchet:** CI measures each example's code (wasm plus JS, release, brotli -q 11, without the page shell or
      assets) and fails when it grows; raising the number is a decision recorded with its reason, the rule chosen the
      same day for the hello cube's lines ([ai-first-api.md](ai-first-api.md)).
    - **The gauge:** at most 150 KB of code for the hello cube, about Three.js's whole WebGL library minified (153 KB),
      with room for kyoten's core, a renderer and one C library above the WebGPU binding's 16–23 KB
      ([../research/web-baseline.md](../research/web-baseline.md) § Candidate budgets). It is tightened once the hello
      cube first builds and is measured. A gauge shows growth, and never holds a slice back: "the gauge is just a budget
      we want to identify growth" (the owner, 2026-11-20, [rendering.md](rendering.md) § Decided, GFX-1's step 4, when
      `@kama/graphics`' cube measured 158.7 KB as a player gets it, on a stand-in; its ratchet, built since, holds 169.1
      KB, 6.8 KB of it the goldens' file packager until kama's KY-63). It is arbitrary, and likely raised: "we likely will
      increase the guage and determine if there is something that can be done to lower and get back into range"
    - **Measured** (2026-12-05): the hello cube's first build is 342,514 B, 2.3 times the gauge ([examples.md](examples.md)
      § Decided, A1's built entry, with each lever measured alone). **Size never costs a feature or speed** (the owner,
      answering (A), keep 150 KB as the target: "as long as A doesn't artificially limit us I'm ok with that for now. It
      is good to be mindful and try to stay small, but if that isn't possible I don't want to nerf features or
      negatively impact performance"): a saving is taken only when measured to drop no feature and to cost no speed, a
      frame's or a load's, so building the whole program for size (`-Oz`, 58 KB, at 2.2 to 11 times kama's checked
      operations' time) is not one. KYR-80 is that work.
    - **The gauge's basis was wrong, so its peer is re-asked** (the owner, the same day: "Three.js is NOT an engine",
      "it is a general purpose web graphics library", "our fair comparison would be kama graphics which is our kama
      analog to Three.js"). The 150 KB held an engine and its game to a graphics library alone. Three.js's peer is
      `@kama/graphics`: its cube, the whole program as a player gets it, is 189.0 KB beside Three.js's whole
      libraries, minified and untrimmed, 249.5 KB for WebGPU and 153.4 KB for WebGL
      ([../research/web-baseline.md](../research/web-baseline.md)). The cube's figure holds its runtime too, kama's,
      `@kama/gpu`'s and `@kama/window`'s, "all required to run kama graphics so I'd say that is fair to compare to what
      is required to run Three.js in full" (the owner). Both sides are minimized: the release wasm has no custom
      section, so no names and no debug information, at `-O3`, and its JS is Closure's, as Three.js's was terser's,
      each then measured at brotli 11 (checked on the hello cube's build, 2026-12-05).
    - **Each peer measured as its peer is, asked again and answered** (the owner, the same day, "1 A, 2 A"):
      1. **`@kama/graphics`' cube is compared with the same cube on three.js,** measured that day: on r187's
         `WebGPURenderer`, bundled by three.js's own tools (Rollup and terser), **172,827 B**, the cube keeping 69% of
         the library; 182,115 B by esbuild; 103,605 B on `WebGLRenderer` ([../research/web-baseline.md](../research/web-baseline.md)
         § 1). `@kama/graphics`' 188,951 B, its runtime in, is 9% more. That cube is its comparison, reported beside its
         ratchet and never failing (`@kama/graphics`' GFX-20).
      2. **The hello cube keeps its ratchet alone for now,** since no engine's figure is measured yet: "I don't think
         we have a fair comparison yet... but we probably could consider one per platform? Unity and Unreal on native
         for example, For web it would likely be A Three.js web app or babylon.js?" The same game built with an engine
         on each platform, measured as that engine ships it, is KYR-81, after the FPS work; the 150 KB is retired as
         the hello cube's gauge.
    - **The free savings first:** Closure (4.6 KB on the triangle; kama's release build does not run it, KY-6),
      `ENVIRONMENT=web`, and kyoten's own page shell (emscripten's is 12.9 KB).
    - **Assets get a budget of their own,** rendering question 6 and KYR-10's.
  - **Question 5: native's gains are mostly invisible to a game.** The engine uses them behind the same interfaces:
    threads without COOP/COEP, raw UDP in the net module (WebRTC or WebSocket on the web), files. Where a game must
    know (pointer lock, a file dialog, haptics), it asks for a capability at run time, spelled at target-platforms
    question 3. **The simulation never branches on a capability:** one may shape Input and Output, since two machines
    in one match differ, and a file a player opens enters as recorded I/O.
  - **Question 6: the renderer is designed around the number of calls.** KYR-5 measured an empty crossing at about
    5 ns, with the browser's WebGPU 60–70% of a call. The rules for rendering question 2: a few thousand draws a frame
    need no batching; about 10⁴ do (instancing, fewer state changes); 32-bit draw arguments, with shared buffers bound
    once; one `writeBuffer` a frame for per-object data; a JS-side command list only if calls still reach 10⁴ after
    that. Native is not uniformly cheaper, so designing against the browser does not penalize it.
- **2026-11-07, the owner: question 2, the web thread topology.** "All sounds good to me so far."
  - **The evidence.** A probe in headless Edge 157 here (a page and a second origin served locally), a research agent's
    reading of the specs, MDN's browser-compat-data and release notes, and two claims checked at their source (the Fetch
    Standard's WebSocket rule, and Safari's missing `credentialless`):

    | Fact | Where |
    |---|---|
    | COOP/COEP does not block a cross-origin WebSocket: Fetch sets a `"websocket"` request's tainting to `"basic"`, and applies the CORP check only *"If either request's response tainting or response's type is "opaque""* | every browser; probed under `require-corp`, `credentialless` and none. kama's `tools/check-target.sh` says otherwise, which is KY-36 |
    | `credentialless` gives `crossOriginIsolated` and still loads a cross-origin image without CORP; `require-corp` blocks it | Chrome 96, Firefox 119, not Safari (browser-compat-data); `require-corp` from Safari 15.2. Probed |
    | WebGPU in a dedicated worker, rendering into an `OffscreenCanvas` the page transferred | Chrome 113, Firefox 141 on Windows (macOS on Apple Silicon from 145 and 147; Linux not yet in release), Safari 26. Probed |
    | `requestAnimationFrame` in a dedicated worker, which needs an owning window; emscripten's threads always have one | Chrome 69, Firefox 99, Safari 16.4 |
    | The Gamepad API is `[Exposed=Window]` | every browser |
    | A SharedArrayBuffer reaches an AudioWorklet, which writes it | probed; WebKit fixed its bugs here in 2022 |
    | emscripten's `PROXY_TO_PTHREAD` runs `main` on a pthread worker, and `OFFSCREENCANVAS_SUPPORT` transfers the canvas to it; emdawnwebgpu accepts a transferred canvas, and keeps its objects per worker | emscripten 6.0.13 and Dawn's source; no official document |
    | A hidden tab stops `requestAnimationFrame`, in windows and workers; Chrome checks page timers about once a second, and once a minute after 5 minutes hidden; worker timers are mostly not throttled | MDN; Chrome's documentation |

  1. **Two web builds, one engine.** Single-threaded is the default and threads are a switch a game turns on by
     measurement (frame-phases questions 7 and 8). The topology is the platform libraries' (question 1), below the seam,
     so a game's code is the same in both.
  2. **The single-threaded build runs everything on the page:** `requestAnimationFrame` drives frames, WebGPU draws on
     the page's canvas, and the DOM UI and Web Audio are used directly. It needs no headers, so it runs on any host and
     in any iframe.
  3. **The threaded build: the page is the browser's edge, and the game runs on workers.**
     - **The page thread** holds the frame source and visibility. Each frame it writes input events and the gamepad's
       poll into an input ring in shared memory, applies the DOM UI from a ring Output fills, and owns the AudioContext,
       whose worklet reads an audio ring in shared memory.
     - **kama's `main` runs on a worker,** as kama does for any build that spawns, since `Atomics.wait` throws on the
       page thread. It runs the step loop (Input's hand-off drains the input ring, then Update and Constraints) and
       Output's rendering through WebGPU into the canvas transferred at start. The loop returns to the worker's event
       loop each frame, so the worker's own `requestAnimationFrame` fires.
     - **The job pool's workers** take the parallel chunks.
     - **Why render on `main`'s worker:** the page stays free for input, layout and UI, so a long frame never delays an
       input event's timestamp; WebGPU objects belong to the thread that made them; and every engine that ships WebGPU
       supports it in a worker.
     - **Considered:** `main` on the page with workers for the simulation only (kama moves `main` to a worker anyway,
       and rendering on the page puts encoding back on the busy thread); and no threaded web build (the web capped at one
       core).
  4. **The hosting headers are COOP `same-origin` and COEP `require-corp`, the same everywhere,** the one pair that
     isolates in Safari too, with the WebSocket unaffected. kyoten's host sends `Cross-Origin-Resource-Policy` on every
     file it serves, and a game embedding a third-party image loads it with CORS. **Considered:** `credentialless`,
     friendlier but missing in Safari; choosing headers per browser by user agent is fragile. **COOP's cost:**
     cross-origin popups lose their opener, so OAuth and payment flows use redirects.
  5. **A threaded game also ships its single-threaded build,** and the loader picks one at start by
     `crossOriginIsolated`. Results are the same (parallel equals serial, and the same on every platform), so the
     fallback is only slower. It covers hosts that cannot send headers and embeds on other sites. Chromium's
     `Document-Isolation-Policy` (137) may later isolate an embedded game without its host; Firefox and Safari lack it.
  6. **Hidden tabs:** Output stops. A game's record chooses `"whenHidden": "Pause"` or `"Run"`. Running, the threaded
     build steps on the worker's timer; the single-threaded build steps as the throttled page timer allows and catches
     up through frame-phases' owed steps to a cap on return, past which networking resyncs (KYR-18). So a networked web
     game that must keep pace while hidden runs threaded.
- **2026-11-07, the owner: questions 3 and 8, UI and the headset.** "All of this sounds good to me." This closes the
  questions open in the spike; 7 waits for KYR-13.
  - **What was known.** `@kama/ui` is on the registry: the DOM on the web, and RmlUi natively through `@kama/rmlui`.
    the-mallow-man and cosmic-forge use it. Its known gaps are no native `<video>` or `<audio>` element (cosmic-forge's
    CF-9) and no native GPU canvas element (CF-22). For the headset, [xr.md](xr.md) records that WebXR exists only on
    the page thread, and that WebGPU in WebXR is experimental and behind a flag in the Quest browser.
  1. **One UI format everywhere, kyoten's UI profile:** the HTML and CSS that `@kama/ui` renders natively. The DOM
     renders it on the web, and `@kama/ui` natively. **The build checks every UI document against the profile,** so
     nothing that works only on the web slips in. A document marked web-only (a store page, say) is let through. **The
     profile grows as the native renderer does, never ahead of it:** RmlUi now, kyoten's own renderer later (KYR-16,
     the owner's direction of 2026-11-05). So a game's UI is the same HTML on both, which is what this question asked.
     - **Raster UI art is 9-sliced, so the profile includes CSS's `border-image`** (the owner, 2026-11-13: "a smaller
       square tiled asset that can be interpreted as a grid of 9 segments that each scale accordingly"). The browser
       renders it on the web (`border-image-slice` with `fill`, and `border-image-repeat`'s stretch, repeat, round
       and space), and the native renderer must render the same, which KYR-16 builds: RmlUi has a nine-patch decorator
       of its own rather than CSS's `border-image` *(from memory, not checked)*. A 9-sliced image comes at 1x and 2x
       (`image-set()`), its slices snapped to whole pixels so no seam shows. Vector UI stays CSS (borders, radii,
       gradients) and SVG. A 9-sliced sprite in a 2D layer or a world-space HUD is `@kama/graphics`' (its
       FEATURES.md, "Nine-slice sprites"; KYR-49).
  2. **Natively `@kama/ui`, no webview for games.** A webview ships a browser engine with each game (CEF, WebView2,
     WKWebView), adds a process, draws the UI off-screen and copies it into the game's GPU surface, is missing on
     consoles, and sits outside the budgets. It may still serve tools such as the editor.
  3. **UI is presentation plus input, and never touches the simulation.**
     - **Values flow out:** Output processors read the snapshot and write the values a document binds. In the threaded
       web build they travel over the UI ring (question 2).
     - **Events flow in as actions:** a click is an `Actions` field like a key's, entering at Input's hand-off and
       recorded. So a menu click replays, and an agent or a bot presses the same buttons a player does. Typed text is an
       action's payload.
     - **UI-only state** (the open tab, hover, a scroll position) is Output's own `"output": true` state, never saved or
       hashed. Anything that matters to the game, such as pausing, is an action.
  4. **UI documents are content.** They hot-reload, and DLC and mods layer them, so a mod can reskin the menus. **Every
     name a document binds is checked at build** against the generated names, the values it reads and the actions it
     sends, so `data-action="fastr"` is a build error as an action's typo already is. The binding syntax is for
     `@kama/ui` and KYR-16 to settle.
  5. **Accessibility:** the DOM gives screen readers on the web. RmlUi has nothing equivalent natively, as far as is
     known *(not checked)*, so native accessibility is KYR-16's to build, not an afterthought.
  6. **The headset is two platform implementations on the existing seam, not a third family.** Quest natively is the
     Android family with OpenXR, and the Quest browser is the web family with WebXR, with XR as its own package
     (KYR-31). What it needs is already decided: the frame source can be the headset's predicted display time
     (frame-phases question 10), a view's target can be an eye (components, 2026-11-06), controllers and hands are
     devices bound to actions (components question 7), and a pose enters at Input's hand-off, recorded like any outside
     clock (G12).
  7. **A WebXR build renders on the page thread,** where WebXR lives, so the single-threaded web build serves it first.
     A later threaded WebXR build would keep the simulation on workers and move only Output's rendering to the page.
     **Players reach Quest natively first,** through OpenXR on Android, once kama's installable app (KY-2) lands. The
     Quest browser serves development until WebGPU in WebXR ships without its flag, and the owner's Quest prototype
     (KYR-4) may revisit this with what it finds on the headset. This answers [xr.md](xr.md) question 1.
- **2026-12-08, the owner: question 7, CI, brought forward as KYR-13's first part** (the sixty-sixth session's question
  10, asked in full in the chat with wgpu's own CI read at its source; "C, build the hosted runners first. Kyoten and all
  of the packages are public open source repos so they can be pushed and gain CI as well.").
  - **Why now.** The owner's practice with kama: "we often will push to CI and then start the next session while we
    watch CI so we don't tie up the development with a build and fix whatever breaks in CI." kyoten had no CI, so every
    batch cost about three hours of this machine before a push, and slowed the session beside it.
  - **(C), the hosted runners first.** GitHub's hosted runners, Linux, Windows and macOS, each running `tools/test.sh` as
    it stands, its wasm legs and the pinned browsers with it; then the Mac Mini as a self-hosted runner for the legs only
    a real GPU answers, once the owner works on it. Rejected: the Mac alone, one platform and a machine that must stay
    on; and no CI, the suite run in the background here at this machine's speed.
  - **A software GPU where a runner has none,** as wgpu's own CI does (its `ci.yml`, read 2026-12-08): Mesa's lavapipe on
    Linux, Windows' own adapter, and Metal on GitHub's macOS runners; in a browser, the pinned Chrome for Testing on
    SwiftShader, as the gate already runs it. A frame is held to bounds, never to bytes (the tool's tests'
    `frame_check.kama`), so a software adapter's pixels pass where a GPU's do. Edge and Chrome as installed run as a
    player's, on a real GPU, so a hosted runner leaves them out by name, and this machine runs them before a readying
    until the Mac's runner does.
  - **What CI builds against is recorded.** The compiler by `.kama-version`, built at its commit; the repositories kyoten
    builds beside (`@kama/window`, `@kama/gpu`, `@kama/graphics`, `@kama/jolt`) and the example games by `.siblings`,
    their commits, which a run checks out beside kyoten. The gate warns when a checkout here differs from it, as
    `tools/kama` warns of the compiler. A stopgap for the packages until they publish, when `kama.lock` pins each by
    its version.
  - **The practice it changes** (AGENTS.kyoten.md § Rules, once CI first runs green): before a push, each commit's own
    cases, red first, then green, then its mutations, and the smoke (the engine's and the tool's tests natively, in
    debug); CI runs the whole suite on `main`'s newest commit, on every leg, the next session starts while it runs, and
    a red run is fixed first. A bump runs the smoke alone and leaves the rest to CI. The packages gain CI the same way,
    each running its own suite. **Written into AGENTS.kyoten.md § Rules** on 2026-12-09, when kyoten's CI first ran
    green on every leg (`fe74319`).
  - **The latest run is what matters** (the owner, 2026-12-08, seeing four runs at once: "I'm betting it is waiting on
    machines and we shouldn't be greedy", then "kama replaces and I think we should too for now... the latest run is
    what matters"). A push to `main` cancels the run before it, as kama's CI does (its `ci.yml`) and Godot's (its
    `runner.yml`, read 2026-12-08), so one run holds the shared runners at a time, and a red run's cause is among the
    commits since the last green one. Its cost, for now: a gate of hours finishes only once no push follows it for
    that long. Waiting instead, a push while the gate runs held until it ends (Bevy's spelling), was proposed and set
    aside. A change to docs alone runs nothing, since the gate reads no doc.
  - **Each project's CI builds its own pinned kama, and no other** (the owner, 2026-12-08, question 11 of the
    sixty-sixth session: "I would like to minimize CI time as much as reasonable... We should only test against the
    bumped kama version for each project."). Each package gains a `.kama-version`, as kyoten's, moved by each bump,
    and its CI builds that commit, as Go's `toolchain` line and Rust's `rust-toolchain.toml` name the exact compiler a
    project builds with. Set aside: a second job at the oldest kama a package's `kama.json` declares, as tokio's
    `minrust` job and serde's old-compiler jobs test theirs (read 2026-12-08), which would make that declared minimum a
    checked one; and kama's latest release, which turns a run red with nothing in the package changed.
  - **A package declares the pin as its oldest kama, raised at each bump** (the owner, 2026-12-08, question 12: "B,
    raise it to the pin with each bump. We can revisit later when we decide we are stable enough to go with min
    versions. right now we are moving fast and could break things."). The bump's commit in a package moves its
    `.kama-version` and every one of its manifests' `"kama": ">=…"` to the same version, so what a package declares is
    the compiler its CI passed on, as kama's guidance asks ("Raise it in the same commit that starts using a newer
    feature"). Set aside for now: each minimum left as written, which nothing tests; and raised only when a package
    publishes. Revisited when the packages are stable enough for a real minimum, with a job testing it.
  - **The browser legs run on one runner, not on each** (the owner, 2026-12-08, question 14 of the sixty-sixth session,
    asked when the first runs found Firefox with no WebGPU on Linux: "Doesn't linux browsers support WebGPU? I really
    don't mind the browser test running on a different OS if needed. we shouldn't need to run the browser test on each
    OS if that is what we are doing."). Linux's browsers offer WebGPU only in part: Chrome turned it on by default
    there for Intel's Gen12 and later in 144 and NVIDIA's on Wayland in 147, other GPUs behind a flag, and Firefox's
    stable releases still leave it off on Linux (`dom.webgpu.enabled`), on in Nightly (read 2026-12-08); a hosted
    runner has no GPU besides, so Chrome draws there only on SwiftShader, by its flags. The first runs agree: no
    `navigator.gpu` in Firefox 160 on Linux, Chrome for Testing aborting there (exit 134), and no adapter in either
    browser on the Windows runner. **macOS's runner runs them,** the one where both pinned browsers drew kyoten's
    every page leg on `805949e`, with a GPU (Metal) and an audio output, which `@kama/audio`'s web device needs; the
    owner's word was any one runner, so this choice is open to their objection. Linux and Windows run the native legs
    and wasm under node, the browser legs left out by a named switch, each skip printed, and the macOS leg fails if it
    skips one. Edge and Chrome as installed still run on this machine before a readying. Its cost: a run whose macOS
    job is not given a runner, as happened several times on 2026-12-08, has no browser leg until a re-run or the next
    push. Revisited when a Linux runner's browsers draw, since Linux's runners are the plentiful ones. The packages'
    CI does the same.
    **Built** (the sixty-seventh session): the switch is `KAMA_BROWSER_LEGS`, read by `tools/browsers.mjs`. `0` leaves
    every browser leg out, `run` naming none (exit 4) whatever is pinned or `KAMA_BROWSER` names, and the gate prints a
    skip line for each leg (spin and bare, the hello cube, fps); `1` holds them to run, `run` exiting 5 with an empty
    list and the gate failing, as it does with no `emcc` to build their pages; unset, a machine runs the browsers it
    has; any other value is refused (exit 2), so a typo never reads as unset. CI sets it per leg, `0` on Linux and
    Windows, `1` on macOS, where alone the pinned browsers are fetched and each runs a page first. The gate's
    `browserLegs` reads it, held by 11 crafted cases on a folder with one pinned Firefox and an empty one, and a
    guard fails a run whose named browsers reach no count. Beside it, `tools/fetch-browsers.sh` takes its folder from
    `tools/browsers.mjs dir`, since under msys2 its `$HOME` was msys2's own, where nothing looked (2 cases). 13
    mutations, each caught.
    **One exception** (the owner, 2026-12-26, "Linux for this package (Recommended)"): `@kama/image`'s browser legs run on
    Linux's runner. They ask a browser to decode a JPEG and need no WebGPU, which is why the others left Linux; its
    runners are the plentiful ones, where macOS's dropped several jobs that week; and both pinned browsers decode with a
    libjpeg-turbo of their own on every system.
  - **No machine of the owner's is a CI runner; each runs the full suite when needed** (the owner, 2026-12-08,
    question 15 of the sixty-sixth session, asked when the Linux box, always on with an RTX 4090, was proposed as a
    self-hosted runner: "non of these boxes should be considered CI runners... But they CAN run the full suite when
    needed to test as we go especially if the CI run fails."). CI is GitHub's hosted runners alone. This sets aside
    (C)'s second half above, the Mac Mini as a self-hosted runner for the legs only a real GPU answers, and with it
    KYR-13's second part. What a hosted runner cannot run, a real GPU and Edge and Chrome as installed, runs in a
    machine's own full suite: to reproduce and fix a red CI run, to test as the work goes, and before a readying. The
    Windows box, the Mac and the Linux box each can.
- **2026-12-09, the owner: the gate's time and a web build's line endings** (the sixty-seventh session's questions 5 to
  7, each asked in full in the chat).
  - **Measured first** (question 5: "yes we can break tests into more parallel tasks or multiple runners if that makes
    more sense", then "I don't want trial and error"). On `fe74319`, CI's first run green on every leg, the tool's tests
    took 14,871 s of Windows's 16,195-second gate step, 8,040 of macOS's 9,563 and 5,290 of Linux's 6,769, one group
    after another in one program. The gate runs each group as its own process and step (`05a2268`), so a run gives
    each group's cost on each leg, and what follows is shaped from those numbers.
  - **The tool's tests in parallel, and a mutation on its own fixture** (question 7, "7 A"; the owner: "I'm all for
    optimizing our CI and test usage", and of mutations, "it sounds like mutations are granular and can be tested when
    we develop the particular test and isolated on running that test alone? why run the entire suite?"). Three parts:
    (1) the groups run several at a time on each runner, as kama's `run_tests.sh` runs its fixtures, each build on one
    core (`KAMA_BUILD_JOBS=1`), the schedule taken from CI's per-group times, since it can take no less than its longest
    group; (2) `--only <group>:<fixture>` runs one fixture's function with its own setup, and a case that needs only the
    generator's verdict asks `kyoten check`, compiling no C, so CI's runs are shorter too; (3) a commit's mutations each
    run on the fixture of the case they prove, widened to its group only when that case misses one, and after the push,
    the session moving on (the owner, the same day: "I would like to start pushing and getting things ready for the
    next session and working on the next tasks while we wait on CI. we burn hours of time waiting on builds"). The
    sixty-seventh session's 31 mutations each reran a 65-case group, about 15 minutes apiece, 2.5 hours in all.
    Mutations stay off CI: one proves a case once, as it is written, where CI checks the code on every push. Set aside:
    a job per group across runners (B), each building the pinned kama first, the owner having said a runner per
    platform is enough for now; and the tests as they are, mutations alone moved after the push (C).
  - **A web-size entry measures the JS with LF line endings on every host** (question 6, "6 A"; the owner: "I assume
    A means we go with LF only? I believe that is the standard for git correct?", then "So 6A is a stop gap until the
    kama gap is fixed?"). emcc writes a web build's JS with the host's line endings, CRLF on Windows (KY-79), and after
    brotli the two forms differ either way: kyoten's games' CRLF JS by 46 to 118 B more on 0.9.1103, `@kama/graphics`'
    cube's by 13 B less, so an entry written on one host failed on another with nothing changed. `tools/web-size.mjs`
    turns CRLF into LF before it measures, so a build measures one number on every host, the one a build on Linux or
    macOS ships, LF as git stores text. **A stopgap:** a build made on Windows still ships CRLF until KY-79's fix,
    kama passing emcc `--output-eol linux`, makes every build LF, and the conversion goes with it. Set aside: the
    larger of the two forms by hand, each build made and measured twice (B); and an entry per host (C).
  - **Built, part (2)** (the sixty-eighth session, `be069cb`): `--only <group>:<fixture>`, each fixture named by its
    folder, a group's setup run before the fixtures picked, `--fixtures` listing the 29 from the lines that run them,
    and an `--only` naming nothing the program has refused before anything runs. Every fixture ran alone, green. **No
    case qualified for `kyoten check`:** each of the tool's tests' 33 `kyoten build` and `run` calls feeds a case that
    reads what only the built program gives, its output, its exit at load or its frame. **The stopgap of question 6 is
    not built:** kama 0.9.1104 (`9498693b`, the same day) passes emcc `--output-eol linux`, KY-79's fix, so the bump
    to it is asked in its place (the sixty-eighth session's question 2).
- **2026-12-09, the owner: kyoten bumps to kama 0.9.1104, KY-79's fix, in place of the LF stopgap** (the sixty-eighth
  session's question 2, asked in full in the chat; the owner: "2 A"). kama 0.9.1104 (`9498693b`) passes emcc
  `--output-eol linux`, so a web build's JS and HTML end their lines in LF on every host and a web-size entry measures
  one number wherever it is built, which question 6's stopgap was to give. **(A), chosen:** the bump is the next
  session's first commit, its own, the smoke here and CI the rest, as a bump runs; KY-79 closes with it, the stopgap is
  never built, and the hello cube's and fps's web-size entries for emcc 7.0.4 are written on it. Set aside: (B) the
  stopgap built anyway and taken out at the bump; and (C) staying on 0.9.1103, an entry holding the larger of the two
  forms by hand meanwhile.
- **2026-12-09, the owner: the bump goes to kama's newest, past 0.9.1104** (the sixty-ninth session's question 1, asked
  in full in the chat at its start; the owner: "A: 0.9.1110"). Since that answer kama shipped six versions past
  0.9.1104, two of them fixes of kyoten's gaps: 0.9.1109 (KR-491, `cb2f5c64`) gives every `kama query --json` answer an
  `imports` map, each package's name for each package it can import, KY-80's ask; and 0.9.1110 (KR-492, `109a5274`)
  gives `Quat.fromMat3`, `Quat.fromMat4` and `Quat.nearestTo`, the rotation of a matrix's polar decomposition, KY-81's
  ask. **(A), chosen:** one bump to kama's newest, KY-79 closed by it, KY-81's stopgap never written (components.md §
  Decided, 2026-12-09), and KY-80's stopgap, the tool's `unscoped`, kept until the tool reads `imports`, a side item of
  KYR-13's. Nothing else in the range touches kyoten or its four packages by path: no `out` argument (KR-494, KR-495),
  `Arena` (KR-493), `@onPanic` or `EXPORTED_FUNCTIONS` (KR-488) is named in them. **The pin is 0.9.1111** (`6e2992f4`),
  which shipped while it was being made: 0.9.1110 and one driver fix, a packager kama starts on Windows quoted (a target
  with a packager, which kyoten has none of), taken as kama's newest, which (A) asked for. Set aside: (B) 0.9.1104 as
  decided, then a second bump before KYR-62 reads a rotation from a place; and (C) 0.9.1104, with kyoten's own
  quaternion from a matrix as the sixty-eighth session's answer to question 3 had it, to be taken out at the next bump.
- **2026-12-12, the owner: `@kama/gpu` and `@kama/window` from the registry, `@kama/graphics` and `@kama/jolt` by path,
  until kama's overrides reach a whole graph** (the seventy-fourth session, asked in full in the chat; the owner first:
  "Kyoten will likely be working on these packages I believe correct? if so we probably need to keep our local versions
  until they become more stable?", then, of what overrides cost: "My concern is iteration time. If we have to wait for
  releases each time that can be a problem if those packages are not mature enough for our needs", and "yes, go with
  A"). The four packages published 0.1.0 on 2026-12-12, from the Mac, and `@kama/graphics` 0.1.0 names `@kama/gpu` and
  `@kama/window` `^0.1.0` from the registry. kama refuses one package named by a path in one manifest and by a range
  in another, so the engine can no longer name those two by path.
  - **(A), chosen.** The engine and its tests name `@kama/gpu` and `@kama/window` `^0.1.0`, as `@kama/graphics` does,
    and each program's `kama.lock` pins them. `@kama/graphics` and `@kama/jolt`, which no package names by a range,
    stay by path at the commits `.siblings` records, so kyoten changes them as it goes: 13 and 5 commits of their
    sources in the two weeks before were kyoten's. A change kyoten needs in gpu or window waits for a release, a 0.1.x,
    which `@kama/graphics` needs of them anyway; gpu's sources had 7 such commits in those two weeks, window's none.
    `.siblings` keeps all four: the workspace lists them, for editing across them, and CI takes wgpu-native and DXC
    into kama-gpu's `third_party/`.
  - **Set aside, (B).** All four by version, each local through `kama.local.json`'s `overrides`, kama's way of building
    on a checkout (its packages.md § Local overrides). kama applies an override only to a dependency the program
    itself declares (KY-82), so every program on the engine, 33 here and each example game, would name `@kama/gpu`
    and `@kama/window` in its own `kama.json`: a game's manifest naming the engine's internals, moving with each of its
    majors, and free to import `@kama/gpu`, which kama refuses while no game declares it. Cargo's `[patch]` and Go's
    `replace`, which kama names as its models, reach the whole graph from the root.
  - **Once kama fixes KY-82,** all four by version, each local through the overrides at the root that kama ships, and
    `.siblings` records the checkouts they name. KY-82 was readied for kama's session the same day, at the owner's word
    ("can you get a kama gap ready so I can have this kama take it on?"). Until then, a change kyoten needs in gpu or
    window before its release is (B) for the programs that need it, or a 0.1.x first.
- **2026-12-13, the owner: one bump, to the kama that fixes KY-83, which carries KY-82's fix** (the seventy-seventh
  session, asked in full in the chat; the owner: "B: one bump later"). kama 0.9.1134 (`51fd156d`, KR-517) fixes KY-82.
  An override in `kama_workspace.local.json`, or in a project's `kama.local.json`, now reaches its package anywhere in
  the graph, at a version every range on that package admits. Step 4 of KYR-62's second part needs kama to report a
  field's type (KY-83; components.md § Decided, 2026-12-13), so a second bump was coming either way.
  - **(B), chosen.** One bump, to the kama that fixes KY-83. Then all four packages by version, as the entry of
    2026-12-12 decided, in a commit of its own. Meanwhile CI on `15082f3` runs to its end, the first run since `38ade4f`
    to carry Windows' gate that far. Nothing kyoten needs in `@kama/gpu` or `@kama/window` is waiting on the switch.
    If kama has not reached KY-83 by a session's end, a bump to 0.9.1134 is asked then.
  - **Set aside, (A).** 0.9.1134 at once, pushed when Linux and macOS were green, cancelling Windows' gate, then a
    second bump for KY-83.
- **2026-12-13, the owner: how every project here reaches the four checkouts, and the range the engine names for
  `@kama/graphics`** (the seventy-eighth session, the switch's first two questions, asked in full in the chat; the
  owner, of the first: "how do they not relate to the checkout?", then "1 A"; of the second: "I thought the ENTIRE
  point of the override is that a developer can track a local checkout as an override?", then "If 2 B is the
  production answer you can do that"). With an override the build uses the checkout and nothing else. kama 0.9.1136
  reads one at install, for the project installed, from its own `kama.local.json` or from `kama_workspace.local.json`,
  and the second only for a project the workspace lists (KR-517). Probed on 0.9.1136 (`.scratch/s78/ws`): a listed
  project installed on its own takes it, one nested inside another member or matched by a folder's glob too; one the
  workspace does not list takes none and resolves the registry's copy; an optional glob matching nothing is accepted;
  and the lock never records the override. 44 projects in kyoten's checkout are not listed: the engine's tests, Jolt's
  adapter's tests, the tool's tests and its 36 fixture games, the gate's four fixtures and the hello cube, each a kama
  project of its own that depends on the engine by path.
  1. **Every project in kyoten's checkout is listed in the workspace, (A), chosen.** `kama_workspace.json` lists
     `engine/tests`, `physics_jolt/tests`, `tools/kyoten/tests`, `tools/kyoten/tests/fixtures/*`, `tools/fixtures/*`
     and `templates/*`, and `examples/games/*` as optional, so one gitignored `kama_workspace.local.json`, written from
     `.siblings` by `tools/siblings.sh`, points every project here at the four checkouts, on each machine and on CI
     after its checkout. The workspace lists folders of games by glob and names no game, and the engine still names
     none, so architecture.md's entry of 2026-11-01, "lists only `engine` and names no game", holds in that sense alone.
     It is kama's own way, as Cargo's `[patch]` at a workspace's root reaches its members. The workspace is also the
     editor's rename scope, so renaming an engine API reaches every fixture and the hello cube.
     - **Set aside, (B):** a gitignored `kama.local.json` beside each of the 44 and in each example, written by the same
       script: dozens of files, a new fixture without one building on the registry unless a guard caught it, and the
       file a developer keeps their own settings in. **(C):** a kama gap for an override reaching every project below a
       folder, as Cargo's `.cargo/config.toml` `[patch]` does, which asks kama to reverse KR-517's ruling, with (B) as
       its stopgap.
  2. **`@kama/graphics` is 0.1.1, unpublished, and the engine names `^0.1.1`, (B), chosen.** The engine calls
     `Renderer::layout`, kama-graphics `91aa54b`, one commit past its 0.1.0; gpu, window and jolt are each their 0.1.0.
     kama-graphics' manifest says 0.1.1 and the override stands in for it: probed, a lock then records no entry for it,
     and an install without the checkout is refused naming the range (`no registry version satisfies "^0.1.1"`), where
     `^0.1.0` would lock a release the engine does not build on. It is the Cargo book's recipe, read at source
     (*Overriding Dependencies*, "Working with an unpublished minor version"): a dependency on the version required
     once it is published, provided by `[patch]` until then, and "Once 1.0.1 is published on crates.io the `[patch]`
     section can be deleted". 0.1.1 is published with the package's next release; a later change the engine calls
     before a release raises the version the same way. A checkout on another machine that has not written the override
     file is refused the same way, and the gate names the command that writes it.
     - **Set aside, (A):** publishing 0.1.1 first, which holds kyoten's change on a release. **(C):** `^0.1.0`, a range
       the engine does not build on, which only the override hides.
- **2026-12-13, built: the four packages by version, every project here on their checkouts** (the seventy-eighth
  session), as the entry above's two answers shape it, on kama 0.9.1136.
  - **The workspace lists every project in kyoten's checkout:** `engine/tests`, `physics_jolt/tests`,
    `tools/kyoten/tests`, `tools/kyoten/tests/fixtures/*`, `tools/fixtures/*`, `templates/*` and, optional,
    `examples/games/*`, beside the engine, the tool, physics_jolt and the four packages. `kama pkg install
    kama_workspace.json` installs the 52 in about a minute here.
  - **`lostdep` sits beside the fixtures, in `tools/kyoten/tests/uninstallable/`:** its dependency `nowhere` is gone on
    purpose, and a workspace's install stops at a member it cannot install (probed: `path dependency 'nowhere' not
    found`, exit 1, the members after it left uninstalled), so the glob over the fixtures cannot hold it. Its case
    runs the tool on its new path, the same command, and `misread`, its other dependency, is named at its own.
  - **The engine names `@kama/graphics` `^0.1.1`** (kama-graphics `94a8f43`, its manifest at 0.1.1, unpublished, its
    `AGENTS.graphics.md` saying why), and `@kama/gpu` and `@kama/window` `^0.1.0` as before. physics_jolt names
    `@kama/jolt` `^0.1.0`, and so does the `jolted` fixture, whose refusal names the dependency, not its path, since
    kama refuses one package named by a path and by a range in one graph.
  - **`tools/siblings.sh overrides`** writes `kama_workspace.local.json`, an override for each package `.siblings`
    records whose checkout is here, a library by its manifest, with the path the record gives it; an example game is
    a program and is never overridden. A file already there is left as it is when it overrides each, and refused,
    naming each it misses, when it does not, so a machine's own overrides are never lost. **`overridden`** fails,
    naming the command, unless the file overrides each package with its checkout, however it is spaced and whatever
    else it overrides. The gate runs it beside `check`, before its first install, and CI runs `overrides` after its
    `checkout`. A checkout on another machine that has not run it fails the gate saying so, and `kama pkg install`
    refuses graphics' range on its own (`no registry version satisfies "^0.1.1"`).
  - **Tested:** the gate's siblings step holds 9 new crafted cases beside its 10, red first on the script as it was,
    each refusing the unknown command. 14 mutations, each caught, the script restored byte for byte after each: an
    example overridden, a package not checked out kept or not noted, the file read line by line, the path not held,
    a name and path matched as patterns, which a sharpened case catches (an override to `xx/lib` matching `../lib`
    as a pattern), a file there written again or let through missing one, no comma between overrides, nothing to
    override still written, no file let through, a missing override let through, no package still needing the file,
    and `overridden` wired to `overrides`. One first hit `check`'s copy of the note, the same text; aimed at
    `packages`, 7 cases catch it.
  - **The locks:** graphics leaves every lock, the override standing in for a version not yet published; jolt is
    locked at the registry's 0.1.0, its checkout a drop-in for it; gpu and window are as before. Five projects never
    installed on their own get a lock: the fixtures `glow`, `misread`, `tiers` and `wired`, libraries other fixtures
    name, and the gate's `page`. fps's and vr's change in their own repositories.
  - **Every package links to its checkout** in each project read, the `spin` fixture, the hello cube, fps and Jolt's
    adapter's tests, and `@kama/image` to the store, since no line of `.siblings` records it.
  - **The smoke, on the switch:** `kama check` on the engine, its tests and physics_jolt, and `kyoten check` on the
    engine; the engine's tests, 1,317 natively in debug; and the tool's 12 other groups natively, 550 cases, none
    failed. fps's group was stopped once the owner asked for fewer runs ("I want to minimize unnecessary test runs and
    suites as much as we can"): it had played every fps case on the root form that afternoon, and the switch changes
    only where the same package sources are read from. `lostdep`'s three cases pass from its new folder, and
    `jolted`'s on the range.
  - **Web code moves not a byte:** the hello cube measures 358,360 B and fps 625,482 B at `--release` on emcc 7.0.4,
    each its record to the byte, gpu and window read from their checkouts where the store's copies were.
- **2026-12-13, the owner: the checks before a push chosen by what a commit touches, CI still running everything, and
  the tool's groups spread across CI's runners** (the seventy-eighth session's answers 2 and 3, asked in full in the
  chat after the owner's question: "I want to minimize unnecessary test runs and suites as much as we can so we can
  iterate as fast as we can").
  - **Before a push, the checks of what the commit touches** (answer 2: "yes your rec assuming CI still does
    everything and we just selectively run tests during development"), natively in debug, as path-filtered CI picks
    what to run (Nx's affected projects, Bazel's targets): docs alone, none; a game's own repository, that game's
    group; the tool, the tool's tests; the engine or `physics_jolt`, its own tests and the tool's, since every fixture
    game links the engine; a manifest, a lock or a bump, the smoke, the engine's and the tool's tests, as before. Code
    that reaches a game's web build has its web size measured, since the smoke builds no web code, and a browser or a
    release leg runs before a push only when the commit is about it. CI runs the whole gate on every push, unchanged.
    What it costs: a break outside what a commit touches is found by CI hours later, and a red run is fixed first.
    Before it every push ran the smoke, and step 5 (components.md § Decided, 2026-12-13) ran fps's 102 cases in three
    browsers besides. AGENTS.kyoten.md § Rules says so.
  - **The tool's groups spread across CI's runners, brought forward before KYR-82** (answer 3: "Sounds reasonable if
    we can break them up well... the biggest issue has been mac runners are scarce"). A run answers a push in 3 h 14 min
    on macOS, 3 h 18 min on Linux and 3 h 56 min on Windows, one job a platform running the gate end to end: on
    `ff266db` the gate step was 188 minutes on macOS, 194 on Linux and 230 on Windows, most of it the tool's tests. The entry of 2026-12-09 set
    a job per group aside (its B), a runner a platform being enough then, and decided its part (1), the groups several
    at a time on each runner, not yet built. Now Linux's and Windows' legs may spread across jobs, while macOS's
    runners, scarce and shared by every repository of the organization, are asked for as few as the split allows, its
    runner's cores used first by part (1). The split is shaped from each group's measured time on each leg, and asked
    at its start with those numbers.
- **2026-12-13, the owner: the gate dealt to jobs on every platform, Windows three, Linux two and macOS two, a start
  to be cut back if it holds too many runners** (the seventy-ninth session, asked in full in the chat with the numbers
  below; the owner: "A sounds like a good start... but we may have to tone it down a bit if that is too many
  runners."). Each group's time on each leg was read from the gate's step-times notices on `ff266db` and `15082f3`:
  on `ff266db`, in minutes, Windows, Linux and macOS, the engine's half (its tests and Jolt's adapter's, every leg)
  28, 30 and 21; `example` 60, 16 and 39; `staged` 25, 24 and 18; `requires` 25, 29 and 14; `spin` 22, 22 and 15;
  `browser`, on macOS alone, 23; `template` 12, 10 and 18; `schedule`, `physical` and `bare` 35, 37 and 23; `drawn`,
  `refusal`, `fence` and `hooked` 12, 13 and 10; the tool's build and the steps after it 10, 11 and 8; the gate 230,
  193 and 188. Linux's gate on `15082f3` was half that on every step, 6,692 s, so the shape is taken from the slower.
  GitHub gives a public repository's runner 4 cores and 16 GB on Linux and Windows and 3 M1 cores and 7 GB on macOS,
  and an organization on its Free or Team plan 5 macOS jobs at once, shared by every repository (GitHub Docs,
  *GitHub-hosted runners* and *Actions limits*, read 2026-12-13).
  - **What decided it:** a push is answered when its slowest job ends, and macOS's is 188 minutes, so splitting Linux
    and Windows alone leaves the answer at about 3 h 10 min. Two macOS jobs of about 100 minutes hold the same runner
    time as one of 188, two runners at once for half as long. Part (1), the groups several at a time on one runner, has
    a gain no number measures yet, since kama already builds on several cores and WARP draws Windows' frames on the
    same CPU, and it needs a rule first: the `browser` group builds and runs the `spin` and `bare` fixtures, the folders
    the `spin` and `bare` groups write, and spin's own cases rewrite its sources.
  - **(A), chosen.** One job a platform becomes several, each group in one of them. Windows: (1) `example` and `spin`;
    (2) the engine's half and the steps after the tool's tests, `staged` and `template`; (3) the rest, about 90, 79 and
    81 minutes. Linux: (1) the engine's half and the steps after, `requires`, `example` and `template`; (2) the rest,
    about 98 and 105 minutes. macOS: (1) the browser legs, `example`, `browser` and `template`, with `bare`,
    `refusal`, `fence` and `hooked`; (2) the engine's half and the steps after, `spin`, `schedule`, `requires`,
    `drawn`, `staged` and `physical`, about 99 and 98 minutes. A push is answered in about 1 h 45 min where it took
    3 h 56, with 7 jobs where it had 3, two of them on macOS at once. Part (1) comes after it, measured on CI, to shorten
    each job, and macOS back to one if it can.
  - **Cut back if it holds too many runners:** each job is a line of one list and an entry of ci.yml's matrix, so a leg
    loses one by merging two lines. Watched on the first runs: each job's wait for a runner, a macOS job given none, and
    kama's or the packages' runs queued behind kyoten's. The first cuts are Linux to one job, then Windows to two, each
    a commit with its numbers.
  - **Settled for the owner to object to:** one list, `tools/gate-parts.txt`, which the gate and ci.yml both read, names
    each job's groups, and a group in no job or in two fails the run naming it, so a new group never goes unrun; each
    job builds the tool itself, about 5 minutes, rather than waiting on one build shared between jobs; and each posts its
    own step times, from which a job that outgrows the others is shaped again by hand.
  - **Set aside:** (B) macOS's cores first, part (1) built before any split, one job a platform, its answer between
    about 1 h 20 min and 3 h 10 min until its first run measured it; and (C) Windows four jobs, the `example` group's 60
    minutes alone in one, Linux three and macOS three, about 1 h 15 min, 10 jobs a push, 3 of them on macOS.
- **2026-12-13, built: the gate dealt to CI's jobs** (the seventy-ninth session), as the entry above shapes it.
  - **`tools/gate-parts.txt`** names, a line a job, the leg as ci.yml's matrix names it, the part's number and what it
    runs: the tool's tests' groups by the names `--groups` prints, and `engine`, the engine's half (its tests and Jolt's
    adapter's, natively and on wasm, debug and release, and the frame guard) and the gate's steps after the tool's
    tests (`kyoten check` on the engine, the ratchets, the hello cube's records and the example games). Windows has
    three lines, Linux two and macOS two, each job estimated at 80 to 105 minutes from `ff266db`'s times.
  - **The gate runs a part:** `KYOTEN_GATE_PART=<leg>/<n>`, which each of ci.yml's jobs sets from its matrix entry, runs
    that line alone; unset, as on a machine, the gate runs everything. Every job runs the gate's crafted cases, checks
    out and overrides the siblings, installs the workspace and builds the tool and its tests; the one holding `engine`
    runs the engine's half, the tests program's own cases and the steps after; each runs its own groups through
    `toolGroups`, and each frame-count check, fps's, the hello cube's, spin's and bare's, natively and in a browser, and
    spin's release build held to the engine's JS names, runs in the job holding its group. A part the list does not
    have, written otherwise than `<leg>/<n>`, written twice or running nothing stops the gate at its start, naming it.
  - **Guards, so a group never goes unrun:** `partsCover` fails a leg whose parts run a group twice or never, or
    `engine`, or name something that is neither, checked in every job against the tests program's own `--groups`;
    `partsMatrix` fails a part ci.yml's matrix runs no job for, a job for a part the list does not name, and two jobs
    for one part; and the gate's end fails a part holding `engine` that did not run both its spans, and one not holding
    it that ran either. macOS's two jobs both fetch the pinned browsers and run with `KAMA_BROWSER_LEGS=1`, so a group
    with a browser leg runs it in whichever job holds it.
  - **Tested:** the parts' functions are in `tools/parts.sh`, awk and POSIX shell for every runner's bash, sourced by
    the gate. 23 crafted cases beside `toolGroups`' 7: 18 red first on a stub that answered nothing, 4 passing on it by
    their nature (a part running none of the program's groups, a program naming none, and two lists that say nothing),
    and one added when a mutation went uncaught. 25 mutations, each run through the gate's own cases alone, the files
    restored byte for byte after each: each caught, X5 (a matrix's part number read as one digit) once a case for part
    12 was added, and a line's carriage return kept with msys's awk reading in binary mode (`-v BINMODE=3`), as Linux's
    and macOS's awk read, since in text mode it drops a line's CR as it reads (`a b\r` measures 3 characters). The
    part `windows-x64/1` run here, the browser legs left out, ran spin's 172 cases and example's 48 alone, then fps's
    native frames and spin's release JS held, the engine's half and the steps after skipped naming the part, in 868 s;
    a part the list lacks, or written `windows-x64`, stopped the gate at its start, naming it.
- **2026-12-25, shaped again: Windows' third part split in two** (the 101st session, as the entry of 2026-12-13
  settles it: "a job that outgrows the others is shaped again by hand"). On `d0ee8d0`, run 51811299297, Windows'
  third part timed out at the step's 330 minutes, still in `physical`, every case that ran passing. Its runner ran
  about twice as slow as the last green run's, on `8c093f2`: the tool built in 524 s where it took 188 s, `requires`
  took 8,178 s where it took 3,972 s, and `schedule` 1,698 s where 929. The code is not what slowed: here, at the
  session's head, `requires` took 2,650 s and `physical` 2,183 s, against 2,929 to 3,125 s and 2,189 to 2,848 s in the
  sessions before. On `8c093f2` the part took 2 h 56 min, more than half the limit, so a runner twice as slow passes
  it. Its groups' times there, in seconds: `requires` 3,972, `physical` 2,914, `refusal` 954, `schedule` 929, `bare`
  690, `drawn` 418, `fence` 324 and `hooked` 120. Part 3 keeps `requires`, `schedule`, `bare` and `browser`, about 93
  minutes, and a fourth part takes `physical`, `refusal`, `drawn`, `fence` and `hooked`, about 79, each with the
  tool's build, so each holds a runner about 3 times as slow. A push holds 8 jobs, one more. **Still to
  watch:** Windows' second part took 3 h 22 min on `d0ee8d0`, Linux's second 4 h 14 min, and Linux's first 4 h 38 min
  on `8c093f2`, each the next to shape, or to shorten by the entry of 2026-12-13's part (1), the groups several at a
  time on one runner.
- **2026-12-27, shaped again: macOS's two jobs made three, and why the gate grew** (the 105th session). On `82c934a`,
  run 52065272357, macOS's second part met the step's 330 minutes in `physical`, every case that ran passing, and its
  first took 317. The owner asked why the Mac takes so long, whether GitHub's queue is in the time, and whether to move
  to GitLab or Bitbucket or buy a Mac mini as a runner.
  - **The queue is not in it:** each of the run's 8 jobs started 0.1 minutes after it was made. GitHub's notice that
    macOS jobs may queue is printed on every run; what the shortage has cost is a job given no runner and dropped.
  - **macOS is not the slowest, step for step,** between Linux and Windows on most. In seconds, from the step-times notices, two weeks apart:

    | Step | macOS, `ff266db` to `82c934a` | Linux | Windows |
    |---|---|---|---|
    | `kama check` on the engine and its tests | 243 to 1,088 | 202 to 1,000 | 239 to 1,212 |
    | `requires` | 854 to 6,030 | 1,738 to 4,778 | 1,480 to 11,088 |
    | `physical` | 453 to over 3,512 | 864 to 3,079 | 685 to 5,741 |
    | `refusal` | 225 to 979 | 245 to 677 | 228 to 1,196 |

  - **What macOS alone carries is the browser legs** (2026-12-08, question 14): `browser` 9,081 s, and most of what
    `example` (5,401 s, 1,182 on Linux) and `template` (1,998 s, 737) take there, about 4 of its 10.8 hours.
  - **What grew on every platform is, in large part, kama's front end,** which each build and each check runs whole, on
    one core: `kama check` is nothing else, and the hello cube's takes 112 s alone on the Windows box, 749 MB at its
    peak. A stack sampled 28 times over a fixture game's check was writing a generic type's instance in 17. That game, 1,829
    lines of its own, becomes 193,148 lines of C, which clang then compiles. Filed as KY-100. A runner's other
    cores, two on macOS and three on Linux and Windows, wait through the front end, since the groups run one after
    another. Its share of a whole build on a runner is not yet measured, and is the first thing to measure for
    KYR-13's next part.
  - **Three jobs,** about 225 minutes each from these times: (1) `browser`, `template`, `bare`, `refusal` and `fence`;
    (2) `example`, `requires`, `schedule` and `drawn`; (3) the engine's half with `spin`, `staged`, `physical` and
    `hooked`. A push holds 9 jobs, three of the five macOS runners an organization has at once. **A stopgap:** what
    replaces it is KYR-13's groups several at a time on one runner, KY-100's fix, and the browser legs tried on Linux's
    runners. **Set aside:** four jobs, about 175 minutes, which leave one macOS runner to every other repository.
  - **Other hosts, read 2026-12-27 at their own docs, for the owner's question:** GitLab's hosted macOS runners are a
    beta for its Premium and Ultimate plans and its open source program, an M1 at 6 compute minutes a minute and an M2
    Pro at 12, where its free plan has 400 a month; Bitbucket's cloud runners are Linux alone, macOS only on one's own
    Mac; GitHub's M2 Pro runner costs $0.102 a minute, and larger runners are not free for a public repository.
  - **A Mac of the owner's:** the M4 ran the gate in 70.6 minutes at `fe74319` where GitHub's took 159, 2.25 times as
    fast. **The owner is to buy a new Mac mini as a development machine,** which some of the tests can be run on "instead
    of relying on CI for everything", not as a CI runner ("I wasn't suggesting it is a CI runner but another dev box we
    can offload tests to"), so their rule that no machine of theirs is a runner (2026-12-08, question 15) stands.
    GitHub's docs recommend self-hosted runners for private repositories alone, since a fork's pull request can run code
    on them, and kyoten is public.
  - **The owner's order: the gate's time first, then KYR-10's part 4** ("shorten the test runs first"), beginning with an
    audit of what it tests ("make sure we are not simply duplicating tests by having multiple 'games' tested"), then
    what can run in parallel ("We should also make what we can run in parallel on different threads yes").
  - **Against kama's own CI,** which the owner asked: kama's last two green runs held 617 and 691 minutes of runner time
    in 10 jobs, the longest 146 and 120 minutes (`47b53b19`, `45dd81db`), where kyoten's `82c934a` held about 1,610 in
    8, the longest stopped at 333.
- **2026-12-27, shaped again: Linux's two jobs made three** (the Linux box's session, as the entry above did macOS's). On
  `39f84a3`, run 52137024129, Linux's first part met the step's 330 minutes in its last steps, after every case it had
  reached had passed. The other eight jobs were green.
  - **Its runner was about twice as slow, in every step.** Against `82c934a`, whose Linux jobs were both green, in
    seconds: `physics_jolt`'s native tests 263 for 96, the engine's 1,290 for 545, `requires` 9,964 for 4,778, `example`
    2,257 for 1,182. The commits between are physics', and no step of theirs alone grew.
  - **Three jobs,** about 112 minutes each from `82c934a`'s times, 19,400 s in all beside each job's own build of the
    tool: (1) the engine's half with `template`, `example`, `bare` and `drawn`; (2) `requires`, `schedule`, `refusal` and
    `hooked`; (3) `physical`, `staged`, `spin`, `fence` and `browser`. On a runner as slow as this one that is under 4
    hours. Its second part had taken 4 h 36 min on `7fe5ddf`, so it was the next to meet the limit. A push holds 10
    jobs, three of them Linux's. **A stopgap,** as macOS's three are, and replaced by the same.
- **2026-12-27, the gate shortened: what the audit found, one build playing many runs, and the tool's tests several at a
  time** (the 105th session, on the owner's order above, and their word on reading its first findings: "We should be able
  to run multiple tests in a single 'game' as well so we dont' have to build each individually. we DEFINITELY need to do
  what we did with kama and split the work between processors and such").
  - **What the audit found,** from CI's step times on `82c934a` and a trace of two fixtures here:
    1. **The same check run twice:** the engine by `kama check`, by `fence:engine` and by `kyoten check` again; its tests
       checked by kama, then built by it; the tool's checked on every job; and fps checked by the gate after its tests.
    2. **One program compiled again and again.** `kyoten run` has kama analyze the whole program, write its C and link it
       each time, changed or not: a second run of an unchanged `physical` took 133 s, 118 of them kama's and about 2 the
       game's. `physical` did it 14 times, `staged` 9 natively, `spin` 7.
    3. **The engine asked about by every game.** What components and processors the engine holds takes kama 172 s of one
       core to answer, the same answer for each of some 25 fixtures. It was nearly all of what a fixture that is only
       generated cost: `hooked` took 98 s on Linux, 133 on macOS and 177 on Windows.
    4. **Five games built to be run once,** `requires`, `children`, `aimed`, `live` and `drawn`, each driving a world by
       hand from its own `main`.
    5. **The packages' C,** 262 of a game's 460 objects, compiled again by each fixture and by each of a fixture's builds,
       to the same bytes.
    6. **Pages built again for each browser and each run:** `browser` opens 8 pages 26 times, and builds 26.
    No two fixtures were found to hold the same thing under two names. What several do repeat is drawing on the page:
    `spin`, `bare`, `meshed`, the hello cube and fps each open their own there.
  - **Built:**
    - **Each check once,** `fence:engine` holding the engine's.
    - **One build plays every run that changes content alone.** A game reads its content as it starts, so the tests build
      it once a mode (`Setup.buildToPlay`) and run that program for each case (`play`), a fixture's own records holding
      every prefab its cases place. Of the 45 times the fixtures below had kama build a native program, 14 are left:
      `physical` 14 to 3, `staged` 9 to 2, `spin` 7 to 2, `modeled` 3 to 1, `meshed` 3 to 2, `filed` 3 to 2, and the five games'
      6 to 2. A game's builds of one mode are written at one path and each program moved aside, so the second reuses the
      first's objects, the packages' C among them.
    - **The five games are one,** the `worlds` fixture: a module and a file each, the program's argument naming the world
      to run, and the content's `app` written for it. Four orders between one world's movers and the next's are stated,
      since the tool refuses two processors that write one component unordered. The group `requires` is now `worlds` and
      `content` (`filed`, `modeled` and `meshed`), and `drawn` is gone into `worlds`. An entry elsewhere naming
      `requires:live` or the `children` fixture means that world.
    - **The engine asked about once a job,** before the units, its answer lent to each game as it is installed. The tool
      takes one only under the hash of the kama and the sources it was asked of. A unit that has kama asked again fails,
      `spin`'s own cases, which erase it, aside.
    - **The tool's tests several at a time** (`tools/pool.sh`), the entry of 2026-12-09's part (1): each fixture's cases a
      unit, its own process, as many at once as the machine has cores, and memory at 2,200 MB each, the longest first.
      Two units that build or write one folder never run together, the folders read from the manifests, a fixture's path
      dependencies among them. The compilers share the cores, at least two a build, since kama keeps no object at one.
      Each unit's output is printed whole as it ends, with the seconds it took, which CI's step times list. As kama's
      `run_tests.sh` does, but for its fifo: a pipe that outlives its writers has hung a suite under msys2 (KR-382).
    - **The packages' C objects kept between CI's runs** (`tools/objects.sh`), one archive a job: kama takes an object again
      only where its command, its compiler and the content of every file it read are what its stamp says, so one from
      another commit is compiled again where it must be. A stamp leaves out the system's own headers, so an archive is
      kept for each version of a runner's image. **A stopgap:** what replaces it is kama keeping a package's objects once
      for every project (KY-101), as Cargo, Go and Zig do.
    - **A unit says when it starts,** since it is printed only when it ends: one still running when CI's time limit stops
      the gate is named in the step times, with when it started. Built once the run below showed the limit is met.
  - **The run before it, 52137024129 on `39f84a3`** (the entry above, Linux's three jobs), with macOS's three for the
    first time: 234, 220 and 245 minutes, Windows' four 63, 148, 182 and 172, Linux's part 1 its 330 and part 2 223,
    about 1,820 in all. macOS's and Windows' steps took about what they had on `82c934a`, so it was Linux's runners that
    were slow. The steps part 1 never reached, the ratchets, the hello cube's and fps's records and vr's check, passed
    on macOS and Windows. **Linux keeps its three jobs with this gate,** `content` in `requires`' place and `worlds` in
    `drawn`'s, until its own times say it can lose one.
  - **Its first run, 52186062063 on `ed45c42`:** Windows' four jobs 89, 119, 66 and 76 minutes, 350 in all where the run
    before took 565, and Linux's three 163, 59 and 50. GitHub dropped macOS's three for want of a runner. Every fixture
    passed on both systems, and Linux's part 1 and Windows' part 2 ended red on one case of the gate's own:
    `--only staged:wrongstage`, which the gate ran before it asked kama about the engine. With no answer kept from an
    earlier run, as on CI's fresh checkout, the program asked, said so, and the case read a line too many. On a machine
    an earlier run's answer hid it. The gate asks first now, which also spares that case's own asking, about 3 minutes.
  - **Linux's and Windows' parts dealt again from that run's times,** by each group's share of the time its job's tests
    took, since several at once fill a runner: about 90 minutes a job on Linux and 85 on Windows, the job that runs
    `engine` holding little beside it. **Set aside:** a Windows job fewer, about 110 minutes each, since its runners are
    not the scarce ones. macOS's parts wait for a run that GitHub gives its runners.
  - **Measured by its run, 52210726625 on `67ac467`,** green on the eight jobs that got a runner: Linux's three 68, 63
    and 84 minutes, the longest 163 before; Windows' four 90, 101, 115 and 132, longer than dealt for and 438 in all
    against 350; and macOS's part 2, 157. Windows' job holding the engine's tests ran the debug ones 40% slower than the
    run before, the same tests, so runners alone move a job that much, and one run's times are no ground to deal
    Windows' again. Two of macOS's three were dropped again.
  - **fps's page opened once a leg, beside its native cases** (the 106th session). fps's tests are most of the time of
    the job that holds them, macOS's part 2 its last hour with nothing beside them. Two changes, no fact dropped:
    - **One run a browser and a mode, not two,** so 4 page builds where there were 8, since each `kyoten run` builds its
      page again. One script holds both runs' facts: W into the crate, which stops the player at its face; S back half a
      second; the mouse up. The crate then covers 17.6% to 20.3% of the frame and its middle is 72% to 75% of the way
      down, a place only a stopped player's head, tilted, sees it at. The same script is played natively, held to the
      same bands.
    - **The page's cases are a unit of their own,** `example:fps-page`, run beside `example:fps`. `kyoten generate`
      writes a stub into a game's `src/` as it runs, so two units never share a game's folder: the page's plays a copy of
      the game's own files, those git tracks or would, in `examples/games/fps-page`, where the workspace's glob covers it,
      emptied but for its build output when the unit ends.
    - **Checked here:** 60 cases natively and 30 on the page, in both pinned browsers, debug and release. A crate that
      collides as another of the kit's meshes covers 22.8% of the frame, or none of it, and fails the case.
  - **What it gives up:** a scenario of `physical`, or one of the five worlds, is no longer compiled as a game holding its
    own components alone, so code generated wrong only where a game has bodies and no meshes, say, is seen by
    `physical`'s own build, `worlds` and fps, and no longer by a build for each case.
  - **What stays, and what it waits on** (KY-100, KY-101): kama analyzing a whole program for each build; a page built
    again for each browser and each run, since a built page cannot be opened again; and each game compiling the
    packages' C for itself.
- **2026-12-13, the owner: `@kama/graphics` moves to 0.2.0, and kyoten names `^0.2.0`** (asked once `DirectionalLight`'s
  aim was built, rendering.md § Decided, 2026-12-13, since its `target()` shipped in 0.1.0: "0.2.0 now (Recommended)").
  Replacing `target()`/`targetMut()` breaks code written against 0.1.0, and kama's caret range admits a break only in
  the next minor before 1.0 (its `docs/packages.md`: "up to the next major, or the next minor/patch for `^0.x`"), so the
  version `[Unreleased]` is published as is 0.2.0. An override must hold a version every range on the package admits, so
  the engine and its tests name `^0.2.0` in the same push, and `.siblings` names the commit. Everything else since 0.1.0
  (`BufferGeometry` from attributes, the typed `BufferAttribute`, the glTF loader so far) only adds API. **Rejected:**
  keeping 0.1.1 until the next publish, which leaves `main` naming a version that would ship the break as a patch; and
  keeping `target()` deprecated beside `aim()` through 0.1.x, two ways to aim a light, against the owner's "replace".
