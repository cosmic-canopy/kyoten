# The example games, and the first vertical slice

**Status:** questions 1–3, the spike's, are decided (2026-11-07), and 5 on 2026-11-01; 4 and 6 wait for
KYR-29 and KYR-40.

## What the vision asks

- **Example and test games built to consume the engine.** The engine is never hard-coded to a particular game; it is
  the driver for games.
- **Each example is its own repository**, so the engine manager can offer them one at a time as projects a developer
  downloads to start from ([version-manager.md](version-manager.md)).
- **The first two examples: an FPS, and a VR game for Meta Quest.**

## What exists

- **[`kyoten-example-fps`](https://github.com/cosmic-canopy/kyoten-example-fps)** and
  **[`kyoten-example-vr`](https://github.com/cosmic-canopy/kyoten-example-vr)**: two repositories, each checked out
  inside a kyoten checkout as `examples/games/fps` and `examples/games/vr` (git-ignored here). Each is a standalone
  kama project that depends on the engine by path (`../../../engine`), and each prints its name and the engine
  version. Nothing else is built.
- **The peers' starting point:** both began from a playable JS prototype (FFD in 2D canvas, the-mallow-man in
  Three.js), and parity with it was the kama simulation's first exit criterion
  ([../research/peer-games.md](../research/peer-games.md) § 7).

## The questions

1. **What does each example prove?** *(Decided 2026-11-07, below.)* An FPS exercises first-person input at high rates, a
   fixed simulation with interpolated rendering, hit detection (Constraints), audio, and naturally networking. VR on
   Quest exercises a headset's frame timing, stereo rendering, tracked poses and controllers, and a mobile GPU budget
   ([xr.md](xr.md)). What is each one's scope for its first version?
2. **What is the first vertical slice?** *(Decided 2026-11-07, below.)* The smallest end-to-end thing that proves the
   core ideas together. Candidates, smallest first:
   - **A.** The FPS's first-person camera and movement over a level, with keyboard and mouse, on web and native,
     through the platform seam ([web-and-native.md](web-and-native.md), [rendering.md](rendering.md)).
   - **B.** A plus all four phases at different rates (input at 120 Hz or more, simulation at 60 Hz, render at display
     rate), recorded and replayed bit-identically ([frame-phases.md](frame-phases.md),
     [replay-and-determinism.md](replay-and-determinism.md)).
   - **C.** B plus the project database: an agent builds and tunes the level and weapons through records, and a human
     watches and adjusts them in the tool surface ([project-database.md](project-database.md),
     [human-tools.md](human-tools.md)).
   - **VR:** the same slice in the headset, or a slice of its own after A? Quest is a separate platform path
     ([xr.md](xr.md)).
3. **What does "done" measure?** *(Decided 2026-11-07, below.)* For example: frame time per phase at each rate, web
   bundle size (the light-on-the-web promise), the lines of code each example needs (the Three.js promise),
   bit-identical replay, and holding the headset's frame rate on Quest.
4. **Shared content.** Do the examples share assets (from cosmic-forge, [content-pipeline.md](content-pipeline.md)),
   or does each carry its own, so that each download is self-contained?
5. **Examples as showcase.** The examples gallery on kyotenengine.com ([website.md](website.md)) and the first
   marketplace listings ([marketplace.md](marketplace.md)) could come from them. Is that a goal they are built to?
6. **Which examples come next?** A 2D game, a racing game and a networked arena are each a different shape, and each
   guards the engine against bending toward the first two.

## Decided

- **2026-11-01, the owner: each example game is its own repository**, so the engine manager can offer them one at a
  time as starting points. Inside a kyoten checkout, each is cloned to `examples/games/<name>` (`games/<name>` until
  2026-11-08, below), and kyoten's `.gitignore` leaves `examples/games/` out, so examples take no space for anyone
  who only wants the engine. Layout and verification: [architecture.md](architecture.md) § Decided.
- **2026-11-01, the owner: the first examples are an FPS and a VR game for Meta Quest,** first named `kyoten-fps` and
  `kyoten-vr`, and `kyoten-example-fps` and `kyoten-example-vr` since 2026-11-08 (below).
- **2026-11-01, the owner: the FPS example is expected to come first** ("may indeed be the first example"), so the
  first slice is planned in `kyoten-example-fps`. On the roadmap, slice A (KYR-11) and slice B (KYR-12) are the gate
  after which a game can start on kyoten, and slice C (KYR-28) follows with the project database. What each slice
  contains is still question 2's to decide, in the spike.
- **2026-11-01, the owner: the examples are built to showcase** (question 5). The owner wants as many games running
  on kyoten as possible to showcase when it is ready to host games. The ports of friendly-fire-department and
  the-mallow-man join the examples once each has shipped (KYR-46 to KYR-48). Each example still stays a different
  shape (question 6), so the showcase guards against bending the engine toward one game.
- **2026-11-07, the owner: questions 1–3, the last of the narrowed spike.** "All of this sounds good to me so far."
  1. **Question 1: kyoten-example-fps v1 is a playable single-player arena:** move, look and jump; a hitscan weapon
     whose hits resolve in Constraints; targets or simple bots (KYR-56's state machines); a HUD in HTML; and sound, on
     web and native from the same code (KYR-65). It proves the frame (input at a high rate, a fixed simulation,
     interpolated rendering), the records and the generator, the platform seam, and then the project database (slice
     C). Networked play (KYR-18) is its v2.
  2. **Question 1: kyoten-example-vr v1 is a room on Quest, natively:** the head and both hands tracked, controllers
     as actions, objects grabbed and thrown, stereo rendering, and the headset's rate held on a mobile GPU (KYR-33). It
     proves the XR package, the Android platform, and a frame driven by the headset's clock. It starts once the gate
     has passed and kama's installable Android app (KY-2) has landed; the owner's Quest prototype (KYR-4) informs it.
  3. **Question 1: neither bends the engine.** What they need arrives as a component or a pattern any game can use,
     by the rule in [../../AGENTS.kyoten.md](../../AGENTS.kyoten.md).
  4. **Question 2: the gate is slices A then B, in kyoten-example-fps, with the hello cube as A's first milestone.**
     - **A1, the hello cube** (KYR-14): a window, the GPU, records, the generator, one processor and input, on web and
       native, the smallest thing that passes through every tier.
     - **A2, the level** (KYR-11): a glTF level, flattened until KYR-62 brings the transform hierarchy; a first-person
       controller with simple collision against the level's boxes and ground (Jolt waits for KYR-17; brought
       forward on 2026-12-05, below); keyboard, mouse and gamepad through actions.
     - **B** (KYR-12): the phases at their own rates, a session recorded and replayed bit-identically on every leg,
       the default rates measured, and parallel execution switched on group by group.
  5. **Question 2: slice C stays after the gate** (KYR-28): an agent builds and tunes the level through records while a
     human watches.
  6. **Question 2: VR has a slice of its own,** after the gate and KY-2: the hello cube in the headset first, then the
     room.
  7. **Question 2: audio and netcode stay out of the gate, and need not wait for it.** This answers the open question
     of the owner's 2026-11-03 expectation that much of the early work is engine modules. Netcode builds on slice B's
     determinism, so it starts once B's replay passes. Audio blocks nothing and waits on nothing, so another agent may
     build it in parallel at any time, as the project database's parallel agents do. "After the gate" says what the
     gate requires, not when work may start.
  8. **Question 3: each slice's "done" is a list of checks, held by CI where possible:**

     | Slice | Done when |
     |---|---|
     | A1, the hello cube (KYR-14) | at most 20 non-blank lines and eight concepts; at most 150 KB of code on the web (wasm plus JS, release, brotli), a gauge that shows growth and holds nothing back (2026-11-20, [rendering.md](rendering.md) § Decided), retired on 2026-12-05 for its ratchet alone, since it held an engine to a graphics library ([web-and-native.md](web-and-native.md) question 4); the same game code on web and native, with no platform flag in it; a headless readback sees the cube |
     | A2, the level (KYR-11) | the display's rate held on the reference machines, with frame time per phase reported; A1's numbers still hold |
     | B (KYR-12) | one world hash on every leg (three operating systems, wasm, the browser), with Output on and off; the parallel hash equal to the serial one; the default rates measured in its scene and recorded |
     | C (KYR-28) | an agent's record change visible in the running game within a second, with no rebuild (a starting gauge); a human's tuning landing in the same records |
     | VR (KYR-33) | the headset's rate held, with no dropped frame over a five-minute session in its reference scene |

  9. **Question 3: every number is a ratchet.** It is measured once, CI then fails when it gets worse, and loosening it
     is a decision recorded with its reason, as the hello cube's lines and the web's size already are. Measurements
     follow [../research/web-baseline.md](../research/web-baseline.md) § Method, so a slice repeats them.
  10. **Question 3: the reference machines:** a Steam Deck as the low-end native gauge, since the-mallow-man measured
      its quality tiers from there; a mid-range laptop's browsers (Chrome or Edge, Firefox, Safari) for the web; and the
      owner's Quest for VR. *(Named the same day, below: the owner has each, and Quest 3 is the target.)*
- **2026-11-07, the owner: the reference machines, named.** "I have a Steam Deck, This mini PC, Mac Mini, a few
  different mid rang laptops, Quest 3 ( and Quest 2 but probably better to target Quest 3? ). At some point it would be
  good to look into consoles as well."
  - **Native, the low-end gauge:** the Steam Deck, which is also the Linux leg (SteamOS).
  - **Windows:** the development machine, an Acer RB102 mini PC with an AMD Ryzen AI 9 465 and its integrated Radeon
    880M (read from Windows, 2026-11-07).
  - **macOS:** the owner's Mac Mini, which also runs Safari for the web leg.
  - **The web:** one of the owner's mid-range laptops, named with its model when A2 first measures, in Chrome or Edge
    and Firefox, with Safari on the Mac Mini.
  - **VR: Quest 3 is the target** (KYR-33). The Quest 2 is an older headset; whether a game also holds its rate there
    is a later check, not the bar.
  - **Each machine's model, CPU and GPU are written beside the first numbers measured on it,** so a ratchet always
    names its machine. Consoles stay KYR-42, which the owner wants looked into at some point.
- **2026-11-08, the owner: examples sit under `examples/`, by kind, and the repositories are named
  `kyoten-example-<name>`.** The owner created `cosmic-canopy/kyoten-example-fps` and `cosmic-canopy/kyoten-example-vr`
  ("to be explicit"), then: "We should put them under "examples/games/". That way all example types are organized. we
  may add different types later like simulation or just general graphics examples etc."
  - **Where:** a game is cloned to `examples/games/<name>`. A later kind of example, such as a simulation or a graphics
    sample, gets a folder of its own beside `games/`, and its own line in kyoten's `.gitignore`.
  - **Each is still its own repository,** as decided on 2026-11-01, and depends on the engine by path, now
    `../../../engine`.
  - **Done the same day:** both games moved, each committed and pushed to its repository's `main`, and `tools/test.sh`
    reads them from `examples/games/`. The suite passed on kama `0.9.876+g7ce86d36`.

- **2026-12-04 and 05, built: A1, the hello cube, and its four checks** (the first slice's step 10, KYR-14; the
  sixty-second session; kyoten `57124fe`, kyoten-example-fps `3409197`), on kyoten's pin, 0.9.1068, gated by
  `tools/test.sh` in a worktree holding exactly its tree and landed by copy and `cmp`. fps is REFERENCE's fifteen lines
  with `hello` read as its package's name, `fps`, its manifest's `modules` and `importsOnly` as the tool requires, and
  its README saying what each file says. The checks were settled by the rules, and are reported for the owner to object to:
  1. **The checks live in kyoten's gate, and the records with the example.** They measure the engine through its
     example, so `tools/test.sh` holds them when fps is cloned and says it skipped them when it is not. The ratchets are
     per example (KYR-13), so `lines.json` and `web-size.json` sit in fps's repository, as `@kama/graphics`' record sits
     beside its cube, and a raise is a commit there with its reason, written by `tools/update-lines.sh` or
     `tools/update-web-size.sh`.
  2. **The line count** (`tools/game-lines.mjs`) takes every non-blank line, a comment's too, of the game's
     `src/**/*.kama` and `src/**/*.records.json`, never a generated file (`src/generated/`, `*.generated.kama`), and of
     its `content/**/*.records.json`. The manifest is not counted: REFERENCE's 15 does not count it, and `kyoten new`
     writes it (KYR-30). So fps's files carry no comments, and its README explains them. Recorded at 15; the target
     stays 20.
  3. **The readback.** Natively, debug and release, with no window, and on the page in each browser
     `tools/browsers.mjs` names (Edge, Firefox and Chrome for Testing), debug and release, the frame after 30 fixed
     steps is a PNG of the window's size at the browser's scale; the cube covers 1% to 20% of it (4.12% on every leg);
     and its mean colour is neutral and lit, its channels within 12 of each other and each at least 60 (159). Natively,
     the frame 15 steps later differs in at least half the pixels the cube covered (all of them), so a cube that never
     turns fails. Coverage and colour are bounds, never bytes, as spin's frame and cosmic-forge's render check are held.
     The gate counts the frames held, 2 natively and 2 a browser, so a leg skipped fails.
  4. **Where the legs run:** the frames in the tool's tests program (`example_tests.kama`, which the gate hands
     `--examples`), since it already builds games through the tool, runs the browsers and decodes frames; the line count
     and the web size in `tools/test.sh`, through `tools/game-lines.mjs` and `tools/web-size.mjs` (from `@kama/graphics`,
     its provenance named), each first held to crafted records (33 cases).
  5. **The same code on web and native** holds by construction: both legs build from one source through the tool,
     whose `generate` refuses a platform flag in a game (KYR-53).
  6. **A2, a note:** A2 grows fps past the hello cube while A1's numbers still hold. KYR-30 has `kyoten new` write the
     hello cube as a game's first content, so A1's checks move to that template when fps outgrows it.

  **Found on the way, and fixed in the gate: a web build's JS names its data file by the path the build was given**
  (KY-73, filed): `datafile_engine/tests/out/games/fps/web-release/fps.data`, and the builder's absolute folders when
  `-o` is absolute, as plain `emcc` does. The page fetches `fps.data` by its name, so it runs, but the size moved by
  14 B of brotli with the output folder's name, which the mutation driver found. The gate and
  `tools/update-web-size.sh` now build an example from inside its output folder, and a case holds that its JS names
  its data file alone; red first on the path-carrying build. `kyoten build` itself still passes `-o` through, so a
  developer's absolute `-o` ships their path until kama's answer. **Answered on 2026-12-07:** kama names a preloaded
  data file by the name the page fetches since 0.9.1081 (its KR-479), and the pin is at 0.9.1085, so the gate and
  `tools/update-web-size.sh` build by an absolute `-o` again and the case holds kama's fix on that build: red on
  0.9.1073, whose JS carried the builder's folders, and green on 0.9.1085 (`datafile_hello-cube.data`).

  **Measured** (2026-12-05, kama 0.9.1068, emcc 6.0.13): the hello cube's web code is **342,514 B** of brotli, wasm
  320,502 and JS 22,012, 2.3 times the 150 KB gauge, `@kama/graphics`' cube alone 183,967 B. The levers, each alone:
  `release.optimize: "size"` 284,442 B; size with `@kama/graphics`, `@kama/gpu` and the engine's frame, world and
  platform at speed 320,918 B; `ENVIRONMENT=web` 341,932 B; emmalloc 339,577 B; size, `ENVIRONMENT=web` and emmalloc
  together 282,281 B. Of the size build's 745 KB of raw code: std's collections 17%, `@kama/graphics` 16%, the
  platform's draw 12%, the generated world with the loader inlined 12%, input's binder 8%, the records' readers 8%
  (the input record's control names alone 38 KB), `@kama/gpu` 5%, content 4%, libc and the runtime about 10%, the
  game's own code 0.6%. The gauge's question went to the owner with these, the session's question 1. **Answered**
  (2026-12-05): size never costs a feature or speed ("I don't want to nerf features or negatively impact
  performance"), KYR-80 the work, and the 150 KB's basis was wrong: "Three.js is NOT an engine", so its peer is
  `@kama/graphics`, compared since with the same cube on three.js (172,827 B against its 188,951 B); the 150 KB is
  retired as the hello cube's gauge, which keeps its ratchet alone until engines are measured on each platform
  (KYR-81; [web-and-native.md](web-and-native.md) § Decided, question 4).

  Red first: the tool's tests refused fps before it (25 cases, "its `modules` list no `generated`"), the gate's guards
  holding 0 frames natively and 0 in a browser, and no record at `lines.json`. Then green: the tool's 459 cases, the
  engine's 1151, the frames held 2 and 6, the lines and the web code as their records say, in 3,276 s (vr not cloned in
  the worktree; checked on main at the bump). 24 of 24 mutations caught, each through the case it targets: in the
  game, the cube placed out of the camera's sight, `Spin` at rate 0, `turn` turning by nothing, a 16th line, a comment
  line, the line record lowered, and the size record lowered, its code alone (its consistency check) and with its wasm
  (the comparison); in the checks, each frame bound, the frame's width, the turn check comparing a frame with itself,
  `framesApart` counting nothing, and the native release leg and each browser's release leg skipped (the gate's frame
  counts); in the tools, the counter skipping `content/`, or taking the generated loader or `src/generated/`, the line
  and size checks each a step loose, the size check failing at its record, and the example built by its folder's path
  again. Two more, the prefab without its `Mesh` and the zone placing nothing, crashed instead, which found **an empty
  world's frame read crashing natively**: with `--no-window --write-frame`, a world with nothing to draw ends at
  `@kama/graphics`' submit in `drawViews` with wgpu's "Not enough memory left", where the same world without
  `--write-frame` runs, and the engine's screen asks a window read again each frame that draws nothing
  (`.scratch/s62/v-empty`; not yet found, FIRST-SLICE's next session). The driver's first batch was run again: other
  work's memory pressure crashed every native run in it with the same words, so the driver counts a run that crashed
  apart.

- **2026-12-05, the owner: A2's order, and what its player collides with** ("All as recommended", the sixty-third
  session's questions 3 and 4, asked in full in the chat). A2 is two halves that do not depend on each other: the player
  (its controller, collision, look, move, jump and camera) and the glTF level (`@kama/graphics`' GFX-2, KYR-10 and the
  glTF's node tree flattened). What existed: the engine draws boxes (`MeshShape { Box }`) with colour-and-value
  materials, and has no collider, velocity or controller; `@kama/graphics` has no glTF loader, no geometry of a
  program's own and no textured material, GFX-2 holding them and waiting on `@kama/gpu`'s GPU-6 and GPU-7 and
  `@kama/image`'s IMG-4 and IMG-5; input's look, move, cursor lock and sticks are built (step 8); KYR-10 is decided in
  part and not built, and kama has no fetch on the web (its `@kama/http`, KR-173, is planned).
  1. **Question 3, (A): the player first, on a level of box prefabs placed by records.** The player walks, jumps and
     collides in fps before any glTF exists. Then the glTF level (GFX-2's loader core, KYR-10's first version, the node
     tree flattened into the same kind of entities), then textures, then the scale (GFX-2's instancing and culling,
     `@kama/gpu`'s GPU-6 and GPU-7) and A2's measurement on the reference machines. Why: the player walks soonest and
     nothing is thrown away. Box prefabs stay for blockouts and for slice C's agents editing a level, and the
     controller's feel is tuned while GFX-2 is built. Every part is production work; only the order is chosen.
  2. **Question 4, (A): Jolt, KYR-17 brought forward,** in place of the 2026-11-07 "simple collision ... (Jolt waits for
     KYR-17)". Jolt becomes a package of its own: its vendored source built by kama natively and for the web, its
     cross-platform deterministic mode on and held native against wasm, starting from TMM's binding (the owner's code,
     so no credit line; its provenance named). The player is Jolt's `CharacterVirtual`, and the level's boxes and ground
     are static bodies. The same world later answers v1's hitscan rays. Why:
     - it is the production answer, and the physics kyoten already decided on (KYR-17; replay-and-determinism's
       cross-platform mode), where a character's collision (sliding, floors, slopes, steps) is the hardest part to
       write well;
     - Jolt (MIT) tests its deterministic mode across x86, ARM and WASM32 under emscripten (its `Docs/Architecture.md`),
       the guarantee slice B's replay needs on every leg;
     - TMM's prototype mover (circles and boxes turned about the vertical, a height grid, pushing out; 2.5D, so no
       ceiling or overhang without more rules) was replaced in TMM's own game by `CharacterVirtual`, which takes slopes
       and stairs and sticks to the ground.

     TMM's binding is native only, its libraries prebuilt and determinism off, so it is a start, not a drop-in. The
     cost, taken: the package comes before the player walks, and Jolt's size on the web is measured when it is built.
     The rejected (B) was a kinematic controller of kyoten's own as a stopgap, its solver replaced at KYR-17.
  3. **Reported for the owner to object to: the engine gives the body, the game writes the movement,** as Godot's
     `CharacterBody3D`, Unity's `CharacterController` and Jolt's `CharacterVirtual` divide it. The engine collides,
     slides and says whether the body stands on the ground; the game's processor sets the velocity it wants, its jump
     and its gravity.
  - **Waits for its part:** where the level's collision comes from once it is glTF (its nodes' names, glTF's physics
    extensions, or every triangle), laid out when the glTF level comes up, on question 4's answer. *Decided
    2026-12-19* ([physics.md](physics.md) § Decided, 2026-12-19): records say it, `"collide": "TriangleMesh"` where a
    model is placed and `ConvexHull` or `null` on a part.
- **2026-12-07, the owner: the hello cube lives in kyoten, `templates/hello-cube/`, a test project, and fps grows into
  the FPS demo** (the sixty-fifth session's question 18, asked twice in the chat; the owner: "A, as recommended. Yes
  hello cube is more of a "test" project than an actual "example" demo game project."). Asked first as where A1's
  checks go when fps outgrows the cube, which was not clear; the owner set the two apart: "The hello cube is the most
  basic example we want to present for people to get started and for our tests. The FPS demo is our first example
  project that is desiged to show how you would make a particular type of game." Until now `kyoten-example-fps` held
  the hello cube alone, since question 2 (2026-11-07) made it A's first milestone there, and step 12 grows fps past it.
  1. **The hello cube moves into kyoten's own repository, `templates/hello-cube/`,** its files, its README and its line
     and web-size records as they are, and the gate's checks hold it there: its frame natively and in each browser,
     debug and release, turned 15 steps later, its lines and its web code. KYR-30's `kyoten new` later writes it out
     as a new game's first content, which is how people start.
  2. **It is a test project first,** never offered as an example game. The examples the engine manager offers are the
     demo games, each its own repository.
  3. **fps grows into the FPS demo** with its own records, each raise with its reason; its frame checks are A2's. A2's
     "A1's numbers still hold" is held on the hello cube in kyoten.
  4. **Why:** it is always present, so the gate never skips the engine's most basic test because a repository is not
     cloned. The peers keep their starter with the engine and their genre samples apart: kama and Bevy keep their basic
     examples in their own repositories (read), and Unreal ships its starter templates in its own `Templates/` folder,
     while its Lyra and Godot's demo projects are separate downloads *(general knowledge, not checked here)*, as fps
     and vr are.
  - **Rejected:** (B) a repository of its own, as fps and vr, which the gate would skip wherever it is not cloned.
  - **Settles the 2026-12-04 built entry's item 6,** "A1's checks move to that template when fps outgrows it": the
    cube and its checks move first, before step 12 grows fps.
- **2026-12-07, built: the hello cube is in kyoten, `templates/hello-cube/`** (the sixty-sixth session), on kama
  0.9.1085.
  1. **The game's files are fps's as they stood** (kyoten-example-fps `73f7fac`), but for the name and the depth: its
     package is `hello`, as REFERENCE § The hello cube writes it, so its import is `hello::generated::Actions` and its
     content is preloaded at `/hello/content`; it depends on `../../engine`; its README and CLAUDE.md are rewritten
     for a test project inside kyoten. It is no workspace member, as no game or fixture is. Its own licence files and
     `.gitattributes` did not come, the root's covering them.
  2. **The tool's tests find it, and never skip it:** `template_tests.kama` (`example_tests.kama`, renamed) takes
     `--templates <folder>` and fails when `hello-cube/kama.json` is not in it. Red with a folder holding no template
     (the tool's 400 cases natively, 1 failed), green with kyoten's (414, 0 failed).
  3. **The gate holds it as it held fps:** its frames counted with no condition, natively and in each browser, and a
     step of its own for its lines and its web code, which fails if the template is gone. `heldGame` is the two
     ratchets as one function, which fps keeps for its own records, with `kyoten check`.
  4. **Its records keep their history from fps.** 15 lines, unchanged, so `lines.json` gains no entry. Its web code
     is **348,734 B** on kama 0.9.1085 and emcc 7.0.3 (wasm 326,758, JS 21,976), 8 B over the entry before, recorded
     with its reason: the same game under its old name measures 348,606 B on the same compilers, 120 B under that
     entry, and the two trees differ in the names alone.
  5. **fps is unchanged until step 12** gives it a player and records of its own.

- **2026-12-07, built: the player walks in fps, A2's first part** (the sixty-sixth session; the first slice's step
  12, its first part), on kama 0.9.1085, with no hierarchy yet: the camera rides the player's own entity, at its
  feet, until its head is a child of it (KYR-62), and the cases and fps's README say so.
  1. **The game is 41 lines of its own,** where the hello cube it was is 15:
     - `main` (2), and the record naming its backend, `"backends": { "kyoten::physics::Physics":
       "physics_jolt::Jolt" }` (1);
     - the `player` module (24, and its record's 2): `Walker`, a component of four numbers (its speed, its jump, its
       gravity, and the radians a unit of look turns it), and `walk`, an Update processor. Look turns the body about
       the vertical, and `CharacterMotion.velocity` is `move` along the way the body faces, the fall carried from
       `CharacterGround.velocity` less gravity, and a jump on `jump.pressed` from the ground;
     - the content's root record (6): `app` with its title and `start: ["sun"]`, the camera being the player's; a
       `block` prefab (`Collider`, and `Mesh` a box), sized and coloured where it is placed; a `player` prefab
       (`Character`, `Walker`, `Camera`, `Actions { player: 1 }`, `Cursor` locked); and the bindings of `move`
       (W, A, S and D, the left stick), `look` (the mouse's motion, the right stick scaled by 1500) and `jump`
       (Space, a pad's South);
     - the yard's one zone (6): a floor 20 m square, a crate 2 m on a side 5 m ahead, and the player a metre up.

     It imports nothing of Jolt. Its manifest depends on `@kyoten/physics_jolt` by path, and `kyoten check` holds
     its `player` module to the simulation's fence.
  2. **Its cases play it by script, with no window and no person** (`tools/kyoten/tests/src/example_tests.kama`, on
     KYR-84's `--input`; a game that is not cloned is skipped, and the run says so). The tool's tests build it once
     natively in debug and once in release, run the program again for each case with `--no-window --fixed-fps 60
     --quit-after <n> --write-frame`, and read each frame by colour (`Tint` in `frame_check.kama`: the pixels the
     crate's blue and the floor's green cover, and where the blue's middle is). 18 cases a mode:
     - it starts in the air, lands, and stands still, a frame half a second later the same pixel for pixel;
     - W walks it toward the crate, which stops it at its face, and it stays there, pixel for pixel; D for half a
       second, then W, and it walks past;
     - Space jumps, and it comes down where it stood; a second press in the air and a key held down are each the
       one jump's frame, pixel for pixel;
     - the mouse turns it each way, and turned about it walks away from the crate;
     - a pad, once a button has made it player 1's, walks, jumps and turns it, the walk and the jump the
       keyboard's frames pixel for pixel.

     In each browser the gate names, debug and release, one run: W from frame 30, and it stands at the crate's face
     by frame 120.
  3. **13 mutations of the game's own code and content, 13 caught,** each restored byte for byte: it never walks
     forward, never sidesteps, never jumps, never falls; forward is backward; the look turns it the other way; it
     jumps in the air, and while Space is held; the crate has no collider; a pad's South is not jump, its left stick
     is turned a quarter, its right stick does not look; and it walks along the world's axes, not the way it faces.
     The first batch caught 12: no case walked after a turn, so the last one passed, and the case that turns about
     and walks away was added and catches it.
  4. **Found on the way.**
     - **`kyoten check` refused the game** until `@kama/jolt` declared its modules' `importsOnly` (kama-jolt
       `4b68be8`): the fence reads what each module a game reaches may import, and Jolt's package said nothing. The
       package saying so is the general answer, where the fence excepting a backend would not have been.
     - **A game's `debug.optimize` names the package, `"@kama/jolt"`.** kama refuses an import root the program
       does not itself import (`jolt`), about 50 s into a build, and `kama check` does not look; `@kama/jolt`'s
       README says so now (kama-jolt `122d19d`).
     - **The first run failed 4 of 32 on the measure, never the game:** the floor's green led its red by 39 where
       `Tint` asks 40, and the floor was recoloured.
  5. **Its two records, in its own repository** (kyoten-example-fps `ebe493e`): 41 lines, and **604,420 B** of web
     code (wasm 582,456, JS 21,964) on kama 0.9.1085 and emcc 7.0.3, where the hello cube is 348,734 B on the same
     compilers. The 255,686 B between them is what a physics world with a character in it costs a game on the web
     today, a measurement and never a cap.
  6. **The tool's tests take `--only <group>`,** a developer's switch that runs one group (`--only example` is fps
     alone, about 4 minutes natively), and the gate fails a run that took it: it wants the line `kyoten tool tests:
     <n> cases`, which an `--only` run does not print, shown on such a run's log.
  - **Noted, not built:** several frames written in one run, since each case runs the program again; and a script
    read from a file.
- **2026-12-28, the owner: fps's first weapon and targets come right after its textures,** before slice B ("Right after
  textures", the 109th session). They were to come after slice B, in the playable arena (KYR-65), which needs both.
  - **What it is:** a hitscan weapon fired through an action, resolved in Constraints as question 1 says, and targets
    that take the hit. It brings kyoten's own ray query forward: `@kama/jolt` has queries, and `kyoten::physics` gives a
    game none yet.
  - **Why now:** there is something to play much sooner, and slice B's phases, replay and world hash are then measured on
    a game that shoots.
  - **What it does not change:** the gate is still slices A and B (question 2), and the arena's sound, HUD and bots stay
    where they are.
- **2026-12-31, the owner: question 67, (A), fps's first targets and what the player sees** (the 113th session, asked in full
  in the chat with physics questions 65 and 66 and components' 68: "All as recommended").
  - **Plates and loose props.** Steel plates fall when hit, ring, and stand again after about two seconds. Some of the yard's
    crates and drums are loose, so a shot shoves them, and so does the player: each writes a lighter density, since a 1 m
    crate weighs a tonne by default (physics question 19).
  - **What the player holds and sees:** a low-poly gun held in view, made by script as the yard's kit is, a shot's sound, and
    a small bright dot fixed ahead of the camera as the crosshair. **The dot is a stopgap,** and KYR-16's HUD replaces it.
  - **Why no marks or sparks yet:** a game cannot create or destroy an entity while it runs until KYR-105, which comes
    right after ([components.md](components.md) § Decided, 2026-12-31).
  - **Rejected:** (B), loose props alone, where a hit is hard to read and nothing stands again; and (C), targets with
    health that vanish, which wait for KYR-105.
  - **Settled with it and reported, for the owner to object to:**
    - **The shot starts at the player's simulated head, straight ahead,** not at the gun's muzzle or the drawn camera, so a
      replay or a server gets the same shot from the same inputs. The view as drawn may differ from it by up to one step.
      Unity's FPSSample fires from its predicted state's eye the same way (`Ability_AutoRifle.cs`), while Godot's TPS demo
      casts from its camera through the crosshair, then sends a body from the muzzle (`player_input.gd`).
    - **A target takes the hit as the game's own component,** sent to it, and answers on the next step. The engine has no
      notion of damage. FPSSample adds a damage event to a buffer on the entity it struck, and Unreal calls the actor's
      `TakeDamage`.
    - **Firing is the left mouse button or the right trigger,** one shot a press. On the web, the click that locks the
      cursor must not also fire, which a case holds.
- **2026-12-31, built: fps's first weapon and targets** (KYR-65, question 67), in its own repository, on `kyoten::physics`'
  ray ([physics.md](physics.md) § Decided, 2026-12-31).
  - **The weapon is a component and a processor of the game's.** `Gun` names the head it shoots from, the collision layer
    `Shot`, its range, its shove and its sound. `shoot` runs in Constraints, after physics has moved the player, and sends
    what the ray met a `Hit` and a `Push`. A wall holds no `Hit`, so the one sent to it is dropped.
  - **A target is a prefab,** a stand and, hinged on it, a plate whose body is `Kinematic`. `topple` turns the plate
    about its hinge: it falls in a quarter of a second, lies for two and rises in half. Its ring carries as steel's does,
    its `refDistance` 4 m, so it is heard after the shot from across the yard. A plate that is lying is thin and level,
    so a shot where it stood goes over it. There are four, one of them on top of the blue crate.
  - **Three crates and three drums are loose,** of density 40 and 100, about 40 and 24 kg. **A shot shoves with 120 N·s,**
    thirty or forty times a pistol bullet's, as games do. At 60 a drum slid about 20 cm and a hit was hard to see; at 120
    it slides about 1.5 m, knocking the one behind it away, and two shots take the top crate off its stack. Walking into
    one pushes it along.
  - **The gun is drawn at 0.35 of its size and as much nearer the eye,** which looks the same and keeps its muzzle within
    the player's own body, so a wall the player stands against never cuts it off. The usual answer, a second camera or a
    depth range of its own for what is held, waits for the renderer to have one.
  - **Held by script,** each case a run of the one built program beside a run that does the same and does not fire: a shot
    drops a plate, which lies there two seconds on and stands again after three; the button held fires once; a pad's
    trigger does as the mouse; the click that locks the cursor fires nothing; a shot past a plate moves nothing, and one
    at a plate behind the crate stops at the crate; a drum is shoved, and a crate walked into; and the shot and the ring
    are heard in the WAV the run writes. The page's one run shoots the plate on the crate.
