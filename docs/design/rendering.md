# Rendering: WebGPU first

**Status:** draft for the design spike. Questions 1–4 are decided (3 on 2026-11-05, 1, 2 and 4 on 2026-11-07);
5–10 stay outside the spike, with their roadmap rows.

## What the vision asks

- **WebGPU** on the web, the browser's own API, with native implementing the same interface.
- **High performance**, and **as quick to prototype in as Three.js**: a lit mesh on screen in a few lines.
- **Rendering is an Output-phase system**, running at the display's rate.
- **2D as layers** (the owner, 2026-11-01): a 2D game can render onto a screen layer over a 3D scene, or into a
  texture, and so on.
- **Output differs per platform, over one simulation** (the owner, 2026-11-04; [../VISION.md](../VISION.md)).
  - A high-end box renders "super smooth looking graphics and shaders", and a low-end one "simpler scenes".
  - One simulation can even be seen as two different games: an RTS on an iPad, an FPS on a PC.
  - Because Output never writes the simulation, this keeps determinism ([frame-phases.md](frame-phases.md) § Decided).
    Anything that affects fairness, such as smoke that hides a player, is simulated, and only its look is the
    renderer's.

## What already exists

- **kama's WebGPU state** ([../research/kama-for-engines.md](../research/kama-for-engines.md) § 3): `examples/webgpu`
  draws a triangle in pure kama over `webgpu.h`, through a four-function platform seam, with known faults (manual
  releases, leaks, a hardcoded size, no input). `@kama/gpu` (RAII handles, a typed `acquire`) is designed and unbuilt.
  The `webgpu.h` of the web port and of wgpu-native share 199 functions and differ elsewhere.
- **The peers' renderers:** the-mallow-man's `gfx` package (3D, glTF) and friendly-fire-department's renderer. See
  [../research/peer-games.md](../research/peer-games.md).
- **cosmic-forge's `render` package** (WebGPU, glTF, PBR, orbit camera, web leg built) is "shaped as kyoten's render
  package would be", in forge's own words. See [../research/cosmic-forge.md](../research/cosmic-forge.md) and
  [content-pipeline.md](content-pipeline.md).
- `std::math` has vectors, matrices and quaternions with WebGPU's depth convention.
- **FFD's 2D renderer already renders to textures.** `gfx::render` gained three passes and two offscreen targets on
  2026-09-14 (`friendly-fire-department/docs/ROADMAP_DETAIL.md` § "The offscreen render target"), proved by four
  byte-identical captures, and it serves both larger-than-screen captures and a screen-space heat haze.
- **Gathered since:**
  - **For question 1,** [../research/harvest.md](../research/harvest.md) §§ 6–8 compares the donors' renderers.
    forge's `render` is library-shaped, web only, and keeps no module statics. the-mallow-man's is feature-rich,
    native only, shaped like its one scene, and holds 63 statics. FFD's 2D renderer holds 16.
  - **For questions 2 and 5,** [../research/web-baseline.md](../research/web-baseline.md) measured what a draw costs
    from wasm. A few thousand draws a frame need no batching; ten thousand do.
- **Decided in [architecture.md](architecture.md) (2026-11-02), bearing on questions 1–3:**
  - **The layers:** a standalone, Three.js-shaped graphics library is its own package on `@kama/gpu`, which kyoten
    builds (KYR-52). It names no engine concept, so tools and non-game products can use it, and kyoten's render module
    binds components to it (KYR-9).
  - **It is a `@kama` package** (architecture question 7, 2026-11-03): "If it can exist outside of kyoten it probably
    will be in kama for now". Its name is `@kama/graphics` (the owner, 2026-11-03), and kama ruled it a first-party
    package on 2026-11-04 (kama KR-309, closing KY-9), with its design in `cosmic-canopy/kama-graphics`.
  - **Still open here:** where its code starts (question 1).

## The questions

1. **Where does it start?** *(Decided 2026-11-07, below.)* From forge's `render` package, from the-mallow-man's `gfx`,
   from the WebGPU example, or fresh on `@kama/gpu`? Which repository owns the result?
2. **The layers.** *(Decided 2026-11-07, below.)* Raw WebGPU (safe handles), a render graph or frame graph, and a scene
   layer (meshes, materials, lights, cameras) that a prototype uses in a few lines. Which layers does the engine
   provide, and which does a game write?
   - *Noted 2026-11-07 ([components.md](components.md) question 8 part b):* a bare "layer" now means a scene's
     layer, and levels of code are tiers, so these are the render module's tiers, and the "scene layer" here needs
     another word.
   - *Named 2026-11-07 at [components.md](components.md) question 8:* the day-one render components are `Mesh`,
     `Material`, `Camera`, `Light` and the world component `Environment`. Their fields are this question's.
3. **The Three.js bar.** *(Decided 2026-11-05 with components question 7, below.)* What does "a lit, spinning mesh in N lines" look like in kyoten, and what defaults make it
   short (a default camera, light and material)?
4. **Rendering in the frame.** *(Decided 2026-11-07, below.)* The Output phase reads the simulation's state, at the
   display's rate, and interpolates between simulation steps ([frame-phases.md](frame-phases.md)). How does it read
   state without stalling the next Update: double-buffered state, a snapshot, or extraction into render-only data?
   - *Noted 2026-11-07 ([components.md](components.md) question 9):* a position is a zone and a `float32` offset,
     so Output draws relative to the camera's zone and the GPU sees small floats.
5. **Command recording in parallel.** WebGPU encoders can be recorded on several threads natively; on the web, only
   where the device lives (see the thread topology in [web-and-native.md](web-and-native.md)). How is that kept
   portable?
6. **Assets.** glTF/GLB first (forge's output), texture formats (KTX2 and Basis for the web's size budget), shaders in
   WGSL, and hot reload of all three.
7. **Debug and tuning views** for humans ([human-tools.md](human-tools.md)): wireframe, overdraw, GPU timings per pass.
8. **Stereo and a mobile GPU.** The VR example on Meta Quest needs stereo (multiview), foveation and a hard 72–120 Hz
   budget, and its web route depends on whether WebXR works with WebGPU in the Quest browser ([xr.md](xr.md)).

9. **2D layers, in detail** (see *Decided*). The order and blending of screen layers; which layer receives input (a
   click on a 2D overlay versus the 3D scene behind it); how a 2D layer rendered to a texture is placed in 3D (a screen
   in the world, a panel in a headset, where OpenXR's and WebXR's own quad layers may keep text sharper,
   [xr.md](xr.md)); and how HTML/CSS UI relates to it. On the web, is the DOM simply the topmost layer?
   - *Noted 2026-11-06:* a scene now has layers of its own ([components.md](components.md) § Decided). A HUD or a 2D
     canvas is a non-spatial, drawn-only scene layer, and a view (a camera drawing into a target) loads what is drawn.
     How a drawn-only scene layer reaches a screen layer is this question's, and the shared word is components
     question 8's. *(Named 2026-11-07: a bare "layer" is a scene's layer, and a screen layer is always called so.)*
10. **Generative worlds, later** (KYR-50; the owner, 2026-11-02: traditional engines "for a while… especially on
    current hardware… but generative games are likely the future"). Wizard (Yuzhe Wu, Zijun Lin and Yeying Jin;
    Tencent, NUS and NTU; arXiv 2610.40339, 2026-10-29; <https://wyzardwu.github.io/wizard/>, code "soon") splits a
    game the way kyoten's frame does. Agents keep the explicit state (scene geometry, an articulated skeleton per
    character, the fight's rules), and a video model renders it: Wan2.2-TI2V-5B with two denoising steps, at 24 FPS on
    hardware the project page does not state. In kyoten's terms that is another renderer in the Output phase, reading
    the same simulation state, with agents changing the world through the project database *(inferred)*. What should
    the engine keep true until then so that one can be added: state explicit enough to condition a model on, and an
    Output phase that a renderer other than the rasterizer can fill?
11. **When shaders are compiled is the game's choice** (KYR-78; the owner, 2026-11-18: "Who said we should compile
    shaders while the game runs? shouldn't that be a choice for the game? Pre-compiling shaders is pretty typical and I
    would say probably the most common unless you have dynamic shader needs?"). The direction is the owner's; how is
    this question's.
    - **Where it stands:** GFX-1's part 3 (2026-11-15) took a material as a typed node graph compiled at run time,
      three.js's model, and its decision 3 compiles pipelines off the frame, `renderer.compile(scene:)` ahead and a
      pipeline cache on disk later natively. Whether a game may ship its shaders built was never asked. Part 5
      (2026-11-18, § Decided) builds compiling at load and leaves the rest to this row.
    - **What limits it today:** on the web a page hands WGSL to the browser, which always compiles it, so a game can
      build its WGSL ahead but never its DXIL. Natively, wgpu-native v29 takes WGSL or SPIR-V and compiles them itself
      (naga to HLSL, then DXC or FXC on D3D12); its feature that takes a backend's own shader, DXIL on D3D12, is
      commented out in its header (`WGPUNativeFeature_PassthroughShaders`), and its pipeline cache is Vulkan's alone
      (DX12 and Metal unimplemented). So until wgpu-native passes DXIL through, a game on `@kama/gpu` needs DXC (or FXC)
      beside it on Windows even if it builds every material ahead. The driver's own compile, from DXIL to the GPU's
      code, happens at run time either way, which is why Unreal precaches pipelines too.
    - **To decide when the row comes up:** how a game says which (its manifest, or per material); what is built ahead
      (WGSL from its material records by the `kyoten` tool; DXIL once wgpu-native passes it through, DXC then running on
      the developer's machine); what a dynamic need keeps at run time (hot reload, modding, an editor, the kama builder);
      the pipeline cache on disk natively; and how the goldens hold both paths to the same pixels.

## The questions for step 9, the render module

Laid out from the code at the fifty-second session's readying (2026-11-26), from kyoten's decided record (this file,
frame-phases, components, target-platforms, input and REFERENCE) and `@kama/graphics` as built (its SPEC, `src/`,
`examples/cube`), and asked in full in the chat that day. Step 9 (FIRST-SLICE § The order of work): Output extracts
`Mesh`, `Material`, `Camera`, `Light` and `Environment` into `@kama/graphics` once a frame, the engine's records supply
the default camera, light and material, and each camera's view is handed to the input source.

1. **How what Output draws reaches the GPU.** *(Decided 2026-11-27, below: (A), the list carrying what changed.)*
   - *The example:* the hello cube's prefab lists `Mesh { shape: Box }` beside a `Transform` that `turn` spins each
     step, and the engine supplies a camera and a light. Each frame something turns those components into a lit box in
     the window.
   - *The problem:* `@kama/graphics`' `Renderer` is a GPU resource that borrows the window, and the platform owns the
     window. The world cannot hold it: the world is the simulation, run headless by a replay or a server, saved and
     hashed. A processor is handed only its components, world components and `Time`, and no parameter hands it a
     module's resource. And engine modules never import one another, so a render module cannot reach the platform's
     window.
   - **(A) Extract into a frame-tier list that the platform draws, as input's samples run the other way.** After
     Output, the generated world writes a `RenderFrame`, as it gathers `Requests` today: each drawn entity by handle,
     its transform blended at the frame's time and placed relative to the camera's zone, its `Mesh` and `Material`;
     each `Camera` with its player and view; each `Light`; the `Environment`. The loop hands it to the platform
     (`Platform.present`). The open platforms draw it through `@kama/graphics` on their own window, keep one library
     object per entity handle (made when it first appears, written only when it changed, dropped when it leaves), and
     answer each camera's `DrawnView`, which the loop hands to the input source. Bevy's extract (`ExtractSchedule`
     copies the main world into a render world) and Godot's `RenderingServer` (scene nodes push to a server) have this
     shape. A headless run or a server draws nothing, a console's platform draws with its own GPU, and no game code
     touches the GPU. What a game sees, the components and their defaults, is in `kyoten::world` and the engine's
     records (below).
   - (B) The renderer as a module resource the loop hands to the engine's own Output processors by `ref`, a new
     parameter kind (Bevy's `ResMut` inside its render world): the world's Output contract would name a GPU type, and
     the import rule would need an exception for the window.
   - (C) No render module: each game's own Output processors drive `@kama/graphics`, as spin's `show` stands in for it.
     Every game writes the same glue, and the decided defaults come from nowhere.
2. **What the platform drives in `@kama/graphics`: its flat core, or its public scene graph.**
   *(Decided 2026-11-27, below: (A).)*
   - *The decision so far:* the library is "a flat core that kyoten's render module drives, creating an instance per
     entity and dropping it with the entity" (§ Decided, 2026-11-07), but the flat core "stays internal until an engine
     first drives it", and its public surface "is asked when kyoten's render module first drives it, at the join". The
     scene graph is public, built on the flat core, and what `examples/cube` uses.
   - *The problem:* the scene graph costs an engine work it does not need. Each entity would be a `Shared<Mesh>` in a
     `Scene`. Each write marks the node, without comparing values, and each changed node's 112-byte record is written
     by a `writeBuffer` of its own at the next render. The engine already has world matrices, so the tree, the
     Euler and quaternion and a heap object per node are extra. Not measured at scale.
   - **(A) Design the flat core's engine surface first, as a `@kama/graphics` row, then drive it:** the production
     answer, as the library decided. Instances by id, each with a world matrix written straight from the extracted
     transform, a geometry and a material; changed records uploaded in batches; lights and cameras as data. Godot's
     `RenderingServer` (instances by RID) and Bevy's extracted instance buffers. It costs a library design pass,
     measured and asked, before the hello cube draws.
   - (B) Drive the public scene graph now, one node per entity, written only when it changed: a stopgap that draws the
     hello cube soonest, replaced by (A) when a measured scene needs it. The change stays inside the platform's
     `present`.

**Settled by the decided rules, to report, not asked:**
- `Mesh`, `Material`, `Camera` and `Light`, and the world component `Environment`, live in `kyoten::world`, the World
  tier, as `Transform` does (REFERENCE's tier picture, "engine components (Transform, Mesh…)"): plain values naming no
  library type, since a game's fenced generated code holds them. Their fields start from § Decided's first cut, with
  exposure and tone mapping on the camera and a camera's `player` and `view`. *(Superseded 2026-11-27, § The questions
  for step 9's kyoten half, question 1: the frame tier, which the frame-tier list must name.)*
- The blend decided on 2026-11-04 (frame-phases § Decided) is built with it: `Transform` declares its blend and
  history, and the extract blends at the frame's render time, so Output's processors never compute an alpha.
- Each `Camera` names its player and one of the game's declared views, and its `DrawnView` comes back from what the
  platform drew, so a game draws its own UI views on the component path as before.
- The defaults (a camera looking at the origin, a directional light with ambient light, the lit default material) are
  engine records in `engine/content/`, which a game patches field by field.
- The engine depends on `@kama/graphics` by path, as it does on `@kama/window`, and kyoten's workspace lists each
  package a path dependency below the top level needs.
- A lost device's acquire is `@kama/gpu`'s GPU-18, filed the same day, not step 9's.

## The questions for step 9's kyoten half

Laid out from the code at the fifty-third session's start (2026-11-27), once step 9's two questions were decided: three
read-only passes over kyoten as built, `@kama/graphics` as built (kama-graphics `82a86aa`), and the peer engines from
source (Godot `7c97c29`, Bevy `5c485c4`, Unity's Entities Graphics 1.5.0, Unreal from its documentation). Asked in full in
the chat that day.

**What the code has:**
- no change version, dirty mark, history or blend anywhere. `ComponentRecord`'s `blend` and `history` are read by
  nothing;
- the clock's render fraction (`Owed.fraction`) is computed and dropped by the loop;
- the `World` contract and the `Platform` have no extract and no present;
- nothing leaves a world, since `Destroy` is not built;
- the engine's content holds only the `app` and `input` records. The tool reads prefabs from the game's content alone,
  and a world component starts only from its code default.

1. **What the render list carries, since the frame tier names no world type.** *(Decided 2026-11-27, below: (A).)*
   - *The example:* the hello cube's prefab says `"Mesh": { "shape": "Box" }`. After Output the generated world writes
     that mesh into `RenderFrame`, and the platform draws it.
   - *The problem:* the `World` contract that names `RenderFrame` lives in `kyoten::frame`, whose `importsOnly` is
     `std::math` and `std::collections` alone. So the list cannot hold `kyoten::world`'s `Mesh` or `Handle`, nor a
     Module-tier `render`'s types. Step 8 met the same wall: `Requests` carries `DrawnView` and `Cursor`, so they are
     frame-tier components.
   - **(A) The five render components move to the frame tier,** beside `DrawnView`, `Cursor`, `TextEntry` and
     `PadLock`, and the list carries each as it is, with what the extract derives (the blended placement). One type a
     kind. Bevy's `#[derive(ExtractComponent)]` copies a component into its render world as itself (`type Out = Self`,
     bevy_extract's `macros/src/extract_component.rs` at `5c485c4`, checked), and Bevy makes types of its own only
     where it derives something (a view's matrices, a mesh's GPU record).
   - (B) The components stay in `kyoten::world`, and the list carries frame-tier records of its own, filled field by
     field: two types a kind, kept in step by hand.
2. **Where a drawn entity is placed relative to the camera.** *(Decided 2026-11-27, below: (A).)*
   - *The example:* a position is a zone and a `float32` offset. Item 8 of 2026-11-07 places each drawn entity relative
     to the camera's zone in the extract, so the GPU sees small floats.
   - *The problem:* two later decisions do not fit it. The list carries only what changed (2026-11-27), so a camera
     walking into the next zone would change every drawn entity's relative place and resend the whole scene though
     nothing moved. And in split screen, two cameras zones apart cannot share one relative placement, so the other
     camera's view draws large floats.
   - **(A) The list carries each entity's zone and its place within it,** which no camera changes, and each view
     subtracts its own camera's zone when it draws: the zones' difference as integers times the zone size, plus the
     offsets, exact up close as `offsetTo` is. Unreal draws each view in its translated world space (a view's
     `PreViewTranslation`), and HDRP's camera-relative rendering works per camera. `@kama/graphics`' record then
     carries a cell, a general large-world feature naming no engine concept (GFX-21).
   - (B) Item 8 as it is, relative to player 1's camera's zone: the whole scene resent at each zone crossing, and a
     second player's far view losing precision.
3. **A teleport.** *(Decided 2026-11-27, below: (A).)*
   - *The example:* a game respawns its player with `t.place(zone: spawnZone, position: spawnPoint);`, which components
     question 9 names the teleport. With `Transform`'s blend built (linear position, slerp rotation, frame-phases
     § Decided, 2026-11-04), the frames around that step would draw the player sweeping across the map, and motion
     blur would later smear it.
   - *The problem:* the blend cannot tell a move from a jump.
   - **(A) `place` cuts the blend:** the new place is drawn at once, and the previous matrix is set to the current one,
     so there is no motion vector. A processor writing `position` or `rotation` still blends, and the engine's own
     rebasing, an offset leaving its zone, does not cut. It costs `Transform` a counter that no record sets. Godot's
     renderer has the same call, `instance_teleport` (`rendering_server.h` at `7c97c29`, checked).
   - (B) A snap past a distance: a guess, which snaps a fast mover and still smears a short teleport.
   - (C) None until a game needs one.
4. **How the engine supplies the default camera and light.** *(Decided 2026-11-27, below: (A).)*
   - *The example:* the hello cube's scene places only the cube. The defaults decided on 2026-11-05 (question 3) are a
     camera looking at the origin and a directional light with ambient light, each an engine record a game patches
     field by field.
   - *The problem:* engine records cannot place anything today (above), so the mechanism is to choose, and with it how
     a game says "not these", such as a game with a camera rig of its own.
   - **(A) Engine prefabs, `camera` and `sun`,** which the engine's `app` record lists as what a world starts with. A
     game moves the camera by patching the prefab (`"prefabs": { "camera": { "Transform": { "position": { "z": 6 } } }
     }`) and starts with its own by replacing the list. `Environment` takes its defaults from an engine record laid
     over its code default. Two cameras drawing one player's view are refused at load, naming both. Unity's default
     scene template (a Main Camera and a Directional Light) and Unreal's default level have this shape: the defaults
     are scene data a project edits.
   - (B) The loader adds the engine's camera when no placed prefab has a `Camera`, and the light when none has a
     `Light`: nothing to write, but implicit, so a game adding one lamp loses the sun silently.
   - (C) Each game places its own, as Godot and Bevy draw nothing without a placed camera: the hello cube grows two
     lines, against the decided defaults.

**Settled by the decided rules, to report, not asked:**
- `Handle` moves to the frame tier, as `ZoneCoord` did for `Pose`, so the list keys a drawn entity by it.
- The drawing is the open platforms', in `kyoten::platform`, which owns the window the renderer borrows: the `Platform`
  contract's header already says the GPU joins it at the step that needs it. `Platform.present` comes after the frame's
  steps and Output.
- A change version is an integer per column per chunk, bumped when the generated world hands that chunk's column to a
  `ref` parameter, and when a row is added. `Transform`'s history (its previous value and the step each sample was
  written at) is kept at the same hand-off, and the extract lists every row of a chunk whose version moved: Unity's
  Entities' semantics, write access over a whole chunk ("updated even when another job or system that has declared
  write access to a component does not actually change the component value", its `ArchetypeChunk.DidChange` docs).
- The blend time: the clock's fraction is kept and handed to the extract. The render time is one base step behind the
  newest settled step, plus the fraction, and samples stamped by step blend at any writer's rate.
- The generated world holds the first scene's `zoneSize` at run time.
- A component offers only what the library draws: the `Box` shape; the standard material's colour, metallic, roughness
  and emissive; a directional light; a perspective camera, with exposure and tone mapping, its player and its view;
  `Environment`'s ambient light and background colour. The first cut's other cases each join with their library row
  (the other shapes; point and spot lights, GFX-4; an orthographic camera, GFX-7; textures and shaders, KYR-10; glTF
  meshes, GFX-2), as the owner put it of GFX-1's part 5 (2026-11-18): "we build what we know and add on as we go".
- What left a world has its place in the list, filled once `Destroy` is built.
- Each camera's `DrawnView`, from what the platform drew, joins the game's own `DrawnView`s before the input source
  reads them.

## Decided

- **2026-11-01, the owner: 2D is a layer.** A 2D scene renders onto a screen layer, over a 3D scene or alone, or into
  a texture that something else uses. So 2D is not a separate engine mode, and a 2D game, a HUD, and a game on a screen
  inside a 3D world are one mechanism. The renderer designed in the spike (questions 2 and 4) leaves room for layers
  and render targets; 2D itself is KYR-49, and the details are question 9.

- **2026-11-05, the owner: question 3, the defaults that keep the hello cube short, decided with components question 7
  and ai-first-api question 1.** "All in all I think I agree on all."
  - **The default makeup of a world:** unless a record says otherwise, one window or canvas, a camera looking at the
    origin, a directional light with ambient light, a lit default material, and a start zone. *(Revised 2026-11-06:
    the app's first scene, with one zone and one layer, replaces the start zone, and one player bound to the local
    keyboard and first gamepad joins the defaults; [components.md](components.md) § Decided.)*
  - **Each default is an engine record** in the engine's content layer, which a game patches field by field
    ([project-database.md](project-database.md) question 11). kama has no default parameters, so defaults live in data.
  - **A mesh requires a transform and a material** *(confirmed at components question 8, 2026-11-06)*, so a prefab
    that lists only a mesh is drawn.
  - **Left to question 2:** which scene-layer types carry these defaults. The sketch and the reasons are in
    [components.md](components.md) § Decided, question 7.

- **2026-11-07, the owner: questions 1, 2 and 4.** "All of this sounds good to me so far." And the bar they set with
  it: *"Three.js has become THE primary prototype for AI development due to th ease of use and ability to run on browser
  seamlessly... we want kama graphics to be the same ease of use but cross platform. It also must be production grade
  for kyoten to compete with Unreal, Unity, GoDot, etc."* and *"We need kyoten to be competitive in graphics so it must
  be able to do amazing shaders and visuals. We will build as we go."*
  - **The bar is two at once:** Three.js's ease of use (a lit mesh in a few lines, in any browser) on every platform,
    and production-grade visuals and shaders that compete with Unreal, Unity and Godot. Three.js, and the other engines
    below, are the references for the library's API.
  - **The donors, re-checked the same day at the owner's request:** friendly-fire-department and the-mallow-man have no
    commits since the harvest. cosmic-forge has 58, none in `render`: they are its asset pipeline, with LODs by a budget
    the game sets, baked normal maps, glass as an alpha map, and metallic-roughness maps. Its `render` already reads
    glTF's core material (base colour, metallic-roughness, normal, occlusion and emissive textures; alpha opaque, mask
    and blend) with Khronos PBR Neutral tone mapping, and has no shadows, no instancing and no native leg.
  - **The references, read the same day by a research agent and checked here at their source:**
    - **three.js r187** (2026-10-30): `WebGPURenderer` *"can automatically fall back to using a WebGL 2 backend"*, and
      *"The renderer itself is still in an experimental state although its maturity level has been greatly improved
      in the last years"*. Its shaders are TSL, node expressions in JavaScript that are *"transpiled to WGSL or GLSL
      depending on the available backend"*; post-processing is `RenderPipeline` (renamed from `PostProcessing` in
      r183), which *"replaces the previous instance of `EffectComposer`"*. Its manual's lit spinning cube is 35
      non-blank lines, on `WebGLRenderer`.
    - **Render graphs are split:** Bevy removed its render graph in 0.19 (*"The RenderGraph API has been removed.
      Render passes are now systems that run in Core3d or Core2d schedules"*); Babylon.js 9.0 made its Frame Graph a
      v1 feature; Unity 6.4 removed URP's compatibility mode for custom passes in favour of its render graph.
    - **Shaders:** WGSL has no imports (*"A WGSL program is composed of a single WGSL module"*). Bevy 0.20 writes its
      shaders in WESL, which adds `import` and `@if` and is translated to plain WGSL (*"WESL support is always enabled.
      GLSL support has also been removed"*), and naga_oil, its predecessor, is archived.
    - **glTF's lights** (KHR_lights_punctual, ratified): point and spot *"use luminous intensity in candela (lm/sr)
      while `directional` lights use illuminance in lux"*.
  1. **Question 1: `@kama/graphics` starts from cosmic-forge's `render`:** the only donor shaped as a library, with no
     module statics, glTF's core material with skins and clips, and an offscreen readback a headless check can measure.
     It lacks a native leg, shadows, instancing, more than one light and post-processing.
  2. **Question 1: the-mallow-man's techniques come over one at a time,** each when a measurement or an example asks
     for it (shadows first; instancing as draws near 10⁴), with its costs per technique on a Steam Deck as the bar.
     Its game-shaped frame uniform and its 63 statics stay behind. friendly-fire-department's batcher and MSDF text
     become the 2D screen layer later (KYR-49).
  3. **Question 1: one renderer, two consumers.** cosmic-forge depends on `@kama/graphics` in place of its own copy,
     which answers [content-pipeline.md](content-pipeline.md) question 5: shared, not forked. `@kama/gpu` (KYR-52) is
     built first, and the library on it.
  4. **Question 2: three tiers, named by their packages,** so the old "scene layer" needs no new word: **`@kama/gpu`**,
     safe WebGPU handles; **`@kama/graphics`**, meshes, materials, lights, cameras, render targets and passes, naming
     no engine concept; and **kyoten's render module**, the Output processors that read render components and drive
     the library, with views, screen layers and quality per machine.
  5. **Question 2: no general render graph at first.** Each view runs a fixed list of passes (shadows, opaque,
     transparent, post-processing, then the screen layers composed), with render targets first-class, since 2D as a
     layer needs them. A frame graph comes when the number of passes asks for one; the references above go both ways.
  6. **Question 2: what a game writes:** records for everything the defaults cover; custom shaders as WGSL assets a
     `Material` names (KYR-10); and anything else in its own Output processor on `@kama/graphics`, the escape hatch
     of [web-and-native.md](web-and-native.md) question 1.
  7. **Question 2: the day-one render components' fields, a first cut KYR-9 refines:**

     | Component | Fields (default) |
     |---|---|
     | `Mesh` | `shape`, `Box`, `Sphere`, `Plane` or `Cylinder`, or `asset`, a mesh from a glTF file; `castShadows` (true) |
     | `Material` | `color` (white), `metallic` (0), `roughness` (0.5), `emissive` (black), `texture` (none; six maps since 2026-12-30, § Decided), `transparent` (false), `shader`, a WGSL asset (none: the standard lit material) |
     | `Camera` | `projection`, `Perspective` or `Orthographic`; `fov`, vertical, in degrees (60); `near` (0.1 m), `far` (1000 m); `target`, the view it draws into (the screen) |
     | `Light` | `kind`, `Directional`, `Point` or `Spot`; `color` (white); `intensity`, in glTF's units, lux for a directional light and candela for a point or spot; `range`; `cone` (a spot's); `castShadows` |
     | `Environment`, a world component | `ambient`, a colour and an intensity; `background`, a colour or a sky image; `fog` (none) |

  8. **Question 4: Output extracts, and the GPU work reads only what was extracted.** The render module's Output
     processors read the settled world and write what is drawn into the library's buffers: one per-object buffer,
     written once a frame ([web-and-native.md](web-and-native.md) question 6). Interpolation, each component's `blend`
     at the frame's time, happens in this pass, and so does the camera-relative position (a zone and an offset), which
     keeps the GPU's floats small.
  9. **Question 4: serial by default:** the due steps, then extraction, then recording, on one thread. Only what is
     drawn is copied, nothing adds latency, and it is the single-threaded web build's only shape.
  10. **Question 4: pipelined when measured.** With threads on, recording and submitting frame N may overlap the next
      steps, since it reads only extracted data. It costs up to a frame of latency (friendly-fire-department's
      warning), so it is a switch a game turns on by measurement, like the job pool.
  11. **Question 4: no double-buffered world,** which would copy every column each step. The `history` a component's
      record asks for already keeps the previous values interpolation needs.

- **2026-11-07, the owner: how shaders are written,** proposed for the bar's "amazing shaders and visuals" and filling
  in question 2's item 6. "All sounds good to me so far."
  - **The evidence,** besides the references in the entry above: WESL's Rust implementation has a C library, `wesl-c`,
    and a command-line tool, `wesl-cli`, among its crates (`webgpu-tools/wesl-rs`, read 2026-11-07), and its site says
    *"C bindings are available in the Rust implementation"*. three.js's `WebGPURenderer` does not support
    `ShaderMaterial`, `RawShaderMaterial` or `onBeforeCompile`, so its custom shaders are TSL. Unity's Shader Graph,
    Unreal's Material Editor, Godot's visual shaders, Babylon.js's Node Material Editor and three.js's TSL each pair a
    shader language with a graph of nodes for materials.
  1. **WGSL is the shader language, with WESL for imports.** WGSL is what the browser runs, and Dawn and wgpu-native
     take it natively, so a shader is never translated between languages. kyoten's tools translate WESL's `import`
     and `@if` to plain WGSL at build, and again on save in development so a shader hot-reloads, through `wesl-c` or
     `wesl-cli`; nothing extra ships. The engine's own shaders (the standard lit material, shadows, post-processing)
     are WESL modules a game imports.
  2. **Materials are node graphs, kept as records.** The standard lit material has slots (base colour, normal,
     metallic, roughness, emissive, opacity, a vertex offset), and a material fills any of them with an expression of
     nodes: textures, noise, time, mixes, a fresnel. That is TSL's model and the node editors'. In kyoten the graph is
     data, so an agent writes it, the editor draws it, and it hot-reloads, layers and is checked like any record. The
     graphics library compiles a graph to WGSL, and a kama builder API makes the same graph from code, as TSL does in
     JavaScript.
  3. **Full WGSL when nodes are not enough.** A material may replace a slot, or a whole vertex or fragment stage, with a
     WGSL or WESL function that imports the engine's modules, as a Bevy material does. Nodes never cap what a shader
     can do.
  4. **Compute shaders for visuals:** GPU particles, post effects and culling, written the same way and run in Output.
     Never the simulation, which stays on the CPU because WGSL's floats are not reproducible
     ([replay-and-determinism.md](replay-and-determinism.md) question 1, KYR-64).
  - **The production features grow as the examples ask,** with the-mallow-man's measured techniques as the reference:
    shadows, instancing, a post-processing stack (tone mapping, bloom, anti-aliasing), many lights, then global
    illumination and the rest. Their order is not decided here.

- **2026-11-10, the owner: Three.js is a reference for ease of use, never a limit; the bar is the state of the art.**
  "I only reference Three.js as I noticed it is being used very successfully by AI today. I DO NOT want us to be
  limited by any decisions Three.js has made or anything it can not do. We need to be able to do what Unreal and Unity
  and Godot can do graphics wise as well. AKA we need to be able to do the state of the art in graphics." Of the
  library: "a fully featured and easy to use library for general graphics applications much like how Three.js has
  become that for the web." Decided with how the libraries grow ([architecture.md](architecture.md) § Decided,
  2026-11-10).
  - **The bar, restated:** ease of use like Three.js's (a lit mesh in a few lines, in any browser and natively), and
    capability at the state of the art as Unreal, Unity and Godot reach it.
    - Where Three.js and the state of the art differ, the state of the art wins, and the ease of use is kept on top.
    - This sharpens the 2026-11-07 bar: Three.js is a reference for how easy the library is to start with, never for
      what it can do.
  - **A design pass before any graphics code** (KYR-68), its questions asked in full like the spike's:
    - **the object model in kama's terms:** no garbage collector, no inheritance, and RAII, so nothing is disposed by
      hand, as Three.js's `dispose()` asks;
    - how close its names sit to Three.js's;
    - **the renderer's core:** the decided fixed pass list, pipeline and bind group caches, the per-object buffer, the
      node-material compiler with WESL, and a linear-light workflow with HDR and tone mapping;
    - **beyond WebGPU:** where the state of the art needs what WebGPU does not have yet (hardware ray tracing, mesh
      shaders), and wgpu-native's native extensions (its `wgpu.h` lists ray queries), how a feature beyond the web is
      offered without breaking "web first, native at parity";
    - **the feature map:** every feature of Three.js and of the engines, each with its status, the example that needs
      it, and its test and budget. Among them:
      - geometry, materials and PBR with image-based lighting, lights, shadows and cameras;
      - textures and loaders, and animation;
      - post-processing, instancing, picking, helpers and text;
      - 2D, XR multiview, and the state of the art beyond Three.js (global illumination among it).

    The pass writes the package's `SPEC.md` and `ROADMAP.md`.
  - **Every example is a test:** a headless readback and a golden image with a tolerance, on web and native.
  - **Pay for what you use:** a feature a program does not use drops out at link time, measured from the first slice,
    since the cube's web budget is 150 KB.
  - **Non-game examples** come after the cube, beside the games, to keep the library general: an editor viewport, a
    product viewer and a data visualization.
  - **The decided path stands, and the pass builds on it:** cosmic-forge's `render` as the start, the-mallow-man's
    techniques one at a time, the three tiers, the fixed pass list, and WGSL with WESL and node materials.

- **2026-11-11, the owner, during the graphics design pass (KYR-68): native reaches the state of the art, and the web is
  the floor.** "recall we also want native state of the art... not just web. web is probably lowest common denominator
  but output doesn't feed the simulation. so graphics fidelity can be better native if needed. or even on different
  machines"
  - This restates the 2026-11-04 rule for the library: output differs per platform over one simulation. Output never
    writes the simulation, so a machine's fidelity is its own and determinism is untouched.
  - **So a technique the web cannot run yet stays in scope natively:** hardware ray tracing, mesh shaders, 64-bit
    atomics (Nanite-class geometry, virtual shadow maps), bindless resources and multi-draw indirect with a count.
  - **Fidelity may differ by machine on one platform too**, as the render module's quality per machine already says.
  - **How a technique beyond the web is offered**, and how the library reaches it natively where wgpu-native's C API
    does not (its `wgpu.h` v29 can request ray queries but builds no acceleration structure, and has mesh shaders
    commented out; [../research/graphics.md](../research/graphics.md) § 3), is the pass's question of what goes beyond
    WebGPU.

- **2026-11-11, the owner: the graphics design pass, area 1, the object model** (KYR-68;
  [../research/graphics.md](../research/graphics.md) § 4 and its two probes). Four questions, each answered as
  recommended.
  1. **Two tiers in `@kama/graphics`.** "Sounds great to me."
     - **A flat core** of packed instances, written into the per-object buffer once a frame (question 4's item 8).
       kyoten's render module drives it, creating an instance per entity and dropping it with the entity.
     - **A scene graph built on it,** for ease of use: a mesh node owns one core instance and pushes its world transform
       when it changes.
     - These are Godot's servers with its nodes over them, and Bevy's render world under its main world. A scene graph
       alone would make kyoten copy its world into a second tree; a core of handles alone is hard to start with.
  2. **Assets are shared handles:** geometry, materials, textures and render targets. "Sounds good."
     - `copy` shares one object, as `@kama/gpu`'s handles do. The last drop frees it once the GPU has finished, so
       nothing is disposed by hand.
     - Editing a shared material changes every mesh that uses it, as in Three.js and Bevy.
     - **A separate one is `clone()`** (the owner: "Can the explicit copy of settings be a 'clone' operation?"). It is
       an instance method, `fn This clone()`, as kama's SPEC spells the self-type's copy. Measured on 0.9.911: the
       clone is independent, and changing it leaves the original alone.
     - A clone copies its own settings, and what it names stays shared: a material's clone keeps the same textures,
       as Three.js's `clone()` does. A geometry's clone copies its vertex data.
  3. **Scene nodes are held through `Shared` by both the program and the scene,** with a `Weak` link to the parent. A
     node lives until its last holder drops it. "I think this sounds good so far."
     - **Costs, accepted:** kama checks two `Shared` handles at run time, so a callback that changes the tree during
       the renderer's walk traps. A forgotten handle keeps an object alive, so the renderer counts what is alive, as
       Three.js's `renderer.info` does.
  4. **Typed node kinds behind one node contract:** `Mesh`, `Group`, the lights and the cameras.
     - Each kind embeds a shared node part (transform, children, parent). The scene holds the contract, and the program
       holds a typed handle to the same object.
     - The owner: "Kyoten uses the component model itself but the graphics model is probably better suited to the
       typed model like Three.js as you recommended. Also as you stated kyoten uses the other interface anyway."
     - **Cost:** kama contracts have no default methods, so each kind forwards to its node part. That boilerplate is in
       the library, never in a program.

- **2026-11-11, the owner: the graphics design pass, area 2, the names** (KYR-68; [../research/graphics.md](../research/graphics.md)
  § 4's third probe). Four questions, each answered as recommended.
  1. **Three.js's type names where the concept is the same:** `Scene`, `Group`, `Mesh`, `PerspectiveCamera`,
     `OrthographicCamera`, `AmbientLight`, `HemisphereLight`, `DirectionalLight`, `PointLight`, `SpotLight`,
     `BoxGeometry`, `SphereGeometry`, `PlaneGeometry`, `Texture` and `RenderTarget`. "Yes."
     - AI models know Three.js's vocabulary deeply, and someone coming from Three.js maps one to one.
     - **Where the concept differs, the name is the library's own, with the reason recorded.** The renderer is
       `Renderer`, not `WebGPURenderer`: it runs every backend, and ai-first-api names a capability, never a platform.
       Material names follow area 3's material model.
  2. **`make` takes, by name, what defines an object.** Every other setting starts at Three.js's default and is changed
     afterwards through its property. A setting that can only be chosen at creation goes in an options value
     (`openWith(…, options:)`, as `@kama/window` does).
     - The owner: "Note that kama does have named ctors so you can create different ctors with different parameters and
       such if needed. but for defaults yes we don't do default params."
     - **So a common second way to make an object is a named ctor of its own,** under kama's rule (KR-367): a
       `with<Setting>` such as `BoxGeometry.withSegments(…)`, or a `from<Input>` such as `Texture.fromImage(…)`.
       Defaults are never parameters.
  3. **Each property is a pair, after kama's own `view()`/`viewMut()`.** `position()` is a `const fn` that reads it.
     `positionMut()` hands back a `ref` and marks its owner changed, so the renderer re-uploads only what changed and a
     program never sets a `needsUpdate` flag. Three.js's helpers come under their names: `rotateY`, `translateX`,
     `lookAt`. "Seems good so far."
     - **The owner assumed "the access call is optimized away so it is like accessing a property directly". Measured
       the same day, on kama 0.9.911's release flags:**
       - The probe's kept C was compiled at `-O3 -DNDEBUG`, as kama's native release does, into an unstripped object.
       - In the program's function, `cube.positionMut().x = 2.0` is two stores: the changed flag and the value
         (`movb $0x1,0x18(%rsi)`, then `movl $0x40000000,(%rsi)`). `rotationMut().y += 0.01` is the flag and a load,
         add and store. Neither accessor is called.
       - **The one cost beyond a field access** is kama's exclusivity check on a `Shared` object: two compares against
         the thread's open accesses before a write. Any `Shared` object pays it, with or without an accessor.
       - kama emits a whole program as one C file, `std` included, so a library's accessors inline into a game's code
         too.
  4. **Units:** "Sounds good to me."
     - **Angles are radians in every call,** and the parameter's label says so (`rad:`, `fovRad:`), as `std::math` does.
       This departs from Three.js's `fov` in degrees on purpose: Three.js's habit of writing `fov: 75` must not compile
       into 75 radians. kyoten's `Camera` record keeps its decided `fov` in degrees, and the render module converts.
     - **Colors are written in sRGB** and converted to a linear working space, as Three.js's color management does.
     - **Lights use physical units:** lux for a directional light, candela for a point or spot, as glTF does.
     - **Axes:** Y up, right-handed, metres, as kyoten already decided (components question 9).

- **2026-11-11, the owner: the graphics design pass, area 3, the renderer's core** (KYR-68;
  [../research/graphics.md](../research/graphics.md) § 2 and § 5). Five questions, each answered as recommended. The
  second, the materials, was asked again with the survey the owner asked for.
  1. **Clustered forward ("Forward+") is the one lighting path,** with a depth prepass and 4× MSAA by default. "Sounds
     good to me so far. Your research is likely more ahead than my recollection on what is state of the art."
     - **How it works:**
       - a compute pass sorts the lights into screen clusters, and runs on WebGPU;
       - the depth prepass removes overdraw, and writes normals and motion vectors when an effect asks for them (SSAO,
         SSR, TAA);
       - 4× MSAA is on by default, the one multisample count WebGPU guarantees on every device;
       - one path serves opaque, transparent, XR and mobile.
     - **Why not deferred:** a G-buffer costs memory bandwidth, which mobile and Quest have least of. It cannot take
       MSAA, and transparency needs a forward pass anyway.
     - **The engines agree:** Godot's renderer is clustered forward, with no deferred path. Unity's URP offers Forward+
       and Deferred+. Bevy is clustered forward, with deferred optional. Unreal uses forward for MSAA and VR. The
       the-mallow-man reference is forward with clustered lights.
     - **Later, natively:** a visibility buffer comes with Nanite-class geometry, in the area beyond WebGPU. Deferred
       comes only if a measurement asks for it.
  2. **Three.js's mesh materials are typed presets over the one node-material system.** The owner first asked: "I
     thought materials were programmable with shaders and such? What do the others do? I assume typing them has
     advantages?" Then, with the survey (research § 5): "All of this sounds great so far."
     - **The presets keep Three.js's names:** `MeshBasicMaterial` (unlit), `MeshLambertMaterial`, `MeshPhongMaterial`,
       `MeshStandardMaterial` (glTF's metal-roughness), `MeshPhysicalMaterial`, `MeshToonMaterial`,
       `MeshNormalMaterial`, `MeshMatcapMaterial`, `LineBasicMaterial`, `PointsMaterial`, `SpriteMaterial` and
       `ShadowMaterial`. Each is a node graph over the standard slots, as three.js r187's `StandardNodeLibrary` maps
       its 13 classic materials to node materials.
     - **A preset's settings are values, so changing one never compiles a shader.** A thousand standard materials in a
       thousand colors share one pipeline, and with item 4 they can be drawn together. This is what Unreal's Material
       Instances give.
     - **A preset stays programmable:** any slot can be replaced by a node expression or by WGSL, and the rest of the
       preset (lighting, shadows, fog) is kept. three.js's `colorNode`, `roughnessNode` and the rest, and Bevy's
       `ExtendedMaterial`, do the same. Each replaced slot is a new graph, and so one new pipeline, compiled off the
       frame (item 3).
     - **`MeshPhysicalMaterial`'s extras are glTF's extensions,** so a glTF file loads unconverted: clearcoat, sheen,
       transmission, iridescence, anisotropy, dispersion, specular, IOR, volume and emissive strength.
     - **Why typed:**
       - the names and types are checked, where Unity's string property names fail silently (`_BaseColor` under URP,
         `_Color` in the built-in shader);
       - glTF maps onto the presets directly;
       - a preset is the shortest way to start.
     - **What it costs:** the list is fixed, so a material outside it is a slot override or WGSL. Layered materials like
       Unreal's Substrate go on area 5's feature map.
  3. **Pipelines are compiled off the frame, never as a hitch.** "It sounds like this is the production answer and
     likely what we start with. We are a highly parallel system so hopefully kyoten can make this work well."
     - **How it works:**
       - a pipeline is cached by a hash of what made it: the material's graph, the vertex layout, the pass, the target
         formats and the multisample count;
       - it is compiled when an object first appears, and the object draws a frame or two late, never by stalling the
         frame;
       - `renderer.compile(scene:)` compiles a whole scene ahead, as three.js's `compileAsync` and Unreal's precaching
         do;
       - a pipeline cache on disk comes later, natively.
       - **Widened 2026-11-18** (part 5's question 1, below): what a draw does while its pipeline compiles is the
         program's, the material's general form by default.
     - **Measured the same day** (research § 5): one lit-sized pipeline takes about 24 ms on one thread, a frame and a
       half at 60 Hz.
     - **Where the compiling runs:**
       - on the web, in the browser's `createRenderPipelineAsync`;
       - natively, by the ordinary call on worker threads, because wgpu-native's asynchronous call is
         `unimplemented!()` (v29.0.1.1 and trunk). wgpu-native compiled 48 pipelines 4.7× faster on 8 threads than on
         one, with no errors.
       - So kyoten's parallelism serves this directly: natively, its workers compile.
  4. **Per-object data and automatic instancing.** "So far I think this sounds good from what I can tell."
     - **The per-object buffer:** the core's instances are one storage buffer of records: the world matrix, the
       previous frame's matrix for motion vectors, the material and flags. A vertex shader reads its record by instance
       index, as cosmic-forge's renderer already reads vertex data from storage buffers.
     - **Draws are sorted** by pipeline, then material, then mesh.
     - **Instancing is automatic:** objects that share a mesh and a material become one instanced draw, as Unity's GPU
       Resident Drawer and Bevy do. three.js's explicit `InstancedMesh` stays, as a convenience.
     - **Textures:** a bind group per material on the web, which has no bindless yet. Natively, one array of textures
       where the device offers one, in the area beyond WebGPU.
  5. **Linear HDR throughout, tone mapped at output, AgX by default.** "Sounds good so far."
     - **The working space:** rendering is in linear HDR, in a 16-bit float target, and output is sRGB.
     - **The default curve is AgX:** it is filmic and takes saturated highlights gracefully, and Blender, Godot, three.js
       and the-mallow-man all offer it.
     - **The other curves are options:**
       - Neutral (Khronos PBR Neutral) for faithful colors, as a product viewer wants and cosmic-forge's viewer uses;
       - ACES and Reinhard;
       - none.
     - **Why a default at all:** three.js defaults to no tone mapping (`NoToneMapping`, r187's `Renderer.js`), so a
       bright light clips to flat white.
     - Output to HDR displays comes later, in the feature map.

- **2026-11-11, the owner: the graphics design pass, area 4, beyond WebGPU** (KYR-68;
  [../research/graphics.md](../research/graphics.md) § 2, § 3 and § 6). Five questions, each answered as recommended.
  1. **One API everywhere; each technique is a ladder of methods.** "4.1 sounds ideal to me."
     - **The ladders,** each method naming the GPU features it needs, best first:
       - global illumination: hardware ray traced, software traced, light probes, ambient;
       - shadows: virtual shadow maps, cascaded with soft edges, plain cascaded;
       - geometry: virtualized clusters, then LOD meshes;
       - draws: GPU-driven with one multi-draw, GPU culling, CPU culling;
       - textures: one bindless array, then a bind group per material.
     - **The renderer reports what the device can do,** per technique, in its own terms
       (`supportsAntialiasing(method:)`). This first said "as three.js's `hasFeature` does"; GFX-1's part 5, step 4's
       question 2, made it per technique.
     - **Quality presets** (low, medium, high, ultra) set every technique at once, as Unreal's scalability groups do,
       and a program can set one technique directly.
     - **A missing feature never stops a program:** the renderer takes the next method down and reports the one it
       chose. Bevy's virtual geometry exits the process instead, and its Solari refuses to load.
     - **kyoten's render module picks the preset per machine,** as its quality per machine already says (question 2).
     - **Every method is tested:** each has a golden image of its own, run on the platforms that have it.
  2. **Hardware ray tracing natively: help land wgpu-native's open PR #630.** "Option A sounds good. We have no control
     of the maintainers choice obviously but it would be good to test the state of the art. OK to build and run."
     - **PR #630 already declares the C API:** acceleration structures, built and compacted, and mesh pipelines and
       draws (research § 6). So no library of kyoten's own, and no C API of its own, is written.
     - **The work:**
       - build the PR, test ray queries and mesh shaders on our hardware, and report or fix what is found, in the PR;
       - until it merges, `@kama/gpu` pins a build of its branch for the native ray-tracing leg only. That pin is a
         stopgap, replaced by wgpu-native's release once the PR merges.
       - Anything posted to gfx-rs waits on the owner's go-ahead, since it is public.
     - **`@kama/graphics` keeps acceleration structures out of a program's way.** A program asks for ray-traced
       shadows, GI or reflections (item 1's top method), and the library keeps a bottom level per mesh and a top level
       per scene.
       - gpuweb's proposal (#11054, 2026-10-13) shares wgpu's concepts with one object in place of two, so when
         browsers ship it the web gains the method with no change to the library's API.
       - A program that wants its own ray queries in WGSL uses `@kama/gpu` directly.
     - **When:** the path is decided now, and the work comes when the feature map reaches ray tracing.
     - **Probed the same day,** with the owner's OK to build and run the PR (research § 6), over Vulkan on the AMD Radeon
       880M:
       - ray queries matched the CPU on every ray of a grid;
       - about 1 G coherent rays a second against half a million triangles (wall clock);
       - a task and mesh pipeline drew its target pixel for pixel;
       - there were no validation errors.
     - **Rejected:**
       - waiting without helping: slow, and uncertain;
       - a wrapper of kyoten's own over Rust's wgpu: it duplicates #630 and would share wgpu-native's internal
         handles;
       - Vulkan, D3D12 and Metal directly: a second GPU backend per platform, against the one WebGPU-shaped interface.
  3. **Virtualized geometry natively first, on the 64-bit atomics wgpu-native v29 already has.** "yes"
     - Bevy's virtual geometry runs without mesh shaders: it rasterizes small triangles in compute.
     - **Mesh shaders come later,** as a faster method once a measurement shows they pay, by item 2's path. On the web
       they are in gpuweb's Milestone 4+.
     - **On the web, Chrome's `atomic-vec2u-min-max`** (a 64-bit min and max) is to be measured for the technique's
       visibility buffer when the feature map reaches it.
  4. **Our own temporal upscaler, in WGSL, on every platform.** "yes"
     - **Vendor upscalers come later, natively, each an optional package of its own,** so a vendor SDK's license
       stays out of the MIT/Apache library: NVIDIA's DLSS, Intel's XeSS and AMD's FSR.
     - **They need a native handle wgpu-native does not expose:** the raw Vulkan or D3D12 device. Bevy's DLSS reaches
       it through wgpu's `as_hal`. That is one more C API addition, by item 2's path.
     - AMD's FSR 2 is published as open-source compute shaders, a possible start for our own; its license is checked
       when the row comes up.
  5. **WebGPU is the web's only backend, with no WebGL 2 fallback.** "yes. If we find a need in the future we can
     always add that... but webgpu for now is best. We also will likely not target the browser for Meta quest
     either... It is good to support it but native meta quest is more important up front anyway."
     - **Why:** area 3's core needs what WebGL 2 lacks: compute for the light clusters and culling, and storage buffers
       for the per-object records. A WebGL 2 backend would be a second, lesser renderer, with GLSL shaders and a doubled
       test matrix.
     - **The gap, as of the research:** Firefox on Linux, Android and Intel Macs, and Chrome on Linux. Safari, Chrome,
       Edge and Firefox on Windows and Apple silicon all have WebGPU.
     - **A page without WebGPU says what is missing** and which browsers work, and native builds cover those players.
     - **The Quest:** the owner's note matches what is decided. Players reach Quest natively first, and the Quest
       browser serves development ([web-and-native.md](web-and-native.md) question 8, item 7, 2026-11-07).

- **2026-11-11, the owner: the graphics design pass, area 5, the feature map** (KYR-68;
  [../research/graphics.md](../research/graphics.md) § 7 and § 8). Five questions, each answered as recommended, with one
  condition on budgets. This closes the design pass.
  1. **The map is `@kama/graphics`' `FEATURES.md`, one row per feature, and its `ROADMAP.md` orders it.** "5.1 sounds
     good. I assume mentioning the name of the engine isn't an issue with legal or anything?"
     - **A row says:** the feature; what three.js and the engines call it; its methods best first, each with the GPU
       features it needs; its status (`planned`, `partial` or `built`); the example that first needs it; its test; and
       its budget.
     - **`tools/check-features.sh` holds every row complete:** a status from the set, a declared example or `asked`, a
       unique test that `tests/` has once a method is built, a budget once a method is built and none before, and every
       example scheduled by a live roadmap row. Each of its 13 failure cases was seen to fail on a mutated map.
     - **Naming the other products, answered:** referring to a product by its name, to say what a feature is called
       there, is the accepted use of a trademark (in the US, nominative fair use), on four conditions the map keeps:
       - the words only, never a logo;
       - never in a name of ours: a package, a type or a tool;
       - nothing that suggests affiliation or endorsement, and a notice in the map saying so;
       - each name spelled as its owner spells it.

       What the owners publish agrees (research § 8): Unity's guidelines let its wordmarks "describe or … refer to
       Unity products" and forbid them in another's product name, and the Godot Foundation's forbids its name for a
       commercial engine or a company. Copyright is the stricter line: no code or text is copied from Unreal or
       Unity, whose source is under their own licenses, and code adapted from three.js, Godot or Bevy (MIT, or MIT or
       Apache) keeps its notice. This is the usual practice, not legal advice.
  2. **The order, slice by slice, each driven by an example.** "5.2 sounds good so far and may change."
     - A lit cube, a level, a product viewer, a shooter's level, stereo on Quest 3 natively, an editor viewport and a
       data visualization, then the state of the art as programs ask: global illumination, reflections, virtual shadow
       maps, virtualized geometry, sky and atmosphere, large outdoor worlds, characters, a reference path tracer,
       vendor upscalers and HDR displays (`@kama/graphics`' GFX-1 to GFX-17).
     - **The library's examples are its own,** named by the kind of program they stand for, since it names no engine
       or game. Each mirrors what one of kyoten's needs: the hello cube (KYR-14), level A2 (KYR-11), the fps example's
       first version (KYR-65), Quest (KYR-33) and the editor (KYR-26).
     - **Quest may move earlier.** Its graphics needs are small (multiview, foveation, space warp), and what gates it is
       kama's Android app (KY-2), the XR package (KYR-31) and `@kama/gpu`'s Android surface (GPU-11).
  3. **Each feature's budget is two ratchets, set by measurement, and a budget never limits what is built.** "5.3
     sounds good... I don't want to limit what we build though so we should be careful about this."
     - **The two numbers:** the web code a feature adds (KB, brotli) and its GPU time on each reference machine at
       that machine's default preset, from timestamp queries.
     - **The owner's condition, as the rule:**
       - a feature or method enters with whatever it first measures; a budget is a measurement, never a gate on
         building;
       - a ratchet fails only when something already built gets costlier, and raising one is a change with its reason,
         never a refusal;
       - a method's cost on a machine decides whether a preset turns it on there, never whether it exists: a path
         tracer exists on the Steam Deck, off by default;
       - a program pays only for what it uses, since an unused feature drops out at link time, so a heavy feature costs
         other programs nothing;
       - a GPU time is compared within a tolerance measured from its own noise, so noise never fails a build.
     - The hello cube's whole-program gauge of 150 KB stands ([web-and-native.md](web-and-native.md) question 4).
  4. **Goldens from a software GPU in CI, checked perceptually on the reference machines.** "5.4 sounds good so far."
     - CI renders goldens on a software GPU and compares them tightly: WARP on Windows (probed, research § 7),
       lavapipe on Linux, and SwiftShader on the web once it is verified in the pinned browsers.
     - On the reference machines the same scenes are compared with a perceptual metric (NVIDIA's FLIP), at a tolerance
       set by measurement.
     - A method a software GPU cannot run, such as hardware ray tracing, has goldens per GPU vendor.
     - A golden changes only through an explicit update command, with its diff reviewed.
  5. **The library's scope.** "5.5 yes"
     - **In `@kama/graphics`:** every rendering technique, sky, water, terrain and vegetation rendering among them; the
       scene graph; loaders for render formats (glTF, KTX2, HDR, EXR); clip playback with skinning and morph targets;
       text; and helpers and controls, as three.js offers them.
     - **Elsewhere:** animation state machines and blend graphs (kyoten's animation module); UI (`@kama/ui`); physics
       and audio; and build-time baking (texture compression, LODs, meshlets, lightmaps), which is the content
       pipeline's (KYR-29). The library reads what is baked, and offers runtime versions where three.js does, such as
       mipmaps and tangents. Other model formats become glTF in the content pipeline.
  - **What the pass wrote** (kama-graphics, the same day), each document to one purpose as decided on 2026-11-10
    ([architecture.md](architecture.md) § Decided, the eighth session, item 2):
    - `ROADMAP.md` and `ROADMAP_DETAIL.md`, GFX-1 to GFX-18, held by `tools/check-roadmap.sh`, ported from `@kama/gpu`'s;
    - `FEATURES.md`, 162 features, all `planned`, 20 of them `asked` (no planned example needs them yet), held by
      `tools/check-features.sh`;
    - `SPEC.md`, which says only that nothing is built: a spec is what a package is, never what it will be, so it grows
      from GFX-1. Until then the decided design is `AGENTS.graphics.md`'s brief and this § Decided.
- **2026-11-14, the owner: GFX-1's four questions** (`@kama/graphics`' first slice, a lit cube; its `ROADMAP_DETAIL.md`
  § cube). Each was measured first ([../research/graphics.md](../research/graphics.md) § 9, `.scratch/gfx1-probe/` and
  `.scratch/gfx1-nodes/`), asked in full in the chat on 2026-11-13, and answered the next morning:
  1. **Reversed depth, always, on a 32-bit float depth buffer** ("I will take your recommendation").
     - The measurement: two surfaces a fraction apart, near 0.1 m and far 10 km. The standard convention got 87% of
       pixels wrong or tied at 1 km with 10 cm between them, and every pixel at 5 km with 50 cm; reversed depth got none
       wrong at any distance or gap tried, down to 5 cm at 5 km, and so did reversed depth with an infinite far plane.
       Near the camera the frame is the same bytes either way.
     - There is no option for the standard convention, one way to do a thing: three.js keeps it by default only for its
       existing code (`reverseDepthBuffer`), and this library has none.
     - A camera keeps three.js's finite `far` by default, and takes an infinite one.
     - A pass that needs stencil uses depth32float-stencil8 where the device has it (an optional WebGPU feature), and
       depth24plus-stencil8 otherwise.
     - WGSL of a program's own that reads depth (fog, soft particles) gets a helper in the library's shader modules
       that turns a depth into a distance, so nobody writes the convention by hand.
  2. **Typed nodes** ("It sounds like typed is the production answer. We lean that way typically."). One node type per
     WGSL type (`FloatNode`, `Vec3Node`, …), operators by operand type, functions with named arguments, and a slot typed
     by what it holds, so a float in a colour slot or a vec4 used as a colour does not compile. A node is a reference,
     as TSL's are: handing one on shares it (`Copyable<This>(bare: copy)` over a shared expression).
     - Until kama fixes KY-55, a number goes on the left (`0.5 * x`), since a type cannot overload one operator for both
       itself and a number on the right. **Fixed in kama 0.9.947** (2026-11-14, kyoten's pin since that day's bump): a
       number goes on either side, as in WGSL (`.scratch/gfx1-nodes-947/`: `sin(x: time()) * 0.5 + 0.5`).
     - **The owner asked whether the node types are a bound list, and whether custom node types are possible.** The
       answer, measured in the sketch the same morning: the *value* types follow WGSL's own, which are few and fixed
       (scalars, vectors, matrices, structs), and what a node *computes* is open. Custom nodes are part of the API, in
       three ways, all checked by kama like the library's own:
       - a kama function from typed nodes to a typed node, as TSL's `Fn()` is (`fn FloatNode rim(...)`);
       - a WGSL function wrapped as a typed node, as TSL's `wgslFn()` is: its kama signature types it, and the WGSL is
         checked when the material's shader compiles;
       - a node type of a program's own, such as a WGSL struct with typed parts (a `Ray` with `origin()` and
         `direction()`), implementing the library's node contract (`Node<T is This>`), so it goes wherever the library
         takes any node: the library's generic `select` took it, and refused a vec3 on one side and a float on the other.

       Proposed with the answer, for the owner to object to: the contract is public from GFX-1, and the three ways
       arrive as the examples need them, with the full-WGSL escape (§ Decided, 2026-11-07) beside them.
  3. **Software goldens, one per software GPU, compared byte for byte** ("I will take your recommendation").
     SwiftShader runs WebGPU in Edge 157 with no extra flag and in the pinned Chrome for Testing with
     `--enable-unsafe-swiftshader`, the same bytes in both and on every run; WARP natively and as Firefox 160's fallback
     adapter, the same bytes. So the web's software golden is SwiftShader's, Windows' and Firefox's is WARP's, and
     Linux's was to be lavapipe's once measured, and is WARP's by FLIP (target-platforms.md § Decided, 2027-01-01). The
     browsers and drivers are pinned, so a bump that changes bytes shows as a golden update to review. `@kama/gpu` gains
     WebGPU's `forceFallbackAdapter` (its GPU-15), which natively finds WARP with every backend enabled (measured).
  4. **On the reference machines, FLIP against the leg's software golden, and goldens kept as PNGs in the library's
     repository** ("I will take your recommendations as well").
     - Measured: the GPU and WARP differ at 0.29% of pixels by 1 step of 255; the GPU and SwiftShader at 0.42%, up to 72
       steps, almost all on the silhouette, where the rasterizers cover an edge's MSAA samples differently.
     - The harness ports FLIP into kama from NVIDIA's BSD-licensed reference, keeping its notice, since kyoten's tools
       are kama and the web leg compares too. A frame passes on two numbers: the mean FLIP error, and the share of pixels
       above an error threshold, so one missing highlight is not averaged away. Both limits are set while GFX-1 is
       built, from the cube on the reference machines present, plus a margin, recorded with their numbers; raising
       one later takes a written reason, as every budget does.
     - Goldens live in the library's repository, `tests/goldens/<example>/<software GPU>.png`, left out of the published
       package. A pull request shows their image diff; the flat cube's is 2.3 KB. Git LFS is out, since `kama publish`
       refuses a file stored through a git filter; if goldens ever grow large, a repository of their own takes them.

- **2026-11-14, the owner: GFX-1's part 1, questions 1 to 3** (`@kama/graphics`' first part: the gate, the golden
  harness and a `Renderer` that clears and reads back with no window). Asked in full in the chat once `@kama/gpu`'s
  GPU-15 was built. The owner asked of question 3 what a golden is, and whether the answers are the production ones; it
  was asked again in plainer words (a saved picture of what an example should look like, compared on a software GPU
  because real GPUs cover an edge's samples a little differently), then answered.
  1. **A `Renderer` gets its GPU both ways** ("Yes both I take your recommendation"). `Renderer.make(window:, options:)`
     requests its own adapter and device, returns at once and draws nothing until the GPU has answered, so a first
     program is as short as three.js's. A second ctor, `withDevice(...)`, takes a device the program already has: an
     engine, an editor's several viewports, or a test on the fallback adapter. Read on 2026-11-14: three.js's
     `WebGPUBackend` takes `parameters.device` ("If there is an existing GPU device on app level, it can be passed to the
     renderer") or requests its own, and Bevy's `RenderCreation` is `Automatic` or `Manual`. The names follow area 2's
     rules: `make` takes what defines the object, and a second common way in is a named ctor.
  2. **Images are a package of their own, `@kama/image`** ("If it makes sense to have a separate image package I'm good
     with that. I can create the repo"), over a module of `@kama/graphics` or a request for kama's std. Image formats
     are general: a tool, a server and cosmic-forge, which reads PNG headers by hand, need them with no GPU. kama's std
     has deflate, zlib and crc32 and no image format, and kama's roadmap plans none. A decoder written in kama is
     memory-safe, which answers GFX-2's question of a native decoder for untrusted files. Seeded the same day in
     `../kama-image` (its `AGENTS.image.md` holds its short design pass), the owner adding its remote; whether it is
     first-party is kama's to rule, relayed by the owner. The goldens are its first use.
  3. **A golden is named by its leg and saved only on purpose** ("yes I take your recommendations").
     - **The leg names its software GPU** (`--golden warp` natively and in Firefox, `--golden swiftshader` in Chromium),
       as legs already name their differences (`--no-immediates`), since the adapter cannot say (measured 2026-11-14:
       natively WARP's vendor is the Windows build number, `10.0.26100.9818`, and Firefox's names nothing; only
       SwiftShader names itself). The harness holds what the adapter can say: its kind is CPU, and SwiftShader's name
       where it gives one.
     - **The tests never write a golden.** A frame that differs from its golden, or has none, is printed as one line,
       the PNG in base64, which `kama run` and the drivers carry from every leg (a 4 KB line arrived whole from Edge and
       Firefox, measured 2026-11-14). `tools/update-goldens.sh`, run on purpose, writes those PNGs into
       `tests/goldens/`, and the change is reviewed in the diff, as Playwright's `--update-snapshots` and Jest's `-u`
       update only when asked. Printing is there because a page cannot write a file; if `kama run` ever lets one, the
       script uses that, and nothing else changes. The tests read the goldens through `std::asset`, preloaded on the web.

- **2026-11-14, the owner: GFX-1's part 1, questions 4 to 6, the `Renderer`'s shape with no window** ("I will take your
  recommendation on all 3 yes"). Asked in full in the chat once the gate and the golden harness were built (kama-graphics
  `3ac9c79`), each with what a program writes, the problem and the production answer. The shapes were sketched to
  compile on 0.9.949 (`.scratch/gfx1-part1/sketch/`).
  4. **A camera names the target it draws into, and with none it draws into the renderer's window.**
     - This is Bevy's `Camera` target, Unity's `Camera.targetTexture`, Godot's viewports and Unreal's scene capture, and
       kyoten's `Camera` component already has its `target` (question 2's item 7).
     - `render(scene:, camera:)` keeps three.js's two arguments. A target is cleared and read on its own:
       `renderer.clear(target:)`, and `renderer.readRenderTargetPixels(target:)`.
     - **Considered and set aside:**
       - three.js's current render target on the renderer (`setRenderTarget`). It is state a program must remember to
         reset, every view of an editor sets it, and with no window, drawing before it is set fails only when it runs;
       - a target on every call. kama has neither default arguments nor overloads, so the window would need a second
         name.
     - Part 1 builds `clear(target:)` and the read; part 2 builds the camera's target.
  5. **A render target's format decides what it holds.**
     - **The default, 8-bit sRGB, holds what the window would show:** tone mapped and sRGB-encoded. Read back, it is a
       picture, which the cube's golden needs, and screenshots will.
     - **A 16-bit float target holds the linear HDR scene,** for a program that processes it further. This is Unreal's
       scene capture, final colour or scene colour, and Bevy, which tone maps a camera into the image it draws to.
     - three.js gives a target no tone mapping or sRGB encoding, only the canvas (its PR #28909). So a headless picture
       there is not what the window shows, and an 8-bit target stores linear colours, banding in the dark.
     - A clear colour is written in sRGB, as every colour is (area 2, item 4), and reads back as written: clearing the
       default target to `#336699` reads back `0x33 0x66 0x99`.
  6. **A read hands back an `@kama/image` `Image`,** carrying its size, pixel format, colour space and alpha, so a
     screenshot or a golden is one `encode` call.
     - kama has no promises, so a read is a request the program polls, as `@kama/gpu`'s are.
     - **Costs, accepted:**
       - `@kama/graphics` depends on `@kama/image`. A program links only what it uses, so the PNG codec comes in only
         for one that encodes;
       - it is published after `@kama/image`, as it already is after `@kama/gpu` and `@kama/window`.

       Whether `@kama/image` is first-party is still kama's to rule, relayed by the owner.
     - **Considered and set aside:** raw bytes with their size and format beside them, which say nothing of what they
       hold, so every program that saves one builds an image itself.

- **2026-11-14, the owner: the browser drivers retired, and Edge kept as players run it** ("A", as recommended, asked
  at the twenty-sixth session's start). kama 0.9.956 hands a browser the flags a run names (`--chromium-arg`, KY-57
  fixed), and the pinned Chrome for Testing, given `--enable-unsafe-webgpu`, `--enable-unsafe-swiftshader` and
  `--disable-features=NetworkServiceSandbox`, loaded `@kama/graphics`' tests under `kama run` and matched both
  SwiftShader goldens (measured the day before). What that opened was the owner's to choose:
  - **The pinned Chrome for Testing runs under `kama run`,** in `@kama/gpu` and `@kama/graphics`, with those three flags
    and `--scale 1.5` (as the driver ran it) on its own command line. It stays the web's SwiftShader leg: `@kama/gpu`'s
    fallback cases, and `@kama/graphics`' goldens. Each package's `tools/webtest.mjs`, the DevTools-protocol stopgap,
    is deleted. `@kama/window` keeps its own for trusted input (kama's KR-378, its WIN-24).
  - **Edge stays as players run it: no flags, its real GPU, no golden.**
    - It is the only Windows leg of `@kama/graphics` on a real GPU: natively and in Firefox the leg names WARP, and Chrome
      for Testing names SwiftShader. Until FLIP compares hardware frames (part 6), it is what runs the library on one.
    - `--enable-unsafe-webgpu` unlocks what Chromium holds back from pages (Dawn's unsafe APIs and its adapter
      blocklist), so `@kama/gpu`'s Edge leg would stop testing WebGPU as a player's browser gives it.
    - As a SwiftShader leg it would add nothing: Edge and Chrome for Testing drew the same SwiftShader bytes.
  - **The flags go on that browser's command line, never in the tests' `kama.json`,** whose `chromiumArgs` reach every
    Chromium browser, Edge included. Each package's `tools/browsers.mjs` says what each browser is and is started with.
  - **Considered and set aside:** Edge given the flags as well, so its legs compare SwiftShader goldens (above); and
    keeping the drivers, a stopgap whose replacement had arrived.

- **2026-11-15, the owner: GFX-1's part 2, questions 1 to 3** (the scene graph on the flat core and an unlit box). Asked
  in full in the chat once the shapes compiled and ran on kama 0.9.956 (`.scratch/gfx1-part2/sketch/`); "I take the
  recommendations", after two asked back (can Euler be made hard to get wrong; is `Shared<T>` a performance cost).
  1. **A node holds its rotation both ways, under three.js's names** ("this sounds like the production and common answer.
     Yes. We need to be able to use both quats and euler"): `rotation()`/`rotationMut()`, an `Euler` (the library's own
     type; std::math has none), and `quaternion()`/`quaternionMut()`, a std::math `Quat`. The last written wins, and the
     other is made from it when next read (measured: `rotation.y += 0.5` reads back as the quaternion (0, 0.2474, 0,
     0.9689), `rotateY(rad: 0.25)` as rotation y 0.75). three.js, Godot, Unity and Unreal all keep both.
     **Its five safeguards** (the owner: "Although euler does have limitations it is easier for people to use at times...
     it can be error prone so I'm curious if that can be mitigated"):
     1. **The order is part of what an Euler means:** `Euler.make(xRad:, yRad:, zRad:, order:)` takes it, so no Euler is
        built without it; `reordered(order:)` keeps the turn (three.js's `reorder`), and there is no `orderMut()`, which
        would reinterpret the numbers. A node's own starts at XYZ, three.js's default.
     2. **Turns go through the quaternion,** so no turn meets gimbal lock: `rotateX/Y/Z(rad:)` about the object's own
        axes, `rotateOnAxis`, `rotateOnWorldAxis` and `lookAt`. The Euler is for setting and reading absolute angles.
     3. **No Euler is blended:** the library interpolates quaternions only.
     4. **The Euler made from a quaternion is the one nearest the angles the node last held,** so a read after a
        quaternion write never jumps by 2π or to the other equivalent triple (Blender's `to_euler` takes such a
        compatible Euler for the same reason).
     5. **Degrees enter only through `Euler.fromDegrees(x:, y:, z:, order:)`,** and every labelled call says radians. A
        bare `rotationMut().y += 45.0` cannot be caught, since kama cannot tell a number's unit; an angle type for the
        fields was set aside, as it would refuse three.js's `rotation.y += 0.01` and no engine uses one.
  2. **`MeshBasicMaterial` arrives in part 2** ("This sounds good"), unlit, white by default, `color()`/`colorMut()`, with
     its WGSL written by hand as a stopgap inside the library. Part 3 rebuilds it from typed nodes behind the same API, and
     part 2's golden must still match byte for byte, so it holds part 3's compiler. Set aside: no material type until
     part 3, which would change the API between parts and redraw the goldens; and the typed nodes first, which reorders
     the decided parts.
  3. **Every object the library shares is a `Shared<T>` made with `new`:** nodes, geometries, materials, textures and
     render targets, `RenderTarget` included, which changes from part 1's handle type. Colours, vectors, `Euler` and
     options are plain values, and a `Renderer` is a resource the program owns. Measured first: kama refuses a contract
     stored in a field (*"a contract (`Geometry`) borrows its object, so it can't be stored in a field — it would
     dangle; own the object instead (e.g. `Shared<Geometry>`)"*), so a mesh holds `Shared<Geometry>` and
     `Shared<Material>` either way. **Not a performance cost** (the owner asked): a handle type holding one `Shared` is
     the same pointer, count and checks, and a `Shared`'s costs are a non-atomic count when handed on (at setup), kama's
     check on a write through it, and an indirect call per node in the walk. Measured on 0.9.956 natively at release,
     10,100 meshes in 100 groups (`.scratch/gfx1-part2/bench/`, three runs each): with change marks, nothing changed
     costs 0 µs a frame, one mesh moved about 2 µs, every mesh moved 39 ns a node (0.4 ms), against 3.7 ns a node
     (37 µs) for the same transforms in flat arrays; a walk without the marks costs 15 ns a node when nothing changed.
     The scene graph is the easy layer, and an engine drives the flat core.
  - **Settled under the decided rules, reported with the questions and not objected to:**
    - the node contract is `Object3D`, three.js's base class, since `Node<T>` is the shader nodes' contract;
    - positions and scales are std::math's `Vec3`, as kyoten's `Transform` holds them;
    - `scene.add(object: cube)` is a method: each node owns a small shared part with its children, and a child's parent
      link is a `Weak` to its parent's part, since nothing reaches the `Shared` holding `this` (KY-58, filed); `parent()`
      waits on KY-58;
    - **change marks:** a write marks the node and each ancestor up to the first already marked, and the render walk
      enters only a subtree that moved or holds a mark, so an unchanged scene costs nothing to walk; three.js remakes
      every node's world matrix every frame;
    - `PerspectiveCamera.make(fovRad:, aspect:, near:, far:)`, three.js's four with radians (part 6's step 1 takes `aspect`
      out, 2026-11-19: a camera follows what it draws into unless the program fixes its aspect, below); the renderer
      remakes the projection when the camera changed, so there is no `updateProjectionMatrix()`; reversed depth as r187's
      `makePerspective` (near to 1, far to 0), an infinite far as its limit;
    - `BoxGeometry` as three.js's: faces +X, −X, +Y, −Y, +Z, −Z, counter-clockwise, a UV and a group per face,
      `withSegments`;
    - the flat core is built under the graph and stays internal; its public surface for an engine is asked when
      kyoten's render module first drives it, at the join;
    - the box's golden is two boxes in two colours crossing in depth, so it holds reversed depth, not only a silhouette.
  - **Built the same day** (kama-graphics `bc845db`, its SPEC): the scene graph on the flat core, `Euler` with its
    safeguards, `BoxGeometry`, `MeshBasicMaterial`, reversed depth with an infinite far, `render(scene:, camera:)` and
    `info()`. Its golden is `boxes/warp.png` and `boxes/swiftshader.png`, 9 of 3,072 texels apart where the boxes' top
    faces cross. 82 cases on each golden leg, 77 in Edge on its GPU, where every texel reads back exactly a colour
    written and either draw order gives the same bytes. 49 of 51 mutations caught; the other two only make it slower.
  4. **A misuse the types cannot refuse is refused and reported, and never ends the program** ("I will take your
     recommendation A", 2026-11-15; asked while building part 2). The two so far:
     - **a camera naming no target, rendered by a renderer with no window:** `render` draws nothing and records the
       error on the renderer, read by `renderer.takeErrors()` and printed by default, as `@kama/gpu`'s device prints its
       own (its decision 3, item 2);
     - **a node added under itself or one of its children:** `add` refuses, changes nothing, prints the error and returns
       `false`, which a program may ignore.

     This is `@kama/gpu`'s decision 9 ("nothing a program passes ends it") for the library above it, and what three.js
     (a console error), Godot (`add_child` prints and refuses) and Unity (an error logged) do. Set aside: ending the
     program, as kama does for a bug, which kills a page or a shipped game over a mistake that could be reported. How a
     program turns the printing off is settled when it is built.
     - **Built at the twenty-seventh session's start** (kama-graphics `faafb92`, its SPEC § Misuse), with how the
       printing is turned off settled under the owner's word and reported for the owner to object to:
       - **the renderer's switch is a property pair,** `printErrors()`/`printErrorsMut()`, true by default, as
         `clearColor()` is: three.js keeps its `renderer.debug.checkShaderErrors` on the renderer, and a renderer's own
         misuses never arise while it is made, so it is no option at its making, where `@kama/gpu`'s `DeviceOptions`
         holds its device's switch because a device's errors start at creation;
       - **`add`'s refusal always prints,** as three.js's and Godot's do, and `isAncestorOf(object:)` (Godot's
         `is_ancestor_of`) lets a program that must not print, an editor refusing a drag, ask first. A switch for the
         whole library would be global mutable state.
     - **The record:** `renderer.takeErrors()` hands back a `RendererErrors`, shaped as `@kama/gpu`'s `DeviceErrors`: the
       oldest 64 kept and the rest counted in `dropped()`, each a `GraphicsErrorReport` of a `@nonExhaustive`
       `GraphicsErrorKind` (`NoTarget` so far). A printed line begins `@kama/graphics:`, and the gate counts each leg's,
       browsers included, from outside the program. 95 cases on each golden leg, 90 in Edge, the goldens unchanged.
       Red first against a stub, 5 of the first 11 new cases; planning the mutations added two more (`printErrors`
       read back, the count drained) and sharpened a third (a refused node with a parent of its own). 20 of 21 mutations caught (`.scratch/gfx1-q4/`), five by the gate's printed-line count alone and one, `add` refusing only a node under itself, as a hang, the loop's walk never ending; the 21st, `isEmpty` ignoring the count, is equivalent, since a count above 0 exists only with 64 reports kept and `takeErrors` drains both.

- **2026-11-15, the owner: GFX-1's part 3, its question: how the library's own shader functions reach a material
  compiled at run time** ("Yes I take your recommendation", asked in full in the chat after the probe). WGSL has no
  imports, so each material's shader carries its own copy of exactly the functions it reaches, once each, in an order
  WGSL takes, and a material is a typed node graph compiled at run time (a record, the kama builder, a hot reload), so
  that gathering happens at run time too. Measured first ([../research/graphics.md](../research/graphics.md) § 10,
  `.scratch/gfx1-part3/`): the same lit material, Lambert plus three.js's GGX, its five library functions held as (A)
  typed-node functions and as (B) WGSL text with includes, compiled with no message in Dawn and naga, the two giving the
  same values exactly; (A) adds 3,949 B of web code (brotli) and links in about 42 µs a material, (B) 1,962 B and about
  6.4 µs; (C), a WESL linker at run time as Bevy 0.20 runs one, is a WGSL parser and linker (wesl-js is 39 KB gzip).
  1. **The library's shader functions are typed-node functions in kama** (A), as three.js's TSL holds its BSDFs
     (`Fn(..., layout)`): a function is a value whose body is a node expression over its parameters, and the material
     compiler emits each function a material reaches once, its callees first, so a shader carries only what it uses. One
     source, checked by kama's compiler, so a wrong type in the lighting is a build error rather than a shader error on a
     player's machine, and the library's functions are held to the public node contract a program's nodes are (GFX-1's
     question 2). The compiler writes a `let` for a node used more than once, as TSL does, so the WGSL reads as written by
     hand.
  2. **A WGSL function as text is the escape** (B's form, TSL's `wgslFn(code, includes)`): code nodes say badly, a
     program's or the library's, its signature typed in kama and its includes naming the typed or WGSL functions it
     calls, each compiled on every leg by the library's tests. It is also how a program's own WGSL calls the library's
     functions.
  3. **No WESL linker at run time** (C set aside): ten times (A)'s code on the web for what the node compiler and the
     build-time tools already do. WESL stays a format a program's files are written in, linked at build by kyoten's
     tools, as decided on 2026-11-07, reaching a material through 2.
  - **This revises one line of 2026-11-07's item 1:** the library's shared shader functions are typed nodes, not WESL
    modules a game imports. Passes the library owns whole, such as tone mapping, may stay plain WGSL; the question was
    about functions a run-time material reaches.
  - **Found on the way: KY-59** ([../KAMA_GAPS.md](../KAMA_GAPS.md)): an overloaded operator releases a node passed to it
    by value twice, so typed nodes free what a function still holds. kama fixed it the same day (`f2c8b31b`, 0.9.960),
    and kyoten's pin moved to 0.9.960 at the owner's word, so part 3's operators take named nodes as they are.
  - **Its first part is built** (kama-graphics, the twenty-eighth session, 2026-11-15; its SPEC § Typed nodes and § The
    compiler):
    - typed nodes and typed functions, each parameter declared with the argument it takes;
    - the material compiler, each function written once with its callees first, a `let` for a node used twice;
    - the varyings, and its refusals: a refused material draws nothing and is reported once;
    - `MeshBasicMaterial` rebuilt on them, part 2's golden matched byte for byte on WARP and SwiftShader.

    Settled under the owner's word and reported:
    - a material's settings are declared apart from its nodes, so a setting changed each frame builds no node;
    - programs write nodes in safe kama;
    - a float literal is written so that a WGSL compiler reading it through a float64 gets it back. Over every float32,
      one positive value, `7.038531e-26`, needs its float64 digits for that, and its negative does too.

    142 cases on each golden leg, 137 in Edge; red first against a stubbed compiler; 65 of 65 mutations caught
    (`.scratch/gfx1-part3/tools/`).

    Found on the way:
    - KY-60 and KY-61 ([../KAMA_GAPS.md](../KAMA_GAPS.md)): a chained operator's left operand is never freed, and across
      packages an operator's result is untyped unless its type is imported;
    - a material's settings were visible to the fragment stage alone, fixed test-first in this part;
    - part 2's renderer drew a mirrored mesh inside out, where three.js r187 flips its winding (`WebGPUPipelineUtils.js`:
      `matrixWorld.determinantAffine() < 0`). Fixed test-first the same session, with a pipeline per material and
      winding; 3 of 3 mutations caught.

- **2026-11-15, the owner: GFX-1's part 3, its second part's question 1: how normals reach world space under a
  non-uniform scale** ("Sounds like A is the best solution", asked in full in the chat). Multiplying a normal by the
  world matrix tilts it wrong under a non-uniform scale; the inverse transpose of the world matrix's 3x3 is right under
  any scale, shear or mirror. **(A): each mesh's record carries its normal matrix**, the inverse transpose, computed on
  the CPU when its world matrix changes, so only what moved pays, and the vertex stage multiplies by it.
  - **Prior art, read in its source on 2026-11-15** (`.scratch/gfx1-part3/prior-art/`):
    - three.js r187's `modelNormalMatrix` is a per-object `Matrix3`, `getNormalMatrix(object.matrixWorld)`, which is
      `invert().transpose()` (`ModelNode.js`, `Matrix3.js`);
    - Bevy 0.16's mesh record carries `local_from_world_transpose_a` and `_b`, a 3x3 in 36 bytes (`mesh_types.wgsl`);
    - Godot 4.4 computes `transpose(inverse(mat3(model_matrix)))` per vertex when an instance's
      `INSTANCE_FLAGS_NON_UNIFORM_SCALE` is set (`scene_forward_clustered.glsl`).
  - **Its cost:** the record grows from 64 to 112 bytes, a `mat3x3f` in a storage buffer taking 48. Bevy's packing into 36
    saves nothing here, since the record's stride is a multiple of 16. So 10,000 meshes take 1.12 MB, not 0.64 MB, and a
    mesh that moved uploads 112 bytes.
  - **Set aside:**
    - (B), the inverse in the vertex stage on every vertex every frame (about 40 operations, WGSL having no `inverse`);
    - (C), Godot's flag with (B) behind it, a branch per vertex and a flag word in the record.
  - **Built the same session** (kama-graphics, step 1 of the second part):
    - the record carries the normal matrix;
    - the normals reach the vertex stage;
    - `normalWorld()` and `positionWorld()` exist.

    The test is a box under a shear and under a mirrored shear, every texel held to S⁻¹ R n worked in float64. It was red
    against the plain 3x3, with 279 texels wrong. 18 of 18 mutations caught. A test that turns the box alone would not
    tell the plain matrix from the inverse transpose: a box's normals lie along its own axes, so only a shear, a
    non-uniform scale above a turn, separates them.

- **2026-11-15, the owner: GFX-1's part 3, its second part's question 2: how a renderer learns that a material's node
  graph changed** ("A: graphVersion() (Recommended)", asked in full in the chat at the twenty-ninth session's start).
  - **Until now** a renderer compiles a material the first time it draws it, and never again. A setting's write moves
    the material's `version()`, and the renderer writes only its bytes again.
  - **The problem:** step 2 adds the first slot whose change needs a new shader, `MeshStandardMaterial`'s
    `emissiveNode`. A program's own `Material` may change its graph too, since the contract is public. With no signal,
    a mesh keeps its old shader and nothing says so. That is three.js's `needsUpdate` trap, which area 2's item 3 says a
    program never meets.
  - **(A): the `Material` contract gains `graphVersion()` beside `version()`.**
    - `version()` moves when a value changes, and the renderer writes the bytes again.
    - `graphVersion()` moves when a node changes, and the renderer compiles again. A slot's `Mut` moves it, as
      `colorMut()` moves `version()`.
    - The renderer keeps the number it compiled at. A material whose graph never changes answers 0.
  - **Why:** it is one rule, the one the settings already follow, and the renderer's cache stays the renderer's own.
    Its cost is one more method on every implementor.
  - **Set aside:** (B), `MaterialGpu.forget()` made public, so a material drops the renderer's compiled WGSL itself
    (the twenty-eighth session's sketch). It needs no contract change. But the renderer's cache would become API that
    every program touches, and nothing would remind a program's own material that it must call it.
  - **Settled with it, and reported, step 2's scope:** with no light, a standard material's colour, roughness and
    metalness change neither a pixel nor its WGSL. So step 2 builds:
    - the five values;
    - the first slot, `emissiveNode`.

    `colorNode`, `roughnessNode` and `metalnessNode` arrive with the lights that read them (part 3's third part), where
    a test can hold them.
  - **Built the same session** (kama-graphics, step 2 of the second part; its SPEC § Materials):
    - `MeshStandardMaterial` with three.js r187's five defaults, each value a property pair, its settings 48 bytes;
    - with no light it draws its emissive alone, as three.js r187's `NodeMaterial.setupLighting` does;
    - `emissiveNode`, a program's own node in place of emissive × emissiveIntensity;
    - `graphVersion()` on the contract, so a renderer compiles a material once for each graph.

    Red first against a stub, 12 of the 15 new cases failing; the other three held what was already so. A program's own
    material that counts its compiles holds the renderer to one compile a graph and none for a setting. 166 cases on each
    golden leg, 161 in Edge. 26 of 26 mutations caught (`.scratch/gfx1-part3/step2/`), after the drawn cases were
    sharpened to hold the texel's alpha.
  - **Found for part 4:** three.js r187's `NodeMaterial.setup` clamps every material's output with `max(0)` ("force
    unsigned floats"). An 8-bit target clamps anyway, so it is built, and held, with the 16-bit float target.

- **2026-11-16, the owner: GFX-1's part 3, its third part's three questions, the lights** ("I assume your
  recommendations are the best production answer for kyoten and I will take them", asked in full in the chat at the
  twenty-ninth session's end). The prior art was read in its source (`.scratch/gfx1-part3/prior-art/` and
  `three-r187/`).
  1. **The scene's lights reach a material's shader as data, never as code (A).**
     - **The problem:** three.js r187 builds each light into every lit material's shader. `LightsNode.customCacheKey()`
       puts each light's id in the material's cache key, so adding or removing a light compiles every lit material
       again, about 24 ms a lit pipeline (measured 2026-11-11). That is a hitch, or, once part 5 compiles off the frame,
       frames drawn with the old lights.
     - **(A):** each frame the renderer writes the scene's lights into the frame's group:
       - the directional lights as a storage buffer of any length, each its direction and its colour × intensity, which
         a lit shader loops over;
       - the ambient lights summed into one colour.

       Adding, removing, moving or dimming a light compiles nothing, and there is no cap. Point and spot lights will
       reach the clusters' storage buffers the same way (area 3, item 1).
     - **Its cost:** a loop whose length is known only at run time, and one storage read a light a fragment. The
       objects' records are a storage buffer already.
     - **Set aside:**
       - (B), three.js's: a compile for each change of the light set;
       - (C), Bevy 0.16's and Godot 4.4's: a fixed number in one uniform with a count (10 and 8, Bevy's 1 on WebGL2).
         It compiles nothing, but it is a cap, which the bar refuses.
  2. **The direct light reads three.js r187's DFG table (A).**
     - **The problem:** r187's direct light compensates for multiple scattering with `1 + F0 (1/Ess - 1)`, reading Ess
       from a 16 × 16 RG16F table sampled at (roughness, dotNV) (`DFGLUT.js`, 4,096 samples a texel). r170's analytic
       fit misses the table by up to 0.41 in its scale term and by up to 4.4% in the dielectric's compensation
       (`.scratch/gfx1-part3/lights/dfg_compare.py`, in float64).
     - **(A):** the renderer makes the table once a device and binds it in the frame's group with a linear, clamped
       sampler, and a texture-sample node reads it. It is the first texture the compiler reads, and material maps need
       that node next. The tests' wants stay three.js's own numbers.
     - **Its cost:** 1 KB, one sample a fragment, and the texture node built now.
     - **Set aside:** (B), r170's fit: no texture, but not three.js's numbers.
     - **Settled with it, by the library's rule** (kama-graphics' AGENTS.graphics.md § Rules: code adapted from an MIT
       or Apache project keeps its notice): the table is three.js's data, its 512 half floats copied as they are, so
       kama-graphics carries three.js's MIT notice ("Copyright © 2010-2026 three.js authors") in a notices file, as
       kyoten's `engine/THIRD-PARTY-NOTICES.md` carries musl's.
  3. **A directional light points from its world position to `target()`, a point in world space (A).**
     - **The problem:** in three.js, `sun.target.position.set(3, 0, 0)` does nothing unless the program also calls
       `scene.add(sun.target)`. r187's own docs say so: "For the target's position to be changed to anything other than
       the default, it must be added to the scene."
     - **(A):** three.js's idea with the trap gone. `target()` and `targetMut()` are a `Vec3` in world space, the origin
       by default, a property pair whose write marks the light changed, and there is no object to add. Its default
       position is (0, 1, 0), so it shines straight down, as three.js's does (`Object3D.DEFAULT_UP`). Its colour is
       white and its intensity 1, as three.js's, and so are an `AmbientLight`'s.
     - **Given up with it:** in three.js the target may be another object in the scene, which the light then tracks.
       Under (A) a program that tracks one writes that object's world position to `targetMut()` each frame. kyoten's
       render module, whose `Light` component is aimed by its entity's rotation, writes position + forward the same way.
     - **Set aside:**
       - (B), three.js's exactly: a target object that must be in the scene before moving it does anything;
       - (C), Unity's, Godot's, Bevy's and kyoten's `Light` component's: the light's own rotation, shining along -Z and
         aimed with `lookAt`. It departs from three.js's default, which shines down, and from its examples.

- **2026-11-16, the owner: `@kama/gpu`'s `writeTexture` comes forward from GPU-8, for the DFG table (A)** ("A:
  writeTexture now", at the thirtieth session's start, after asking whether it was a stopgap).
  - **The problem:** question 2's table must reach a texture, and `@kama/gpu` could not fill one from the CPU. Its item 12,
    decision 4, had left `writeTexture` in GPU-8, after compute, queries and indirect draws.
  - **(A):** `queue.writeTexture(destination:, data:, layout:, size:)` by WebGPU's full description, probed on both legs
    first and test-first on every leg (kama-gpu's AGENTS.gpu.md item 14). It is not a stopgap: kama lacked nothing, the
    package had not wrapped WebGPU's call, and it is how three.js's WebGPU backend fills a `DataTexture`. Every texture
    `@kama/graphics` fills from the CPU later, a material's maps among them, takes it. The copies, `mappedAtCreation`
    and staging buffers stay in GPU-8.
  - **Set aside:** (B), all of GPU-8's uploads and copies now, more than this part needs; a narrow call with no origin, mip
    level or layout, which decision 5 of item 12 had replaced elsewhere; and (C), the table in a storage buffer filtered
    by hand, which would set aside question 2's texture-sample node.

- **2026-11-16, the owner: how a material's shader reads the scene's lights (A), a `LightingModel` contract** ("(A)
  LightingModel (Recommended)", asked in full in the chat at the thirty-first session's start). The prior art was read
  in its source: three.js r187's `LightsNode` and `PhysicalLightingModel`, Godot 4.4's `light()`, Bevy 0.16's PBR loop.
  - **The problem:** the lights' question 1 put them in a storage buffer whose length the shader learns only at run
    time, so a lit shader must loop over them. The compiler wrote only expressions and lets, so nothing could read the
    lights: neither `MeshStandardMaterial` nor a program's own material, nor a test holding the buffer's bytes.
  - **(A):** a public `LightingModel` contract, as three.js's `LightingModel` and Godot's `light()`.
    - A model says how ONE light lights the surface: `direct`, given that light's direction and colour as nodes, and
      `indirect`, given the ambient light's sum. Each gives a diffuse and a specular part.
    - The compiler writes `direct` once, inside a loop over the scene's directional lights. What depends on no light,
      such as the surface's normal, is computed once, before the loop.
    - A model cannot get the count, the buffer or its bounds wrong, and a program's own model, a toon look for example,
      is checked exactly as the library's, under GFX-1's question 2 (a public node contract).
    - The physical model of `MeshStandardMaterial` is the first built on it, and point and spot lights later reach the
      same `direct` from the clusters' lists.
    - It is not a stopgap: it is the shape three.js and Godot ship. Its cost is the compiler's loop and the pass that
      moves what depends on no light out of it, which step 2 builds, and step 3 builds the physical model on it.
  - **Set aside:**
    - (B), a general `Loop` node with mutable variables, as TSL's `Loop`. It is the most general, but it brings
      statements, mutable variables and their order into a compiler of pure expressions. Every model would also write
      the loop over the lights itself, which is easy to get wrong.
    - (C), nodes that read the raw data (the count, a light by index), with the loop written as WGSL text through the
      escape. Nothing inside the loop would be type-checked.
    - Lights read by `MeshStandardMaterial` alone, so a program's own material could never be lit: a stopgap, since
      three.js, Godot and Unity all let a program write its own lighting.
  - **Built the same session** (kama-graphics `dfcdc71`, the third part's step 2, its SPEC § The scene graph, § Typed
    nodes and § The compiler), with the lights as scene nodes and their buffer. A program's own toon model, a
    vertex-lit one, and models showing each light's colour and direction were held to their WGSL and their pixels across
    eight frames of lights changing. 240 cases on each golden leg, 235 in Edge; 67 of 67 mutations caught.
  - **Step 3 built the physical model on it** (2026-11-17, the thirty-second session, kama-graphics `c3ff5ed`; its SPEC §
    The renderer, § Materials, § Typed nodes and § The compiler):
    - the frame block carries the camera's position in world space (`cameraPosition()`), 96 bytes;
    - r187's BSDFs and `getRoughness` as typed functions under r187's names;
    - `PhysicalLightingModel`, r187's direct light and ambient indirect diffuse, with the DFG compensation;
    - `MeshStandardMaterial` lit by it, with `colorNode`, `roughnessNode` and `metalnessNode`.

    A lit box's centre texel is held within a step to r187's formulas worked in float64 from the exact ray through it,
    in five lightings, on WARP, SwiftShader and Edge's GPU alike. Its ambient term, amplified 128 times against the
    float64 value, matches it too. 259 cases natively and on each golden leg, 254 in Edge, each debug and release.
    35 of 35 mutations caught; five were caught only after the tests were sharpened, as kama-graphics' ROADMAP_DETAIL
    records.

    **Settled under the decisions above, and reported for the owner to object to:**
    - the node is TSL's `cameraPosition`, and the model lights in world space, where the lights' buffer is; r187 lights
      in view space, and the two agree but for rounding;
    - `PhysicalLightingModel` is public, made from nodes, so a program's own material lights physically;
    - the BSDFs are public under kama's names for r187's (`brdfGgx` for `BRDF_GGX`), each written into WGSL under
      r187's;
    - r187's geometry roughness, the change of the normal in view space across a pixel, waits for the first geometry
      whose normals vary (kama-graphics' GFX-2). It is 0 on a flat face, and every geometry the library has is
      flat-faced, so no test could hold it now. With it comes the view matrix in the frame block, which it reads.
  - **Step 4 built the lit goldens, and so part 3** (2026-11-17, the thirty-third session, kama-graphics `126ac07`; its
    SPEC § Tests): `light-directional`, two coloured suns on the default box, one aimed off the origin; `light-ambient`,
    two ambient lights; `material-standard`, a rough dielectric with an emissive, a smooth dielectric and a metal, under a
    sun and an ambient light. Each is held byte for byte on WARP and SwiftShader. On every leg, hardware included, each
    face the camera sees well is held within a step of r187's formulas in float64. WARP draws the same lit bytes
    natively and in Firefox, so no golden is kept per leg. 266 cases on each golden leg, 258 in Edge, each debug and
    release; 7 of 7 mutations caught, each by the golden of the feature it breaks alone.

    **Settled under GFX-1's decisions, and reported for the owner to object to:** "the lit box's golden" became one
    golden for each feature the part built, named as kama-graphics' FEATURES.md names each feature's test, since that map
    has a golden test per feature. Their rows hold tests that exist once a measured budget makes them `built` (part 6).

    **Found on the way and fixed first** (kama-graphics `ef418f2`): step 3 left the tests' no-device path pointing at
    its new stage, so a leg whose device never opened panicked rather than failing with its reasons. The gate now holds
    that path, asking Edge, which offers no fallback adapter, for WARP.

- **2026-11-17, the owner: every wasm leg runs debug and release, as every native leg does (A)** ("(A) Debug + release
  (Recommended)", asked in full in the chat at the thirty-second session's start, before the pin's bump to kama 0.9.966).
  - **The problem:**
    - kama 0.9.966 (KR-289, kyoten's KY-6) runs Closure over every wasm `--release` build. Closure renames each
      property name it cannot prove belongs to something outside the program.
    - No gate built a wasm release: every native leg ran debug and release, and every web and node leg debug only. So the
      bump would have passed every suite without Closure ever reading the packages' JS glue. The first place it would run
      is a game's shipped web build.
  - **The probe found two breakages before the bump,** each absent on 0.9.965 at release (`.scratch/s32/closure/`):
    - **`@kama/gpu`'s `js/gpuseam.js` does not build under Closure.** `GPUTextureUsage` is undeclared to it, because
      emscripten hands Closure no WebGPU declarations; emdawnwebgpu's own glue quotes every WebGPU name instead. So every
      release web build of a program using `@kama/gpu` failed to link.
    - **`@kama/window`'s `js/winseam.js` lost 119 of its DOM-code-to-HID table's keys** (`KeyA: 4` and the rest). The
      table is read by the browser's `e.code` string, and Closure renamed the keys it did not know. So on a release web
      build 119 keys never reached a game. Its node leg at release failed 119 cases on 0.9.966 and none on 0.9.965.

    The browser's own option keys the glue hands over kept their names under Closure, since its browser declarations
    cover them: pointer lock's `unadjustedMovement`, the rumble's magnitudes, `preventScroll`, `passive`, `box`.
  - **(A):**
    - Every wasm leg also runs a release build: each browser leg under `kama run`, `@kama/window`'s driver leg, and each
      node leg (kyoten's engine tests and fps, `@kama/window`'s, `@kama/image`'s).
    - The gate tests what ships, and keeps debug's checks on the web: kama's overflow and bounds traps in the web seam's
      code, and emdawnwebgpu's assertions.
    - `@kama/window`'s and `@kama/gpu`'s gates also check that the release JS still holds every key the glue hands the
      browser. This holds the keys that no headless case can observe, such as the rumble and pointer lock.
    - Glue that Closure breaks is fixed as kama's `docs/targets.md` § jsLibraries says: a name the browser or the page
      reads is quoted on both sides.
    - The cost is the browser time, about doubled. It is measured as each gate gains its legs, and recorded as a
      measurement, never a cap.
  - **Set aside:**
    - (B), the web legs switched to release only, as kama's own browser fixtures were. It adds no time, but debug's
      traps and emdawnwebgpu's assertions would never run in a browser again.
    - (C), one release run per package in one browser. A path only another browser takes, such as Firefox's error
      reports, would go unchecked under Closure.
    - A root manifest's `"release": { "closure": false }`, which leaves every game's download larger: on kama's
      `examples/webgpu` the JS is 15,440 bytes of brotli without Closure and 8,677 with it.
  - **Built the same session, on kama 0.9.966** (kyoten `38ac701`'s pin), each package's legs red first where Closure
    broke something:
    - **How a leg proves its build:** each tests program, and `@kama/gpu`'s two examples, print `build: debug` or
      `build: release` first, from a `@compileFor` pair, and the gate fails a run whose program says another. A release
      build's JS that still names emscripten's `UTF8ToString` was not run through Closure, and fails.
    - **`tools/closure-names.mjs`** in `@kama/window` and `@kama/gpu` reads each JS file against the release build.
      Every name the file writes or reads must be in the build, and so must every name it quotes, except the file's own
      names, listed on its `// closure-own:` lines. So a name a later change adds is held by default. It reads names as
      words, so it is the second check: the release legs' cases are the first.
    - **`@kama/window`** (kama-window `b719ab2`, its AGENTS.window.md item 11):
      - the DOM-code table is made by a function with its keys quoted. Quoting alone was not enough: emscripten writes a
        library object's own literal back with its keys unquoted, and keeps only a function's body as written;
      - a pad's `effects` is read quoted;
      - in the tests' JS, the driver's acknowledgement is read quoted, and the fake pads' keys are quoted;
      - 249 natively, 163 under node, 253 in Edge and Firefox, 264 through the driver, each debug and release; 11 of 11
        mutations caught. One, `effects` unquoted in both the package and the fake, is caught by the names check
        alone: every case in every leg passed.
    - **`@kama/gpu`** (kama-gpu `5f400be`, its AGENTS.gpu.md item 15):
      - the usage is passed as its value, and the configuration's keys are quoted;
      - its gate now makes `tests/out/` and installs the root's and the examples' dependencies, which a fresh clone lacks;
      - 339 natively, 313 in Edge, 316 in Firefox and Chrome for Testing, both examples on every leg, each debug and
        release;
      - 9 of 10 mutations caught. The tenth, the keys unquoted, is equivalent: Closure's WebGPU declarations keep a
        dictionary's keys.
    - **`@kama/image`** (kama-image `a860c6b`): 1,401 on wasm in both builds, its encoded bytes agreeing on 4 legs; 2 of 2
      mutations caught.
    - **`@kama/graphics`** (kama-graphics `9bc2e64`, its AGENTS.graphics.md): 240 natively, in Firefox and in Chrome
      for Testing, 235 in Edge, each debug and release, every golden matched in both; 4 of 4 mutations caught.
    - **kyoten** (`2fdd8ff`):
      - the engine's tests and fps on wasm in both builds;
      - the tool's `spin` and `schedule` fixtures built for the web at release (211 cases, 192 before);
      - the frame guard at release, on a fixture whose 40 KB frame is in its release build alone. Its debug build must
        build, so the leg can tell its build: without that fixture, the guard's release leg built in debug went uncaught;
      - 5 of 5 mutations caught.
  - **Measured** (2026-11-17, the thirty-third session, kama 0.9.966, kama quiet and nothing else building). Each gate
    was run back to back, once on the commit before its release legs and once on the commit that added them, on the
    same pinned compiler:

    | Gate | before (commit) | with the release legs (commit) | change |
    |---|---|---|---|
    | kyoten `tools/test.sh` | 261 s (`38ac701`) | 295 s (`2fdd8ff`) | +13 % |
    | `@kama/window` | 64 s (`dfe07c4`) | 104 s (`b719ab2`) | +63 % |
    | `@kama/gpu` | 344 s (`27760aa`) | 533 s (`5f400be`) | +55 % |
    | `@kama/image` | 66 s (`2839f81`) | 81 s (`a860c6b`) | +23 % |
    | `@kama/graphics` | 295 s (`dfcdc71`) | 416 s (`9bc2e64`) | +41 % |
    | all five | 17.2 min | 23.8 min | +39 % |

    The cost is less than the doubling expected: a gate's building and its native legs are a large part of it, and
    they were already debug and release. One run each, so the noise is not measured: `@kama/graphics`' later HEAD
    (`c3ff5ed`, 19 more cases) took 392 s, 24 s less than `9bc2e64`. `.scratch/s33/measure.sh` reruns it.

- **2026-11-17, the owner: GFX-1's part 4, the frame, its three questions, each (A) as recommended** ("Your
  recommendations sounds good to me... I assume those are the production kyoten answers?", asked in full in the chat at
  the thirty-third session's end, and confirmed as production answers, none a stopgap). The frame was decided in the
  design pass's area 3: a depth prepass, 4x MSAA, linear HDR in a 16-bit float target, and AgX at output. Part 1 decided
  what a target holds: an 8-bit sRGB target what the window would show, a 16-bit float target the linear scene. The
  survey behind these is in `.scratch/s33/part4-sources/`, pinned and checked against the sources: three.js r187,
  Bevy 0.20.1, Godot 4.7.2, Filament 1.81.0, Unity's Graphics and the WebGPU spec. Its measurements are in
  `.scratch/s33/part4/`.
  1. **How 4x MSAA resolves against the HDR scene: a ladder** of a tone-mapped resolve, best, and the GPU's own resolve,
     next, each with its golden. The presets choose: desktop and the web take the tone-mapped resolve, and a tiled GPU's
     preset (Quest's) is set by measurement at GFX-5.
     - **The problem:** the GPU's resolve averages linear values. At an edge texel where 2 of 4 samples cover a
       highlight of 20 over a surface of 0.05, the average is 10, which r187's AgX shows at 250 of 255. With 1 or 3
       samples covered it shows 242 and 254, so the edge is a hard staircase where its contrast is highest.
       - The tone-mapped resolve weights each sample by 1/(1 + its brightness), averages, and undoes the weight, so the
         result stays linear for later effects. It shows 162, 202 and 231. The coverage itself is 116, 162 and 209
         (`resolve_edge.py`).
     - **Prior art:**
       - three.js r187, Bevy, Godot and Unity URP use the GPU's resolve. Unity HDRP ships a tone-mapped resolve
         (`ColorResolve.shader`, a luma weight). Filament offers one (`customResolve`, Lottes' max3 weight), but not on
         WebGPU or Vulkan.
       - Core WebGPU lets a shader read a 4x rgba16float texture (`unfilterable-float`), so it runs on both legs.
       - Its cost is a full-screen pass, and the 4x target stored rather than resolved on chip, which a tiled GPU pays
         most for.
     - **Set aside:** (B) the GPU's resolve alone, which leaves the edge; (C) the tone-mapped resolve alone, which takes
       away the cheap method a tiled GPU's preset may need.
  2. **Which AgX: both, each under its own name, the default Blender's.**
     - `AgX` is three.js r187's (from Filament), held to its formulas in float64.
     - Blender's AgX, its default view since Blender 4.0 (EaryChow's, which Godot 4.6 moved to), goes under its own
       name. It is held to the lookup table Blender ships, its formulas ported from the generator that table is made
       from, so the web downloads no table.
     - It is the default because glTF art comes from Blender, and what an artist sees there is what the program shows.
       **Amended by the owner at the thirty-fourth session's end:** Blender's AgX stays the default, but Blender is not
       the source of truth: "We have no idea what tools artists will use... and if we use ai tools it can be just
       about anything". It is the default as a good, widely used curve (Blender's and Godot's), not to match one tool.
     - **The problem:** the two differ by up to 45 steps on saturated colours and 10 at mid-grey. A linear (1, 0, 0) is
       (221, 92, 73) under r187's and (222, 64, 28) under Blender's (`agx_compare.py`, measured against Godot 4.7's
       approximation of Blender's, not Blender's table).
     - **To verify while building:** whether the ported formulas match Blender's table within a step. If they cannot,
       the table itself as a 3D texture is the fallback, and its bytes are measured and brought to the owner, not
       settled silently.
     - **Set aside:** (B) r187's alone, Blender's when a program asks; (C) Blender's alone under the name `AgX`, which
       would make the name mean something other than it does in three.js.
  3. **Exposure: on each camera, in EV100,** as Filament, Bevy, Unreal and Unity HDRP set it (exposure = 2^−EV100 /
     1.2).
     - The default is three.js's exposure of 1 (EV100 ≈ −0.26), which matches the lights' default intensity of 1, so a
       ported three.js scene looks the same.
     - There are named values: sunlight 15, overcast 12, indoor 7, and Blender 9.7, Bevy's calibration to Blender's
       implicit exposure.
     - Automatic exposure later drives the same property (FEATURES' exposure row, GFX-4).
     - **The problem:** the lights are in lux and candela, as glTF's are, and sunlight is about 100,000 lux, so a scene in
       real units needs bringing into the display's range. Where that sits decides whether two views of a scene can
       expose differently.
     - **Set aside:** (B) three.js's renderer-wide `toneMappingExposure`; (C) Blender's 9.7 as the default, which renders
       a default light of intensity 1 nearly black.

  **Settled under area 3's prepass, and reported:**
  - After the prepass, the main pass tests depth Equal with writes off, and the position is `@invariant` in both passes,
    so each texel is shaded once (Godot's Forward+; Bevy keeps GreaterEqual with writes on).
  - **To verify first:** whether naga and Tint each honour `@invariant`. A leg that does not is reported before the pass
    is built on it.

- **2026-11-17, the owner: where a program chooses its tone mapping, (A) on each camera** ("A: on each camera
  (Recommended)", asked in full in the chat at the thirty-fourth session's start, before part 4 was built). Reading the
  code for part 4 found that its decisions place the exposure but not the curve.
  - **The problem:** three.js keeps the curve on the renderer (`renderer.toneMapping`, r187's `Renderer.js`), so a
    program that draws two views differently sets it before each render and must set it back. A game's main view under
    AgX and its minimap with none, or an editor's game view beside a material preview, each need it. Part 1 set the
    render target's equivalent aside (`setRenderTarget`) for that reason.
  - **(A):** the curve is a property pair on each camera, `toneMapping()` and `toneMappingMut()`, beside its exposure in
    EV100, Blender's AgX by default. A camera drawing into a 16-bit float target ignores it, since that target holds the
    linear scene. Bevy's `Tonemapping` is a component on a camera (`bevy_render/src/view/mod.rs`, 0.20.1); Filament's
    renderer reads its colour grading from the view (`view.getColorGrading()`, 1.81.0's `Renderer.cpp`); Godot sets its
    tone map on an environment, which a camera can carry (`environment_set_tonemap`, `camera_set_environment`, 4.7.2).
    Unity HDRP and Unreal set theirs in post-process settings a camera reads, from their documentation, not checked
    against their sources.
  - **Its cost:** a ported three.js program moves one line from its renderer to its camera.
  - **Set aside:** (B) the renderer's, as three.js's.
  - **Settled beside it, and reported:** the anti-aliasing method stays on the renderer. A technique is a machine's
    quality, which a preset sets for the machine (area 4, question 1), where tone mapping and exposure are each view's
    look.

- **2026-11-17, the owner: part 4's two checks, and Blender's AgX as a table the renderer makes (A), its source credited
  and a licence asked for (A)** (asked in full in the chat at the thirty-fourth session, after the checks ran: "I find
  it hard to believe we must rely on an unlicenced repo to make this work? I am fine with your recommendations though if
  that is the best action"). The checks' evidence is in `.scratch/s34/` (machine-local): `FINDINGS.md`, the probe in
  `invariant/`, the port and its comparison in `agx/tools/`.
  - **Check 1, `@invariant`, passes on every Windows leg.** 400 overlapping triangles drawn by a depth prepass and an
    Equal main pass shade exactly the texels one pass does, at 1x and 4x: natively on D3D12, WARP and Vulkan, in Edge,
    in Firefox on its GPU and on WARP, and in Chrome for Testing on SwiftShader. A control prepass computing the position
    in another order loses 7,000 to 18,000 texels on each, so the probe sees a mismatch. Each compiler writes the marker:
    naga's `precise` (wgpu-native's log) and SPIR-V `Invariant` (its source), Tint's `precise`, which DXC keeps in DXIL
    as `!dx.precise`, and Tint's SPIR-V `Invariant` (Dawn's `dump_shaders`). Every leg also matched without the
    attribute, since both passes run the same vertex code, so `@invariant` is the guarantee and the tests hold it in the
    emitted WGSL. The Mac's Metal legs are the Mac's to run.
  - **Check 2, Blender's AgX against its table, fails as worded.**
    - Blender 5.3.0 shows AgX on an sRGB display through a 57³ table (`AgX_Base_sRGB.cube`, last changed 2023-10-06),
      interpolated tetrahedrally by OpenColorIO. EaryChow's generator (AgX_LUT_Gen) as it stood then (`ab7415e`,
      2023-09-07) was ported to float64 with the colour-science 0.4.3 functions it calls. It reproduces all 185,193
      entries to the table's own rounding (5e-8).
    - **Blender's display is the table interpolated, not the formulas.** Over every colour on a log2 grid from −12 to
      +16 stops by 0.5, 79 % land on the same byte, 17 % one step apart and 4.6 % further, up to 22 steps; on hue rings,
      up to 18. The worst are saturated colours with a channel near zero: linear (0.00025, 0.18, 0.51) shows red 8 in
      Blender and 30 by the formulas. One cell of the table spans a sharp change there.
  - **Question 1, how Blender's AgX is computed: (A) a table the renderer makes.** When a renderer starts it makes the
    57³ table from the ported formulas and samples it as OpenColorIO samples Blender's, tetrahedrally. So it shows what
    an artist sees in Blender, the reason Blender's AgX is the default, and nothing is downloaded.
    - **Costs:** 1.48 MB of GPU memory at 16-bit float, made once, and four texel reads a pixel.
    - **Held by:** the tests hold the made table to the formulas in float64 at every grid point.
    - **Set aside:** (B) the formulas per pixel, smoother on those colours than Blender but not what it shows, and a
      heavier shader; (C) Blender's own file downloaded. Blender is GPL-3.0-or-later and the table has no licence of its
      own, so the file cannot ship in an MIT or Apache library.
  - **Question 2, the generator's licence: (A) credited now, and a licence asked for.**
    - **The problem:** EaryChow/AgX_LUT_Gen, EaryChow/AgX, sobotka/AgX and sobotka/SB2383-Configuration-Generation
      declare no licence. What kama-graphics takes from them is the method: standard colour operations (matrices, a log2
      encoding, a sigmoid, HSV) and their numbers. The code is its own, written from that method. The repository is the
      only place the method is written down whole.
    - **(A):** kama-graphics credits the generator in THIRD-PARTY-NOTICES, as Godot 4.6 (MIT) credits the same script
      for its approximation. EaryChow explained the method's design for Godot (godot-proposals#12317, 2025-04-28). The
      owner posts a request, which kyoten drafts, that EaryChow put a permissive licence on the generator, and
      kama-graphics' first publish waits on the answer. It already waits on kama's floor.
    - **Set aside:** (B) credited without asking; (C) r187's AgX alone, the default until a licence is in hand. r187's
      AgX (three.js, MIT, from Filament, Apache-2.0) is fully licensed, but it is not what Blender shows.
    - Not legal advice.
    - **The owner asked again at the session's end** ("Did you end up not finding another solution beyond EaryChow's
      unlicenced repo? ... if Godot uses it I'm doubting there is an issue there? ... can we not build our own?"). The
      answer: nothing from the repository ships or runs; it is where the method is written down, about a dozen steps and
      their numbers, and `src/agx.kama` is the library's own code written from them, checked against Blender's table.
      The alternatives each lose something: Blender's table file is GPL with Blender; Godot's AgX (MIT) approximates the
      same script, credited to it, so its provenance is the same and its image is not Blender's; r187's AgX is licensed
      but up to 45 steps from Blender on saturated colours; Troy Sobotka's original AgX states no licence either; a
      curve of the library's own design would not look like Blender, which is why Blender's is the default. Godot's
      precedent, and the author's help in its proposal, make an issue unlikely; the request only removes doubt, and the
      owner may publish on the credit alone (option B) whenever they choose.
    - **The owner's concern is legal ambiguity** ("The main thing I was trying to avoid was legal ambiguity"). Every
      AgX shares it: Filament's (Apache-2.0) says its "matrices [are] taken from Blender's implementation of AgX",
      citing `EaryChow/AgX_LUT_Gen/AgXBaseRec2020.py`, and three.js's (MIT) is Filament's, so switching to r187's AgX
      would move the ambiguity, not remove it. The generator in turn builds on Troy Sobotka's sigmoid and SB2383
      settings, whose repositories state no licence either. So two requests are drafted for the owner to post, to
      EaryChow and to Troy Sobotka (`.scratch/s34/agx/licence-request.md`, `licence-request-sobotka.md`); the curves with
      no AgX lineage are Khronos's PBR Neutral, ACES and Reinhard. If no answer has come by the first publish, the
      owner decides then: publish on the precedent, or a clean curve as the default with AgX out of the package.
  - **Step 1 built the depth prepass** (2026-11-17, the thirty-fourth session, kama-graphics `43bd19a`; its SPEC § The
    renderer and § The compiler): each material's pipeline has a depth-only twin, its own vertex stage with no fragment
    stage, culling the same faces; `render` draws every mesh into depth, then shades it where its depth is the prepass's,
    the depth tested Equal and read only; the clip position is `@invariant`. Every golden is the same bytes. 267 cases
    natively, in Firefox and in Chrome for Testing, 259 in Edge, each debug and release; 12 of 13 mutations caught, a
    camera inside a room seeing a box outside it, new, alone catching a prepass that culls nothing; the 13th, GreaterEqual
    for Equal, is equivalent after a full prepass, and is Bevy's choice.
    - **Settled, and reported:** the prepass reuses each material's own vertex stage; `info()`'s `calls` and `triangles`
      count both passes' draws, as three.js counts a shadow pass's.
  - **Step 2 built the HDR frame** (kama-graphics `81c3127`; its SPEC § The renderer, § Render targets, § The camera,
    § Reading a target back and § The compiler): the scene is drawn in linear HDR into a 16-bit float texture, an 8-bit
    target's own or a 16-bit float target itself, and an output pass writes an 8-bit target from it through the camera's
    tone mapping; exposure on each camera in EV100, its default three.js's exposure of 1, Bevy's named values;
    `max(0)` on every material's output, as three.js r187's; `RenderTarget.withFormat` and `TargetFormat`, a float
    target read back as an `Rgba16Float` image. 279 cases natively, in Firefox and in Chrome for Testing, 271 in Edge,
    each debug and release; 13 of 13 mutations caught. The three lit goldens were written again: storing the scene as
    half floats moves 2 to 44 texels of each by one step, never more.
    - **Settled, and reported:**
      - the scene is pre-exposed, as Filament, Bevy and Unreal: every material's output and the clear colour are scaled
        by the exposure before they are stored, so sunlight's 100,000 lux stays within a half float. The exposure is the
        camera's whatever its tone mapping, where three.js applies `toneMappingExposure` in its tone mapping alone, and
        the clear colour is tone mapped with the scene, as three.js r187 tone maps its cleared frame target;
      - the named exposures and `ev100For(exposure:)`, which turns three.js's `toneMappingExposure` into EV100, are
        functions, as std names its constants (`pi()`);
      - the output pass is the frame's, so `info()` does not count it.
  - **Step 3 built tone mapping** (kama-graphics `3899adb`; its SPEC § The camera, § The renderer and § Tests):
    `ToneMapping::BlenderAgX`, the default, through a 57³ table a renderer makes once from the ported formulas
    (`blenderAgxTable()`, 87 ms natively at release, not a measurement) and reads tetrahedrally, as OpenColorIO reads
    Blender's; and `ToneMapping::AgX`, r187's. Twelve of Blender's entries are held within half a half float's step;
    eighteen swatches through each curve, Blender's within a step of what Blender 5.3 shows, worked from its own table;
    the `tone-mapping-blender-agx` golden on WARP and SwiftShader. 285 cases natively, in Firefox and in Chrome for
    Testing, 276 in Edge, each debug and release; 17 of 17 mutations caught. r187's golden waits on DXC natively.
    - **Settled, and reported:** the earlier tests set their cameras' tone mapping to `None`, so each golden and face
      check holds its own feature and the curves are held by their own cases; the table is stored as half floats, which
      move 3 % of its entries one step on the display, within the decided step.
  - **r187's golden, `tone-mapping-agx`, is written** (2026-11-18, the thirty-fifth session, kama-graphics `61c5661`), once
    `@kama/gpu` shipped DXC natively (kama-gpu `b123a03`, below): `tools/legs.sh` puts its `dxcompiler.dll` on the native
    legs' PATH, and `update-goldens.sh` wrote the golden with WARP's two legs agreeing. Held by mutation: DXC left off
    the PATH fails it natively by FXC's 2 texels. 286 cases natively, in Firefox and in Chrome for Testing, 276 in Edge.
  - **Step 4 built 4x MSAA, resolved by the GPU** (the same session, kama-graphics `c1a9f51`; its SPEC § The renderer,
    § Render targets and § Tests), the ladder's second rung: both passes at 4 samples a texel, on by default, the GPU
    averaging the linear scene into the scene's texture and discarding the samples. A white box turned 30 degrees holds
    an edge's texels to a quarter, a half and three quarters, linear in a float target and 137, 188 and 225 in an 8-bit
    one; three earlier colour checks now take an edge's texel as the resolve of 4 samples of the scene's colours. The
    four goldens with edges were written again. 288 cases natively, in Firefox and in Chrome for Testing, 278 in Edge,
    Edge's real GPU giving the same quarters; 6 of 7 mutations caught, the seventh (the samples stored) equivalent.
    - **Settled, and reported:** the sample count is the renderer's, fixed at 4 until the presets set the method (part
      5), with no public switch yet, so step 5's tone-mapped resolve and the method's choice arrive together.

- **2026-11-17, the owner: natively on Windows, `@kama/gpu` compiles shaders with DXC (A)** ("A: DXC natively
  (Recommended)", asked in full in the chat at the thirty-fourth session, when part 4's tone-mapping goldens could not be
  written).
  - **The problem:** natively, wgpu-native compiles its HLSL with FXC, its default; Firefox, Chrome and Edge compile with
    DXC. WARP natively (FXC) and WARP in Firefox (DXC) drew r187's AgX ramp with 2 of its 2,048 texels one step apart,
    so `tools/update-goldens.sh` refused. One golden per software GPU (GFX-1's question 3) assumed one compiler per GPU.
    Forced onto DXC (`WGPU_DX12_COMPILER=dxc`, Firefox's `dxcompiler.dll`, an experiment), native WARP drew Firefox's
    bytes for both tone-mapping ramps and all six earlier goldens.
  - **Beyond the goldens:** FXC is Microsoft's legacy compiler, "old, slow, and unmaintained" in wgpu-native's own header,
    and stops at Shader Model 5.1. wgpu-native's 64-bit integers on D3D12 are "DXC only"; wave operations, mesh shaders
    and ray tracing on D3D12 (area 4's PR #630) need Shader Model 6, which only DXC compiles.
  - **(A):** `@kama/gpu` ships `dxcompiler.dll` beside native Windows programs, and wgpu-native, whose default is to
    use it when it finds it, compiles with DXC. When the DLL is missing, FXC is the next method down, reported, never
    stopping a program. The web build is untouched. Goldens stay one per software GPU. It is a `@kama/gpu` row brought
    forward, as `writeTexture` was.
  - **Set aside:** (B) FXC kept, a golden per leg where two legs of one GPU differ, Shader Model 6 waiting.
  - **Corrected the same day, and asked again:** the question said the DLL came under LLVM's University of
    Illinois/NCSA licence. That is DXC's source. Microsoft's prebuilt binaries (v1.9.2609's `dxc_2026_09_29.zip`, 21.2 MiB
    for x64's `dxcompiler.dll`) come under "Microsoft Software License Terms, Microsoft DirectX Shader Compiler": only
    the listed distributables may be distributed, and whoever distributes must "require distributors and external end
    users to agree to terms that protect it and Microsoft at least as much as this agreement" and indemnify Microsoft.
    Firefox's `dxcompiler.dll` is Mozilla's own build from DXC's source ("1.9.0.0 (private, 00000000)", signed by Mozilla,
    24 MB, no `dxil.dll`): an open-source build signs its shaders itself, and it ran all 276 of `@kama/graphics`' cases on
    the Radeon 880M as well as every frame on WARP. Not legal advice.
  - **The owner's answers (2026-11-17, "A: build from source (Recommended)" and "A: commit step 3 now
    (Recommended)"):**
    1. `@kama/gpu` builds DXC from its open source at a pinned tag (v1.9.2609), as Firefox does, under the NCSA licence
       and its components' notices, with a build script as `@kama/window` has for SDL3. DXC's Windows build needs Visual
       Studio 2022's Build Tools (the C++ workload) and the Windows SDK 10.0.26100, which the owner allowed installing on
       this machine. Set aside: Microsoft's prebuilt DLL under its terms; FXC kept. **Amended on 2026-11-18, below:**
       built with msys2's clang, not Visual Studio's tools.
    2. Part 4's step 3 is committed before DXC lands, with Blender's AgX goldens. r187's `AgX` is held on every leg by
       its swatches, within a step of its float64 formulas, and its golden, `tone-mapping-agx`, is written once WARP's two
       legs agree under DXC.
  - **Amended on 2026-11-18, the owner: DXC is built with msys2's clang, so nothing of Microsoft's ships (A)** ("All as
    recommended", asked in full in the chat at the thirty-fifth session's start, before anything was installed).
    - **Found first:** Firefox's `dxcompiler.dll`, built by clang against a Visual Studio sysroot (Mozilla's
      `taskcluster/scripts/misc/build-dxc.sh`), imports `MSVCP140.dll`, `VCRUNTIME140.dll` and `VCRUNTIME140_1.dll`
      (`objdump -p`): Microsoft's Visual C++ runtime, which Windows does not include and Firefox ships in its own folder.
      `@kama/gpu`'s `wgpu_native.dll` imports only Windows' own DLLs, and kama links mingw's C++ runtime into every
      Windows program statically (kama's `docs/targets.md`). Built as Firefox builds it, DXC would add Microsoft's runtime
      to every game, under Visual Studio's terms for distributable code. Those terms were not read: Microsoft's page
      loaded without them. Not legal advice.
    - **(A):** DXC v1.9.2609 is built in msys2's UCRT64 by clang, the compiler kama drives on Windows, with its C++
      runtime linked statically as kama links its own. The DLL then imports only Windows' DLLs and carries DXC's NCSA
      licence, its components' notices and the mingw-w64 runtime's, which every kama program on Windows already
      carries. Nothing from Visual Studio is installed. It is probed first: Microsoft's build documentation assumes
      Visual Studio, and Hexops' mach-dxcompiler (2024) built DXC with Zig's clang against mingw-w64 only with patches.
      A build that needs patches the package would have to keep comes back to the owner with the measurement.
    - **Set aside for now:** (B) Visual Studio's Build Tools with the static runtime (`/MT`), Microsoft's runtime code
      inside the DLL under Visual Studio's licence, read before building: the fallback if (A) cannot build. (C) As
      Firefox, Microsoft's runtime DLLs shipped beside the program. The Build Tools install allowed on 2026-11-17 waits
      on (B).
  - **Decided on 2026-11-18, the owner: `@kama/gpu` fetches Microsoft's own DXC release, as wgpu and Bevy do** ("ya it
    sounds like we fetch it", after asking "How do others do this? Direct X is meant to be used... why are we trying to
    work around things?"). It replaces both amendments above.
    - **(A) needs patches** (the probe, `.scratch/s35/dxc/FINDINGS.md`): DXC takes its Windows path only under
      `_MSC_VER`, and that path includes Microsoft's ATL, which only Visual Studio ships; 130 of its files use ATL's
      types. Under mingw-w64 it falls back to its own stand-in for Windows' types, and LLVM's Windows code then clashes
      with the real headers. Hexops' fork did it in 2023 (21 commits over 44 files, built by Zig, against a DXC two
      years older), now in its graveyard organisation.
    - **How others ship it:** wgpu's and Bevy's documentation have a game ship `dxcompiler.dll` and `dxil.dll` from
      Microsoft's DXC releases, FXC the fallback when they are missing, and wgpu offers a static DXC built from Hexops'
      fork; Chrome and Firefox build DXC with Microsoft's toolchain; Godot translates its shaders to DXIL through Mesa's
      NIR. FXC needs no DLL because it is part of Windows; DXC is not.
    - **Measured:** Microsoft's v1.9.2609 `dxcompiler.dll` and `dxil.dll` import only Windows' DLLs (its runtime linked
      statically), and with them beside the program native D3D12 offers 44 features with `shader-f16`, on the Radeon
      880M and on WARP, against FXC's 33. Its terms (`LICENSE-MS.txt` in the release) are Microsoft's for distributable
      code: an application that ships it adds significant primary functionality, has its distributors and end users
      agree to terms that protect it and Microsoft at least as much (a game's EULA), and indemnifies Microsoft except
      for claims based solely on the unmodified code. Not legal advice.
    - **How:** the package fetches the release pinned by URL and SHA-256 at setup, as it fetches wgpu-native's SDK, and
      never commits it, so kyoten distributes none of Microsoft's code; whoever ships a game obtains the DLLs from
      Microsoft under those terms, as a Bevy game's developer does, and the package's documentation says so. FXC stays
      the next method down when they are missing, reported. Steam's common redistributables (Visual C++, .NET, DirectX
      9, OpenAL, XNA, PhysX) do not include DXC, so it goes in a game's own depot beside the program, as the Agility SDK
      does. WARP's two legs are held to agree on every golden with Microsoft's build before r187's golden is written:
      last session's agreement was measured with Firefox's.
    - **Built the same day as `@kama/gpu`'s GPU-16** (kama-gpu `b123a03`, its AGENTS.gpu.md item 16): `tools/fetch-dxc.sh`;
      the seam printing one line, once, when an adapter answers on Direct3D 12 without `dxcompiler.dll` loaded; the
      fallback adapter held to `ShaderF16` natively; and the gate needing the DLL on Windows, with one run without it
      held to FXC. `dxil.dll` turned out not to be needed. WARP's two legs agreed on every golden under Microsoft's DLL.

- **2026-11-18, the owner: how a program chooses its anti-aliasing, (A) one list of whole methods on the renderer** ("A
  (Recommended)", asked in full in the chat at the thirty-sixth session's start, before part 4's step 5 was built).
  Reading the code for step 5 found that part 4's question 1 decided the ladder and the thirty-fourth session settled the
  method on the renderer, but nothing had decided how a program names it: step 4 left the sample count a private 4.
  - **The problem:** a program could not turn anti-aliasing off, as a pixel-art game or a program running its own wants,
    nor choose a resolve, and a game's graphics menu changes the method while the game runs. The sample count is built
    into every pipeline and a target's textures, so a change means new ones at the next render. The shape decides what a
    program can get wrong and where the later methods go: 8x natively, TAA, SMAA, FXAA (FEATURES.md's anti-aliasing
    row).
  - **Prior art** (`.scratch/s33/part4-sources/`): three.js r187 takes `antialias` and `samples` when the renderer is
    made, `samples` a getter only after (`Renderer.js`); Bevy 0.20.1's `Msaa { Off, Sample2, Sample4, Sample8 }` is a
    component on a camera, changed at any time, with FXAA, SMAA and TAA separate components (`bevy_render/src/view/mod.rs`);
    Godot 4.7.2's `viewport_set_msaa_3d` (disabled, 2x, 4x, 8x) changes at any time, with screen-space AA and TAA
    separate; Filament 1.81.0's `MultiSampleAntiAliasingOptions` is `enabled`, `sampleCount` and `customResolve`
    (`Options.h`); Unreal's is one method list (None, FXAA, TAA, MSAA, TSR), from its documentation.
  - **(A):** `@nonExhaustive type enum Antialiasing { Msaa4ToneMapped, Msaa4, None }`, a property pair on the renderer,
    `antialiasing()` and `antialiasingMut()`, as `clearColor`. `Msaa4ToneMapped`, the tone-mapped resolve, is the
    default, as the presets for desktop and the web take it; `Msaa4` is the GPU's resolve; `None` draws one sample a
    texel. Every value is valid. A change takes effect at the next render, its pipelines and a target's textures made
    at the new count, and the pipelines kept per count, so switching back compiles nothing. Later methods join the same
    list as the ladder's rungs, each naming the GPU features it needs, the next one down taken and reported when one is
    missing: 8x natively where the adapter has it (WebGPU's core allows only 1 and 4), TAA, SMAA, FXAA. It is area 4's
    model as it stands: one technique, one ladder, a preset picking one method.
  - **Its cost:** a combination, such as MSAA with SMAA, is a method of its own when one is wanted, as in Unreal's list;
    a changed method compiles at the next render, a hitch until part 5 compiles pipelines off the frame.
  - **Set aside:** (B) two settings, a sample count and a resolve, as Bevy and Filament: a resolve set with MSAA off means
    nothing, and the post-process methods would add a third setting, so one ladder becomes three; (C) chosen when the
    renderer is made and fixed after, as three.js r187: a settings menu would need a new renderer, which compiles every
    pipeline again anyway.
  - **Settled with it, laid out with the question and reported:**
    - the tests written before step 5 keep the GPU's resolve, so their goldens keep their bytes, as step 3 set those
      tests' tone mapping to `None`; new goldens hold the tone-mapped resolve and `None`;
    - the weight is a sample's brightest channel, Lottes' reversible form as Filament's `customResolve`: each sample
      `c / (1 + max3(c))`, averaged, then `c / (1 − max3(c))`, the form part 4's question 1 measured with
      (`.scratch/s33/part4/resolve_edge.py`; a luma weight, Unity HDRP's, agrees on grey). Alpha is averaged plainly,
      as the GPU's resolve averages it;
    - the resolve is a pass of its own writing the linear scene, as the decision says, so later effects read it; `info()`
      does not count it, as it does not count the output pass;
    - `antialiasing()` says the method asked for. Both rungs are core WebGPU, so nothing falls back yet; the report of
      the method chosen comes with part 5's report of the device's features.
  - **Step 5 built it, and so part 4** (the thirty-sixth session, kama-graphics `dad8fe2`; its SPEC § The renderer,
    § Render targets and § Tests): `Antialiasing` and the property pair; the tone-mapped resolve, a pass of its own reading the
    shaded pass's stored samples as a `texture_multisampled_2d<f32>`; pipelines kept per count, and a target's
    multisampled scene and depth made again when the count changes. One renderer draws a box turned 30 degrees into one
    float target, its method changed between renders, and each texel is held to what its method makes of k of its 4
    samples, worked in float64: at one sample of four on (20, 4, 1) over a dark clear, red 0.38 by the tone-mapped
    resolve where the GPU's gives 5.04. The goldens `anti-aliasing-msaa4-tone-mapped`, `anti-aliasing-msaa4` and
    `anti-aliasing-none`, WARP's two legs agreeing. Every test written before step 5 keeps the GPU's resolve, so no
    golden moved. 299 cases natively, in Firefox and in Chrome for Testing, 286 in Edge, each debug and release; 24 of 24
    mutations caught, among them a luma weight and the older tests left on the default. The one expected to be
    equivalent, a target's record of its count not kept, is caught too: a method set back then keeps the other count's
    textures.
    - **Settled while building, and reported:**
      - the tone-mapped resolve is held within two half-float steps: it rounds twice, the samples stored and the texel
        written, and undoing the weight multiplies the first by 1/(1 − the mean's brightest channel). WARP measured 1.1
        steps at one sample of four, every channel about 5.5e-4 of itself low, where a luma weight would read 0.87, a
        weight never undone 0.27 and the GPU's resolve 5.04;
      - two guards, each a texel the weight alone would spoil: a sample stored as infinity is taken as 65504, so its edge
        is a number, never NaN (a box whose shader squares 10^30 holds it on every GPU, since WARP stores a finite
        overflow as 65504); and the brightest channel is taken at 0 or above in the weight and its undoing alike, so a
        negative clear colour comes back as it was. Writing that case found the undoing unfloored, which turned a texel
        all clear to the clear colour over 1.25, fixed before the step was committed;
      - the multisampled scene is a `TextureBinding` under every method: WebGPU's core has no transient attachment the
        GPU's resolve alone could take instead, so the usage costs nothing a method without it would save.

- **2026-11-18, the owner: GFX-1's part 5, its three questions, each (A) as revised** ("all sounds good now as revised
  recommendations", asked in full in the chat at the thirty-sixth session's end, after part 4 was built). The first
  draft of question 1 offered compiling ahead and skipping a draw whose pipeline was not ready. It said Godot's
  ubershader could not serve a node material, and that a renderer waiting for its pipelines could exist only natively.
  The owner asked: "We are building a general purpose solution. Shouldn't we support the uber shader designation
  approach? Shouldn't we also support pre-compiling all shaders as an approach? … recall that before shaders the fixed
  function pipeline was basically an 'uber shader'." Both claims were wrong, as the sources showed, and the question was
  laid out again. Of question 2: "How flexible are the quality settings? can developers of a game specify what falls
  into each quality?" Of question 3: "it sounds like this is just a scope question? we build what we know and add on as
  we go?" The sources are `.scratch/s33/part4-sources/`, and Unreal's and Unity's documentation.
  1. **Pipelines: every way, chosen by the program.** It widens area 3's item 3, where an object drew a frame or two
     late: a frame is still never a hitch unless a program asks for one.
     - **Compiling ahead:** `renderer.compile(scene:, camera:)` hands back a request the program polls, as `@kama/gpu`'s
       pipeline requests are polled: `Ready` once every pipeline the scene needs has answered, a refused material still
       reported by `takeErrors()`. It compiles general forms and stand-ins too, so a loading screen waits on it and a
       test compiles before it renders.
     - **A miss,** a draw whose pipeline is not ready (a material new at run time, a method changed), is a setting on
       the renderer that a mesh may override (a hero object waits, a particle skips). This first said a material; step
       3's question 1 made it the mesh's:
       - `General`: the material's own general form, the same graph with every option the renderer would otherwise
         compile in read from uniforms instead, so it draws the same pixels, slower. Godot 4.7.2 does this
         (`render_forward_clustered.cpp:496-531`): each material's shader is compiled a second time with its
         specialization constants as push constants and culling in the shader, when a mesh loads, the loader waiting
         for it (`:5030`). Each feature that adds such an option adds it to the general form, with a case that both
         forms draw the same pixels. Today's one is the cull flip for a mirrored object;
       - `StandIn`: a material the program names, the library's plain grey by default, as Unreal's
         `r.PSOPrecache.ProxyCreationDelayStrategy` 1 draws the engine's default material;
       - `Skip`: nothing until the pipeline is ready, as Bevy and Unreal's default (strategy 0) do;
       - `Wait`: compiled during the frame, as three.js r187 does, and Godot when even the general form is missing
         (`pipeline_hash_map_rd.h:193`). It is for tools, tests and cutscenes. On the web the page does not freeze,
         but the browser's GPU process waits at the submit, so the frame is late on both legs alike.
     - **The default is `General`, then `Skip`** when the general form is not ready or there is none, as for a graph
       new at run time. `info()` counts the draws drawn each way, so a test or a loading screen can wait for no misses.
     - **The fixed-function point:** a preset's settings are already values (area 3's item 2), so a thousand standard
       materials share one pipeline. The general form carries the same idea to whatever would otherwise compile a new
       variant.
     - **Set aside:** (B) compiling ahead and skipping, the first draft, which left out three of the engines' ways;
       (C) (A) without `General`, cheaper to build, but a miss then always changes what the player sees.
     - **Part 5 builds** the setting with its four ways and the general form for the one option there is, the cull
       flip. Each later feature extends it as it arrives. Compiling everything at start from a list is question 11's.
  2. **Quality presets: a value the game owns, the library's four only starting points.**
     - `type value Quality` has one field per technique, each the technique's whole setting: the method now, and later
       its parameters, such as a shadow map's size. The library's four are `Quality.make(preset:)`, `Low` to `Ultra`;
       this first named them `Quality.low()` to `Quality.ultra()`, and kama's rule renamed them (step 4's questions).
     - A game makes as many as it likes and names them ("Steam Deck", "Quest 3"), each from one of the library's or
       from nothing. `renderer.applyQuality(quality:)` writes every technique, takes the next method down where the
       device lacks a feature, and hands back the `Quality` in effect; a player's settings menu still changes one
       technique after it. The renderer answers per technique what the device can do (step 4's questions 1 and 2).
     - In kyoten a game's presets are records, and its rule, or kyoten's default rule, picks one per machine. That side
       comes with the render module's row, not part 5.
     - **Prior art,** from their documentation: Unity's quality levels are the project's, how many, their names, what
       each holds and each platform's default; Unreal's are four numbered levels per scalability group, Epic's defaults
       in `BaseScalability.ini`, which a project overrides level by level in its `DefaultScalability.ini`
       (`[ShadowQuality@2]`).
     - **Set aside:** (B) four fixed levels a game fills in, Unreal's, so a Deck or Quest preset squeezes into a number;
       (C) the library's contents, the first draft, a game only changing one technique after applying one.
     - **The library's four hold provisional contents** until measured (timestamp queries, GPU-6; a tiled GPU at
       GFX-5): low takes the GPU's resolve, and the rest the tone-mapped one. No preset turns anti-aliasing off.
  3. **Question 11 is scope: part 5 builds what is known, and the rest is decided at its row.** Part 5 builds compiling
     at load and the miss setting, and keeps the rest open: a material's WGSL is the same each time it is generated, so
     the `kyoten` tool can generate it ahead, and a pipeline's key holds everything that made it, which a cache on disk
     keys on. Compiling everything from a list (recorded from play, as Unreal's bundled cache, or written by the tool
     from a game's records), WGSL built ahead, DXIL and the cache on disk natively are decided at question 11's row, at
     the join.
  - **Step 1 built** (the thirty-sixth session, kama-graphics `ee90ef7`; its SPEC § The renderer, § Misuse and § Tests):
    every pipeline a slot asked for with `@kama/gpu`'s `createRenderPipelineAsync` and polled by each render, which never
    uses one it asked for itself; `WhileCompiling` with `General` (skipping until step 2 gives a material its general
    form), `Skip` and `Wait`; the frame's own passes the same way, the GPU resolving while the tone-mapped resolve
    compiles and the output pass left out while it compiles; `compile(scene:, camera:)`, a polled `CompileRequest`;
    `info()`'s `misses`, `skipped` and `waited`. The steps after it: the general form for the cull flip, `StandIn` and
    the per-material override, then the presets.
    - **Found while building:** under the synchronous call, a material whose pipeline the device refuses invalidated
      the whole frame, so the box beside it did not draw either. Off the frame it is skipped alone and reported once,
      as `Material`, in the device's words. Each leg words it its own way: wgpu-native names
      `max_inter_stage_shader_variables`, Dawn each location past 16, and Firefox passes on only wgpu's first line.
    - **Settled while building, and reported:** the tests written before part 5 compile during the render (`Wait`), so
      one render draws everything as they were written to read, as step 5 kept them on the GPU's resolve; a mesh's two
      refusals are one report; a refusal a compile request finds is reported by `takeErrors()` or the next render; a
      refused pipeline of the renderer's own is `GraphicsErrorKind::Pipeline`, which no case can provoke.
    - Red first: on the API's stub, 9 of the 22 new cases failed. 322 cases natively, in Firefox and in Chrome
      for Testing, 309 in Edge, each debug and release; 27 of 28 mutations caught, the one left a refused
      resolve counted as a miss, a fault no case can provoke. A render's own refusals left unreported was caught only
      once the gate counted the line a printing renderer writes, since `takeErrors()` sweeps them anyway.
  - **Step 2 built** (the thirty-seventh session, kama-graphics `339123a`; its SPEC § The renderer, § Misuse, § The
    compiler and § Tests): the general form, for the one option there is, the cull flip, as the thirty-sixth session
    laid it out.
    - `NodeBuilder.generalWgsl()`, written in the same pass as `wgsl()`: one more varying, flat, whether the object is
      mirrored, from its world matrix's determinant; `fs` discarding a face that faces away after its shading; `fsCull`,
      the depth prepass's fragment stage.
    - Its two pipelines cull nothing, keyed by its WGSL and the samples a texel, so one serves mirrored meshes and
      others. `General` draws by it while a mesh's own pipelines compile; a miss asks for it, and so does `compile`.
    - `RenderInfo.general`, each such draw also a miss. A general form the device refuses is reported once, as
      `Material`, once its material's own pipeline is made.
    - **Measured on every leg:** the general form takes two of the 16 values a device passes between the stages, its
      varying and `front_facing`, which WebGPU counts as one. So a material passing 15 or 16 has none, and one passing
      14 has one, on wgpu-native and on Dawn (`.scratch/s37/kg/probe14.log`, `probe15.log`).
    - **Found while building, and fixed:** natively a render could draw with a pipeline it had asked for itself, where
      `@kama/gpu`'s threads answered before a later draw sharing it, which step 1 said could not happen. Twelve boxes by
      turns of two materials drew five on a new scene's first render, on every native run. Every request is now polled
      once, at the start of a render, a compile and `takeErrors()`. On the web a browser answers only between ticks, so
      only the native leg could race.
    - **Settled while building, and reported:** `compile` asks for general forms only under `General`, as it asks for
      what the settings are now; the discard after the shading is held by the WGSL text alone, since natively wgpu
      takes a sample after it too; `facing` and `fsCull` are names the compiler writes, and a function named
      `determinant` is refused.
    - Red first: on the API's stub, 16 of the first 36 new cases failed; the race's case failed on 3 of 3 native runs
      before the fix, and four more cases came with it. 362 cases natively, in Firefox and in Chrome for Testing, 349 in
      Edge, each debug and release. Every general form's image matched its own pipelines' byte for byte on WARP,
      SwiftShader and Edge's GPU. 37 of 39 mutations caught, the two left shown equivalent by a run (the general depth
      pipeline running `fs`, only slower; `compile` polling nothing at its start, since its asks skip a slot already
      asked and its request polls).
  - **Step 3's two questions, each (A)** (the owner, 2026-11-19: "I will take your recommendations", asked in full at
    the thirty-seventh session's end):
    1. **The override is the mesh's, not the material's.** `mesh.whileCompiling()` and `whileCompilingMut()`, an
       `Optional<WhileCompiling>`, `None` by default, meaning the renderer's. Later drawable kinds, such as instanced
       meshes and particles, carry the same pair, and `Material` does not change.
       - **Why:** the decision above named the material, but its own examples are objects. A rock material shared by a
         hero rock beside the camera and fifty in the distance cannot make the first wait and the rest skip. And kama's
         contracts carry no default methods, so a method on `Material` costs every material a program writes.
       - **Prior art,** read by an agent, each claim cited (Unreal's source is private, so its facts come from Epic's
         API pages and forum posts). Unreal alone is finer than one setting: `r.PSOPrecache.ProxyCreationDelayStrategy`
         (0 skips, 1 draws the default material) beside a C++ opt-in per component class,
         `UPrimitiveComponent::UsePSOPrecacheRenderProxyDelay()`. No engine lets a material choose in a shipped game:
         Unity's player always waits (its cyan placeholder is the Editor's), Godot has no setting (its general form,
         then waiting), and Bevy skips, with a global `synchronous_pipeline_compilation`.
       - **Set aside:** (B) on the material, as first worded; (C) both, the mesh's over the material's over the
         renderer's, the most flexible, but two places to look.
    2. **The stand-in is the library's lit grey, compiled when its way is first in effect.**
       - A `MeshStandardMaterial` of #808080, roughness 1 and metalness 0, lit by the scene so the object's shape still
         reads, as Unreal's default material, `WorldGridMaterial`, is lit. A program names its own with
         `renderer.standIn()` and `standInMut()`, a `Shared<Material>`.
       - It is drawn by its general form, so one pair of pipelines serves every mesh, mirrored or not. Every mesh shares
         one vertex layout, so there is no variant it cannot cover; Unreal precaches its default material for the
         common variants, but not for those that hang on a vertex layout.
       - `compile()` asks for it, and so does the first render with a draw whose way is `StandIn`. Until it is ready
         those draws are skipped, as `General` skips while a general form compiles.
       - **Set aside:** (B) compiled when the renderer is made, ready before any draw needs it, but a compile every
         program pays at its start, one that never takes `StandIn` too.
  - **Step 3 built** (the thirty-eighth session, kama-graphics `9f5f488`; its SPEC § The renderer, § Misuse, § The scene
    graph and § Tests): `StandIn` and the mesh's override, as the thirty-seventh session laid them out.
    - The mesh's way is carried by the scene's walk into its table beside the material. Each draw's way is its mesh's,
      else the renderer's, in `render` and `compile` alike, so `waited` counts a mesh's `Wait`.
    - `WhileCompiling` is `General`, `StandIn`, `Skip`, `Wait`. The renderer makes the stand-in in its ctor;
      `standIn()` and `standInMut()`. It is drawn by its general form, with its own look group and the mesh's geometry
      and record, and asked for by a miss and by `compile` where any mesh's way is `StandIn`.
    - `RenderInfo.standIn`, each such draw also a miss.
    - **Settled while building, and reported:**
      - a material refused outright is not drawn by the stand-in: `StandIn` is what a draw does while it compiles,
        and a refused material never draws (step 1). Drawing a broken material with an error material, as Unity's
        magenta and Unreal's default material in its editor do, would be a feature of its own, offered to the owner;
      - the frame's own passes, the resolve and the output, take the renderer's way, never a mesh's;
      - a stand-in the compiler refuses is reported once in its compile's words, and one whose general form the device
        refuses once as `Material`, whether or not any pipeline of its own is made; the draws that would take either
        are skipped, never drawn by the stand-in's own pipelines for the mesh's variant;
      - a stand-in changed between renders takes effect at the next render, as every property pair does.
    - **Found while writing the cases:** a pipeline is the renderer's for a material's WGSL, whichever material wrote
      it, so two plain `MeshStandardMaterial`s share every pipeline and general form, the library's grey stand-in
      included. The cases' materials that must not share one carry nodes of their own; three first drafts held
      nothing until they did.
    - Red first: on the API's stub, 17 of the first 33 new cases failed, the rest holding what the stub already
      did, for the mutations. Four came after: three for a stand-in its compile refuses, and one for a refused
      material whose way is `StandIn`. Every case is held on the first render of a variant nothing asked for, after a
      compile polled to `Ready`, so none races natively. 399 cases natively, in Firefox and in Chrome for Testing, 386
      in Edge, each debug and release; every stand-in's image matched a grey `MeshStandardMaterial`'s own pipelines'
      byte for byte on WARP, SwiftShader and Edge's GPU.
    - 26 of 28 mutations caught (`.scratch/s38/kg/list3.py`). The two left: the stand-in drawn once its shaded pipeline
      alone is ready, which only a race between a pair's two answers could show, since both are asked together; and a
      released slot's way left in the table, shown equivalent, since a released slot is never drawn and one taken again
      is written, its way with it, before it is drawn. `compile` asking for the stand-in for a mesh whose material is
      refused went uncaught until that case was added.
  - **Step 4's three questions, each (A)** (the owner, 2026-11-19: "I will take your recommendation on all", asked in
    full at the thirty-eighth session's end). The peers' prior art was read by an agent from the pinned sources
    (`.scratch/s33/part4-sources/`, each claim cited) and spot-checked (`.scratch/s38/step4-prior-art.md`): every engine
    but Bevy steps down rather than fail, the step-down at most a log line, and none hands back what was asked, what was
    chosen and why.
    1. **`applyQuality(quality:)` hands back the `Quality` in effect,** each technique's method as chosen, and
       `renderer.quality()` reads the same at any time, a technique set directly included. A program compares it with
       what it asked for, and question 2's query says why one differs. Nothing is printed, since a weaker device
       stepping down is expected, never a misuse. Godot and Unity expose what is in effect, though only as a
       by-product; three.js's getter answers what was asked, even after it clamped.
       - **Set aside:** (B) a report type, each technique's asked, chosen and missing feature: richer, but no engine has
         one, and it is a second type to keep in step with `Quality`; (C) nothing handed back, a step-down printed and
         recorded as an error, as Godot and Bevy do, though a step-down is no mistake of the program's.
    2. **The renderer answers per technique, in the library's terms,** by the same rule `applyQuality` steps down by:
       `renderer.supportsAntialiasing(method:)` now, and a query beside it for each technique as it arrives, as Unity's
       per-technique `SystemInfo` and Godot's per-usage queries answer. The raw features stay `@kama/gpu`'s
       `device.features()`. This changes area 4's item 1, which said "as three.js's `hasFeature`": whether a format
       takes 8x MSAA natively is a per-format sample count, not a feature's name, and a list of features makes every
       program know which features each method needs.
       - **Its name is kama's:** the question offered `supports(antialiasing:)`, but kama has no overloading, so a later
         `supports(shadows:)` beside it is refused ("duplicate method 'supports'… kama has no overloading", measured
         on 0.9.978, `.scratch/s38/probe4/overload.kama`). Each technique's query names its technique, as Unity's
         `SystemInfo.supports…` do. Settled under kama's rule while recording the answer, and reported.
       - **Set aside:** (B) three.js's `hasFeature(feature:)` with `@kama/gpu`'s names, which cannot answer the 8x
         question; (C) both.
    3. **Step 4 builds what can be held now; the step-down comes with the first method a device may lack.** Every method
       on the ladder today is core WebGPU, so nothing can step down yet. Step 4 builds `Quality`, the library's four,
       `applyQuality`, `quality()` and `supportsAntialiasing(method:)`, true for each method on every device. The
       step-down and the cases that hold it are built with the first method that needs a feature, on a real device: 8x
       MSAA natively, filed as `@kama/graphics`' GFX-19, which starts in `@kama/gpu`'s GPU-17. wgpu-native v29.0.1.1's
       C API declares the native feature 8x needs (`WGPUNativeFeature_TextureAdapterSpecificFormatFeatures`,
       `wgpu.h:139`) but has no call that asks a format's sample counts, where Rust's wgpu has
       `Adapter::get_texture_format_features`. GPU-17's route, a wgpu-native PR as kyoten helps land #630, or a probe of
       an 8x texture in an error scope, is decided at its row.
       - **Set aside:** (B) 8x MSAA natively within step 4, which grows part 5 by `@kama/gpu`'s query and a method with
         its goldens; (C) the step-down written now and held against a pretend device, code no real device reaches, for
         a method that does not exist yet.
    - **Settled under kama's rule while recording the answers, and reported:** the library's four are one ctor with a
      required parameter, `Quality.make(preset: QualityPreset::High)`, where part 5's question 2 named `Quality.low()`
      to `Quality.ultra()`. kama's SPEC § Construction (KR-367) writes one ctor with a required parameter when only a
      setting differs, so a settings menu's choice reaches it from a variable with no `if`. `Quality.of(antialiasing:)`
      is the memberwise ctor, a quality built from nothing, which gains a parameter with each technique, so a program
      building one that way states every technique. The shape compiles and runs on 0.9.978
      (`.scratch/s38/probe4/shape.kama`).
  - **Step 4 built, and so part 5** (the thirty-ninth session, kama-graphics `aba102b`; its SPEC § The renderer and §
    Tests), as the thirty-eighth session laid it out:
    - `Quality` (`src/quality.kama`), a `type value` with one public field per technique, today `antialiasing`;
      `Quality.of(antialiasing:)`; `Quality.make(preset:)`, `QualityPreset::Low` taking `Msaa4` and `Medium`, `High` and
      `Ultra` `Msaa4ToneMapped`.
    - On the renderer: `applyQuality(quality:)`, which writes the method and hands back `quality()`; `quality()`, made
      from the settings at each call, so a method set by `antialiasingMut()` reads back there; and
      `supportsAntialiasing(method:)`, true for each method.
    - **Settled while building, and reported:**
      - `Quality` is `@generate(Equatable)` (probed on 0.9.978), so a program compares what it asked for with what
        `applyQuality` handed back by `==` and `!=`, and a technique that joins as a field joins the comparison with no
        code;
      - `antialiasing()` says what was set and `quality()` what is in effect, the same until a method a device may lack
        exists (GFX-19).
    - Red first: 14 new cases, all failing on the API's stub, and the anti-aliasing run's switch back to the tone-mapped
      resolve routed through `applyQuality`, so an image holds that the next render draws by what was applied. Five of
      the first draft's cases passed on the stub, since they read the method wanted from the preset, which the stub
      also had wrong; each now states its method. 414 cases natively, in Firefox and in Chrome for Testing, 401 in
      Edge, each debug and release. 12 of 13 mutations caught (`.scratch/s39/kg/list4.py`); the one left, `applyQuality`
      handing back the quality it was handed, is equivalent until a method can step down, and GFX-19's cases hold it.
  - **Found while mutating step 4, and fixed first** (kama-graphics `a51d169`): a mesh's two refused pipelines, the
    shaded and the depth-only, were reported twice where natively they answered at two polls, the first in the
    depth-only pipeline's words, so a program reading `takeErrors()` saw the material twice. One native run in fifteen
    printed the depth-only line alone, which the gate's count failed. A probe holding one twin's answer for its next
    poll reproduced it every time (`.scratch/s39/kg/probe5.py`): 24 reports for twelve meshes before the fix, 12 after,
    and each half of the fix taken out was caught (`probe6.py`). The first found is reported and its twin never, for a
    general form's two as well, and the gate counts either twin's words.

- **2026-11-19, the owner: GFX-1's part 6, step 1's two questions, each (A), and its settled details** ("So far I think
  your recommendations sound good", asked in full in the chat at the thirty-ninth session's end, once part 5 was built).
  Step 1 puts the renderer in a window, `Renderer.make(window:, options:)` (part 1's question 1). The peers' prior art
  was read by an agent from the pinned sources and from the same tags' files fetched for it, each claim cited
  (`.scratch/s39/part6-prior-art.md`).
  1. **A camera's aspect follows what it draws into, unless the program fixes it.** `aspect` leaves
     `PerspectiveCamera.make` and `withInfiniteFar`, and `aspect()` and `aspectMut()` become an `Optional<float32>`,
     `None` by default: at each render the renderer takes the width over height of the target or window the camera draws
     into. A program that wants a fixed shape, a 2.39 letterbox or a split screen's half, sets one, and `None` follows
     again. Bevy 0.20.1 (`camera_system`, `bevy_render/src/camera.rs:342-449`; `PerspectiveProjection::update`,
     `bevy_camera/src/projection.rs:388-392`), Godot 4.7.2 (the projection made from the viewport's size each frame,
     `renderer_scene_cull.cpp:2697-2734`) and Unity (its documentation: "automatically calculated from the screen's
     aspect ratio") follow by default, and Unity alone keeps a program's own until `ResetAspect()`, as `None` does here.
     - **Set aside:** (B) the program's, as three.js r187's (`PerspectiveCamera.js:29-33`; the renderer never writes it)
       and Filament 1.81.0's: every program writes a resize handler, and one that forgets draws a stretched picture;
       (C) always follow, with no override, as Godot: a fixed shape then needs a target of that shape.
  2. **Vsync is a property pair on the renderer, `presentMode()` and `presentModeMut()`, with `@kama/gpu`'s
     `PresentMode`, `Fifo` by default,** every peer's default: Bevy's `Window.present_mode` (`window.rs` L1242-1243),
     Godot's `VSYNC_ENABLED` (`main.cpp` L2839-2842), and Filament's WebGPU backend, which always takes `Fifo`. A change
     takes effect at the next render into the window, by configuring the surface again, and compiles nothing.
     `supportsPresentMode(mode:)` answers from the surface: on the web `Fifo` alone, since a WebGPU canvas has no
     present mode (the spec's `GPUCanvasConfiguration`) and the browser paces its frames; natively what the driver
     offers. A mode the surface does not offer is a misuse, reported, and `Fifo` is kept, as Godot falls back to FIFO
     with a warning (`rendering_device_driver_vulkan-4.7.2.cpp:3741-3770`) and Bevy's `AutoNoVsync` falls back to
     `Fifo`.
     - **Set aside:** (B) a field of `Quality`, as Unity's `QualitySettings.vSyncCount`: vsync is the player's display
       choice, not a technique with a cost ladder, and Godot keeps it a display setting; (C) fixed in the creation
       options, as Filament has no option at all: a settings menu would make a new renderer, compiling everything again.
  - **Settled, reported with the questions, and taken with them:**
    - **the creation options hold only the GPU request:** the power preference (`HighPerformance` by default, as Bevy's
      `WgpuSettings`), the fallback adapter, and `@kama/gpu`'s `DeviceOptions` (limits, features, printing, compile
      workers). Every drawing setting stays a property pair on the renderer, as Bevy's are components and Filament's are
      per View, where three.js's options mix them (`antialias`, `samples`, `alpha`);
    - **the window is opaque,** as Bevy's `transparent: false` and Godot's per-pixel transparency off by default. A
      transparent window, three.js's default (`alpha: true`, a premultiplied canvas), waits for a row of its own;
    - **resizing is automatic:** at each render into the window the renderer compares the window's `framebufferSize()`,
      as of the program's last `pump()`, with the size it configured at, and configures again and makes its
      size-dependent textures again when they differ, as Bevy and Godot do, where three.js waits for the program's
      `setSize`;
    - **it draws at the window's full device pixels,** as Bevy configures the surface at the window's physical size. A
      render scale, Godot's `scaling_3d_scale` and URP's `renderScale`, comes later, as a row of its own;
    - **sRGB comes from the surface's sRGB view,** `@kama/gpu`'s `caps.preferred()`, as Bevy takes one
      (`bevy_render/src/view/window/mod.rs:400-438`), so the output pass writes into the window as it writes an 8-bit
      target today.
- **2026-11-19, the owner: GFX-1's part 6, step 1's third question, (A), a read of the window beside a target's, by
  Bevy's way** (asked in full in the chat at the thirty-ninth session's end, found while readying step 1; "I'm good with
  your rec", then, asked again once recording it found Bevy's way was not what the question had said, "yes I will go
  with your rec"). Only a target was read (`readRenderTargetPixels(target:)`), and a render acquires, draws and presents
  the window's frame itself, so nothing outside the renderer can copy it before it is shown. Step 1's window cases and
  step 2's `examples/cube` hold the window's image, so both need one.
  - **`renderer.readWindowPixels()` hands back a `PixelRead`,** the type a target's read hands back, polled until it
    hands over its image: the window's size in device pixels, 8-bit RGBA, sRGB, top row first, as a target's, a BGRA
    frame's channels put in that order. It is a name of its own, since kama has no overloading. It captures the next
    frame a render draws into the window; a render that draws nothing (the GPU not yet answered, a window of no area)
    leaves it pending. Bevy 0.20.1's `Screenshot` takes a window or an image alike, captured at a later frame
    (`bevy_render/src/view/window/screenshot.rs:84-113`); Filament 1.81.0's `Renderer::readPixels` reads the swap chain
    within a frame, "intended for debugging and testing" (`Renderer.h:545-580`); Godot 4.7.2 reads a viewport's texture
    (`rendering_server.h:131`, `:562`).
  - **The frame read is drawn into a texture of the renderer's own, copied out, then drawn onto the window, as Bevy
    does,** and the window's frame asks for `RenderAttachment` alone. Bevy's surface asks for `RENDER_ATTACHMENT` alone
    (`window/mod.rs:419-423`); a frame with a screenshot pending draws into a texture of the window's size and view
    format (`screenshot.rs:425-434`), copies it to a buffer, and draws it onto the swap chain's view by a full-screen
    pass reading each texel with `textureLoad` (`:663-692`, `screenshot.wesl`). Here the output pass, the frame's last,
    writes into that texture instead of the frame's view, and the copy and the pass onto the frame follow in the same
    submit, before the present. So:
    - **a frame not read costs nothing.** A window made copyable costs on every frame: wgpu, which `@kama/gpu` runs
      natively, keeps Apple's display-optimised drawable only when the surface's usage is a render attachment alone
      (`framebuffer_only = config.usage == COLOR_TARGET`, wgpu-hal v29.0.0 `metal/surface.rs:73`, `:90`), and Apple's
      documentation of `CAMetalLayer.framebufferOnly` allows reads "at a cost to performance". Other platforms were not
      measured;
    - **every surface is read alike,** since the window is asked for nothing, so no read fails for want of `CopySrc`,
      and an XR swap chain later is no different;
    - **a frame read costs a texture of the window's size and one full-screen pass;**
    - **the read is the image the window was given,** not the window's own bytes read back, so the pass onto the
      window must change no byte. Settled in the build: a case holding every 8-bit value through that pass on each
      leg, since an sRGB view decodes and encodes each texel, or the pass copying bits through plain views.
    Godot reads its own texture too: it draws each viewport into a texture of its own and copies it to the window on
    every frame (`servers/rendering/renderer_viewport.cpp:925-943`), where Bevy pays only on a frame read.
  - **Set aside at the second asking:** (B) the window's own texture copied, the surface configured with `CopySrc`
    wherever offered, as three.js r187 configures every canvas (`RENDER_ATTACHMENT | COPY_SRC`,
    `webgpu/WebGPUBackend.js:361`), Filament makes a swap chain readable by its `CONFIG_READABLE` flag
    (`SwapChain.h:167-174`), and `@kama/gpu`'s triangle reads its window (its decision 15): it reads the window's very
    bytes with no extra pass, but costs on every frame on Apple's devices, and a surface without `CopySrc` fails the
    read. This was the first answer's mechanism, as the question described (A); (C) both, Bevy's way and Filament's
    flag at creation for a program reading every frame (recording video): more to build and hold, which no program
    needs yet, and a row of its own once one does.
  - **Set aside at the first asking:** (B) no window read, a program drawing the same scene into a target and reading
    that, as three.js r187 reads only targets (`readRenderTargetPixelsAsync`, `Renderer.js:3576`): no case would hold
    what the window shows, its format or its encoding; (C) Filament's explicit frame, a read between drawing and
    presenting: every program makes more calls, and it undoes the settled rule that each render presents its frame.
  - **Settled while recording it, for the owner to object to** (`.scratch/s39/probe7/window_read.kama`, compiled and
    run on 0.9.978 with stand-ins): reads asked before one render each take that frame; the renderer holds each read
    weakly, so a read the program dropped costs no pass; a renderer dropped first fails the reads it still holds, in its
    destructor, so none waits for ever; and on a renderer with no window the read answers `Failed` at its first poll,
    "the renderer has no window", where the program is looking, rather than as a `GraphicsError`.
- **Built, GFX-1's part 6, step 1, the renderer in a window** (the fortieth session, 2026-11-19, kama-graphics `11953c7`;
  its SPEC § The renderer, § Misuse, § The camera, § Reading the window back and § Tests), as the thirty-ninth session
  laid it out and the three questions above decided: `Renderer.make(window:, options:)` with `RendererOptions`, the
  power preference, the fallback adapter and `DeviceOptions`; the renderer in two halves, its settings and what its
  device makes (`RendererGpu`, internal), made at once by `withDevice` and at the render that finds the device answered
  by `make`; the window's surface configured at its `framebufferSize()` and present mode and again when either changes
  or it is out of date or lost, the frame acquired, drawn with a target's textures made without a colour, and
  presented; the camera's follow; the vsync pair; `readWindowPixels()` by Bevy's way, the output pass writing a texture
  of the renderer's own, copied for each read held and drawn onto the frame; `~Renderer()` failing the reads it holds;
  `GraphicsErrorKind::Device` and `Window`.
  - **The first probes, before the build** (`.scratch/s40/`): a posted `Resize` moves `framebufferSize()` on every leg;
    natively the surface takes that size, on WARP's Direct3D 12 and on the AMD GPU's Vulkan, which calls such a frame
    suboptimal, while a WebGPU canvas keeps its own pixels (`probe-resize`). A page reads a WebGPU canvas exactly only in
    the task that drew it: Chrome for Testing and Edge read zeros after the present, Firefox reads it after too
    (`probe-canvas`). And an sRGB texture read with `textureLoad` and written through an sRGB view brings every 8-bit
    value back, RGBA and BGRA, natively on the AMD GPU and WARP and in all three browsers (`probe-roundtrip`), which
    settles the pass onto the window: it is a plain one, and the web cases hold the page's canvas to the read.
  - **Settled while building, and reported** (kama-graphics' ROADMAP_DETAIL § GFX-1 has the whole list): a following
    camera projects at 1 before its first render, three.js's default; a failed request is `Device` (no adapter, the
    device refused) or `Window` (no surface, the adapter cannot draw into the window), reported once, and what the
    window refuses is `Window`, reported once until a frame is shown again, a present mode not offered once until
    another is set; an out-of-date or lost surface is configured again, no misuse; no "ready" query; `presentMode()`
    says what was set; the read's texture is made for each frame read; only a render drives the GPU's request, so a
    compile asked before it waits, `Pending`, for the render that finds the GPU; a suboptimal frame is drawn; the frame
    is acquired only when the output pass will write it, so the window keeps its last frame while that pass compiles;
    the window's format is the first with an 8-bit sRGB view.
  - Red first on two stubs: with no GPU ever coming, the device-refused, before-the-GPU and compile cases failed;
    with the GPU but no window read, every mode offered and no follow, the reads, the size, the target comparison,
    the posted resize, both present-mode cases, the dropped renderer, a windowless renderer's modes and the camera's
    follow failed, and the goldens whose cameras now follow their targets. 446 cases natively, 447 in Firefox and in
    Chrome for Testing, 434 in Edge, each debug and release; every golden unmoved. 23 of 27 mutations caught
    (`.scratch/s40/kg/list1.py`, `list2.py`), two on the web, where the page's canvas holds the pass onto the
    window. The first batch found a gap, closed before the second: no case made the window refuse twice, until one
    posted a window larger than the device allows. The four left: every frame drawn through the read's texture, a
    cost alone, equivalent; a changed present mode not configured, which only frame pacing shows; an out-of-date
    surface not configured again, which nothing on these legs brings about; and a frame not presented, which
    natively nothing reads and on the web the browser presents anyway.
- **2026-11-19, the owner: GFX-1's part 6, step 2's question, (A): a renderer says which GPU it draws with** ("A
  (Recommended)", asked in full in the chat at the forty-first session's start, found while reading the code for
  `examples/cube`). Under `--golden <gpu>` the example holds its window's last frame to that software GPU's golden. A
  renderer made with `make(window:, options:)` requests its adapter itself and kept nothing of it, and `@kama/gpu`'s
  `Device` said nothing of its adapter, so the example could not tell which GPU answered. The tests can, since they
  request their own adapter and read `adapter.info()`: its kind CPU, and "swiftshader" as its architecture exactly where
  the leg names SwiftShader (kama-graphics' `tests/src/open.kama:104-118`). That guard keeps WARP's frame from being held
  to SwiftShader's golden or written as it (its SPEC § Tests). A game needs the same answer for a bug report or a
  settings screen's defaults, and so does kyoten's hello cube at the join.
  - **`renderer.adapterInfo()` hands back an `Optional<AdapterInfo>`,** `@kama/gpu`'s type: vendor, architecture,
    device, description, backend and kind. It is `None` until the renderer's GPU has answered, as `info()` shows the GPU
    arriving, so a program handles the case where there is nothing to read yet.
  - **It reads from the renderer's device, through a new `Device.adapterInfo()` in `@kama/gpu`,** WebGPU's
    `GPUDevice.adapterInfo` (`webgpu.h`'s `wgpuDeviceGetAdapterInfo`). So a renderer made `withDevice` answers at once,
    and a program holding only a device can ask too: one way to ask. It comes forward from `@kama/gpu`'s order as
    `writeTexture` did, a commit of its own, test-first.
  - **The peers** (the pinned sources, `.scratch/s33/part4-sources/`):
    - Bevy 0.20.1's `RenderAdapterInfo`, wgpu's `AdapterInfo`, is a resource every system reads
      (`bevy_render/src/renderer/mod.rs:154-156`, `settings.rs:190-197`), and a program bringing its own device hands
      its info over with it (`RenderCreation::manual(device, queue, adapter_info, adapter, instance)`,
      `settings.rs:231-247`);
    - Godot 4.7.2's `RenderingServer.get_video_adapter_name()`, `_vendor()`, `_type()` (a CPU among its kinds) and
      `_api_version()` (`rendering_server-4.7.2.cpp:3512-3515`, `rendering_device_enums.h:40-42`);
    - Unity's `SystemInfo.graphicsDeviceName`, `graphicsDeviceVendor` and `graphicsDeviceType` (its documentation);
    - three.js r187 has none of its own: its backend keeps the device (`WebGPUBackend.js:296`), and a program reads
      WebGPU's `renderer.backend.device.adapterInfo`.
    wgpu-native v29.0.1.1 exports `wgpuDeviceGetAdapterInfo`, and emdawnwebgpu answers it from the browser's
    `device.adapterInfo` (`library_webgpu.js:1933-1937`).
  - **Set aside:** (B) only a renderer made with a window keeps its adapter's info: `@kama/gpu` unchanged, but a renderer
    on a program's own device answers `None` for good, and a program holding a device cannot ask; (C) no API, the
    example trusting `forceFallbackAdapter` and its leg's naming, a stopgap: WARP and SwiftShader both answer a
    fallback request, so a run naming the wrong one would compare and print a frame from the wrong GPU, which
    `tools/update-goldens.sh`'s agreement check catches for WARP's two legs but not for SwiftShader's one.
  - **Settled while recording it, for the owner to object to:** every `@kama/gpu` device already holds a reference on
    the adapter it came from, an adopted one included, since a surface it configures is checked against what the
    surface offers that adapter (its `src/gpu.kama`, `Device.adapterHandle`). So `Device.adapterInfo()` reads that
    adapter's info, as `Adapter.info()` does: WebGPU's meaning of `GPUDevice.adapterInfo`, the info of the adapter the
    device came from, answered alike on every leg with no new `webgpu.h` call, where Firefox's `device.adapterInfo` was
    not measured. It is an `AdapterInfo`, never `None`, since every device has its adapter.
- **Built, GFX-1's part 6, step 2, `examples/cube`** (the forty-first session, 2026-11-19 and 20; kama-gpu `7ff6ea6`, its
  AGENTS.gpu.md item 17; kama-graphics `60786ed`, its SPEC § The renderer, § The example and § Tests), as the fortieth
  session laid it out and the question above decided: `@kama/gpu`'s `Device.adapterInfo()`; `@kama/graphics`'
  `renderer.adapterInfo()`; `examples/cube`, a lit cube spun in a 640 x 400 window from one source on both legs, its last
  frame read back with `readWindowPixels()`, held under `--golden <gpu>` byte for byte to its golden, its adapter held to
  the GPU named, and on a player's GPU to being drawn; the gate running it natively on the GPU and on WARP and in every
  browser, debug and release, and `tools/update-goldens.sh` writing its goldens among its own legs.
  - **Settled while building, and reported** (kama-graphics' ROADMAP_DETAIL § GFX-1): the cube's goldens are its own
    package's, `examples/cube/goldens/<gpu>.png`, where GFX-1's question 4 above had said `tests/goldens/<example>/`,
    since kama refuses an `assets` folder outside a package ("escapes the project with `..`", `.scratch/s41/probe-assets`);
    the frame is the window's in device pixels, 640 x 400 on WARP natively at this machine's scale of 1 and in Firefox,
    960 x 600 on SwiftShader at Chrome for Testing's 1.5, so a native leg on a display at another scale fails its golden,
    saying both sizes; 60 frames; a hardware frame is held to being drawn alone until FLIP; and a `goldens/README.md`,
    since emscripten's file packager refuses an empty assets folder.
  - **Measured:** natively and in Firefox WARP draws the window's frame to the same bytes, as it draws a target's.
  - Red first: `Device.adapterInfo()`'s four cases on an empty stub; `renderer.adapterInfo()`'s two wanting an adapter on
    a `None` stub; the cube's goldens on its first runs. 344 cases natively in `@kama/gpu`, 315 in Edge, 319 in Firefox
    and Chrome for Testing; 450 in `@kama/graphics` natively, 451 in Firefox and Chrome for Testing, 438 in Edge, each
    debug and release. Mutations: 2 of 2 in `@kama/gpu`, 17 of 18 in `@kama/graphics` (`.scratch/s41/`), the one left a
    hardware frame held to nothing, which no leg draws blank, and which FLIP holds. Planning them found a gap first: a
    comparison passing every frame passed every leg, so the gate runs the cube a frame short, which must fail.
- **2026-11-20, the owner: GFX-1's part 6, step 3's two questions, each (A): FLIP in a package of its own,
  `@kama/imagediff`, and Edge at Chrome for Testing's scale, held to SwiftShader's golden** ("sounds like we can do both
  as you recommend", asked in full in the chat at the forty-first session's end). The questions came from the code and
  the prior art (`.scratch/s41/step3-prior-art.md`, an agent's, its two decisive claims checked against Filament's and
  wgpu's own sources). Step 3 compares a frame drawn on a player's GPU with its leg's software golden, by FLIP's two
  numbers (GFX-1's question 4 above).
  1. **Where FLIP lives: a package of its own, `@kama/imagediff`, on `@kama/image`,** holding FLIP and the byte-for-byte
     golden comparison. This is how Filament keeps `libs/imagediff`, a static library of its own on `libs/image`
     (v1.81.0, `libs/imagediff/CMakeLists.txt:1-25`), which its render tests drive through `tools/diffimg`.
     - The frames FLIP compares on a player's GPU are `examples/cube`'s, and the example is a package of its own. kama
       lets no package read another's files, so the tests' harness, where question 4 had put the port, cannot hold FLIP
       alone. kyoten's hello cube needs the same comparison at the join.
     - Step 2 wrote the byte-for-byte comparison twice (the tests' `golden.kama` and the cube's `check.kama`), and it
       moves to the package too, so both comparisons have one place.
     - NVIDIA's BSD-3-Clause notice reaches only a program that compares images, never one built on `@kama/graphics`
       alone.
     - FLIP is ported to kama, so the web leg compares too. wgpu's `nv-flip` runs natively only (v30.0.2,
       `tests/src/image.rs:256-268`).
     - Set aside: (B) a module of `@kama/image`, as Godot puts a PSNR/RMS metric on its core `Image` (4.7.2,
       `core/io/image.cpp:3914`), where a published codec would carry a test metric and NVIDIA's notice; (C) a public
       module of `@kama/graphics`, which would put a test metric in the renderer's API and its notice in every game.
  2. **Which software golden a hardware leg is held to: Edge runs at Chrome for Testing's device scale of 1.5, and is
     held to SwiftShader's golden, the web's.** Natively on Windows, the GPU's frame is held to WARP's golden, at the
     same 640 x 400.
     - This way every web leg on every operating system can be held to the web's golden, while WARP exists on Windows
       alone.
     - The tests draw into targets of a fixed size, so only a window's frame changes size with the scale.
     - Set aside: (B) Edge at a scale of 1, held to WARP's golden, which uses the same Direct3D 12 path but works on
       Windows only; (C) Chrome for Testing at a scale of 1, so that every web frame is 640 x 400, which would lose the
       web runs' scale that is not 1, the one keeping pixel sizes apart from CSS sizes.
  - **Settled while recording it, for the owner to object to:**
    - the package's name is `@kama/imagediff`, Filament's, in `../kama-imagediff` and `cosmic-canopy/kama-imagediff`;
    - its licence is MIT OR Apache-2.0, as every `@kama` package's, with NVIDIA's notice in its
      `THIRD-PARTY-NOTICES.md`;
    - the port is from FLIP's `main` at `d3ab02a4` (2026-10-13), which is v1.7's C++ with PR #45's mean summed in a
      double. FLIP has no tags;
    - whether the package is first-party is kama's to rule, as it was for `@kama/image`. kama ruled it first-party on
      2026-11-20 (kama `b9d0e2bc`, its `docs/packages.md`), at the owner's request.
- **2026-11-20, the owner: `@kama/imagediff`'s first build, (A) with one change: the interface is general, and the
  build is only what step 3 needs** ("A, and draft the ruling request too. We dont' need a full featured package yet
  just what we need from it now, but the interface should be general yes"). The owner asked whether the package would
  compare many kinds of image. The step 3 recorded above was narrower than that: FLIP on "two 8-bit sRGB images" alone,
  and HDR-FLIP waiting. So the question was asked in full in the chat: (A) a general interface from the first commit,
  with the exact comparison on every format and FLIP whole, standard and HDR, the rest as roadmap rows; (B) every
  metric in step 3; (C) the narrow step as recorded, a stopgap whose interface would change as it widened. Asked next
  how the package is treated as an official kama package, the answer was kama's rule (`docs/packages.md`): a
  first-party package stands alone, so its interface cannot be shaped around one example's frames.
  - **The interface is general from the first commit.** It takes any `@kama/image` `Image`, whatever its pixel format,
    alpha mode or colour space. Its options and results are types that grow without changing a call: an options value,
    as `RendererOptions` is, and a `@nonExhaustive` error kind. An input not built for yet is refused with a typed
    error that names what it lacks, so adding support removes a refusal and changes no program.
  - **The build is what step 3 needs:**
    - the exact comparison, which compares what each image stores;
    - FLIP, standard (LDR), on 8-bit sRGB images;
    - its error map, the mean summed in a double, and the share of pixels above a threshold, the two numbers GFX-1's
      question 4 holds a frame to.
  - **Rows in its roadmap,** each built when a program needs it:
    - HDR-FLIP;
    - FLIP on 16-bit, float, Display P3 and BT.2020 images, and on PQ and HLG HDR images. An image described only by an
      ICC profile waits for colour management;
    - FLIP's other pooled values and its magma error map;
    - a per-channel tolerance with a failing-pixel share (Filament's `imagediff`, Mozilla's reftest `fuzzy`, WPT's
      `fuzzy`);
    - PSNR and RMSE (Godot's `compute_image_metrics`);
    - SSIM, written from its paper, since dssim's code is AGPL;
    - masks, and Filament's shift search;
    - a command-line tool, as Filament's `diffimg` and NVIDIA's `flip`;
    - the first publish, once kama has ruled and its tests are green on every target it claims.
  - **The ruling request is drafted** for the owner to relay to kama (`.scratch/s41/imagediff-ruling-request.md`). It
    covers what the package is, why it stands alone, why it is not std and not `@kama/image`, its shape, and the row
    `docs/packages.md` would gain. The owner relayed it, and kama ruled the package first-party the same day
    (`b9d0e2bc`).
- **2026-11-20, the owner: how the FLIP port is held to NVIDIA's own answers, (A): our own test images with NVIDIA's
  code's maps, and NVIDIA's pair fetched, never committed** ("I think A sounds good to me", asked in full at the
  forty-second session's start). Step 3 had said the port is held to NVIDIA's outputs for FLIP's test images "once the
  images' licence is read". Read at `d3ab02a4`, it settles nothing:
  - `images/reference.png` and `test.png` (4.0 and 5.5 MB) and NVIDIA's map `src/tests/correct_ldrflip_cpp.png`
    (5.9 MB) carry no licence or source of their own. The README's "This work is made available under a BSD 3-Clause
    License" may cover them, but nothing says who made the scene, and NVIDIA's own pip package leaves `images` out
    (`pyproject.toml`'s `sdist.exclude`).
  - NVIDIA's own test holds that pair to two things: the mean, to six decimals, and the map through the magma table,
    which is a row of the package's roadmap. A mean over two megapixels moves little for a fault that touches some
    pixels alone, such as a filter reading the wrong neighbour at the border; a map held per pixel does not.
  - **So:** a script in the package makes our own small test images (edges, gradients, single points, flat areas, sizes
    below a filter's radius), committed. NVIDIA's `FLIP.h` at `d3ab02a4`, compiled here into a small reference program
    run by hand and never by the gate, as `@kama/image`'s libpng reference is, writes each pair's error map, value by
    value, and its mean, committed as the expected values. NVIDIA's own pair is fetched once per machine by a script,
    pinned by SHA-256, into a git-ignored folder, as `@kama/gpu`'s `fetch-dxc.sh` fetches DXC, never committed or
    redistributed, and the gate holds the port to NVIDIA's published mean on it. The tolerance is what the port
    measures against the reference program, recorded, as FLIP's `misc/precision.md` keeps one reference per
    implementation.
  - The owner's OK to build and run NVIDIA's FLIP C++ here came with (A).
  - Set aside: (B) NVIDIA's images committed to the package's tests under the repository's notice, 15 MB on a
    provenance nobody states; (C) our images alone, never held to a number NVIDIA published.
  - **The owner asked three things with the answer, answered in the chat:**
    - *Why a package, when images are compared already?* Only byte for byte, written twice in `@kama/graphics` (the
      tests' `golden.kama` and the cube's `check.kama`), which the package's first part puts in one place, since kama
      lets no package read another's files. kama has no image comparison, and std no image type; cosmic-forge's
      render checks and `@kama/gpu`'s triangle check a few chosen texels within 2 to 8 steps; FFD and the-mallow-man
      compare no frames. FLIP is the only new part.
    - *Why not a CRC?* A CRC says only "the same or not". On a software GPU the byte comparison is that check, and
      also says which pixel differs and by how much, which is what a failing golden needs. On a player's GPU no exact
      check can pass: this machine's GPU and WARP differ at 0.29 % of pixels by one step, and the GPU and SwiftShader
      at 0.42 %, up to 72 steps, almost all on the cube's silhouette (GFX-1's question 4). A golden per GPU model and
      driver is what no peer keeps. A per-channel tolerance (Filament, three.js, Mozilla's reftest) wide enough for 72
      steps on half a percent of pixels also passes a missing highlight; FLIP weighs a difference by how visible it
      is, which is why question 4 chose it.
    - *Is it a problem we have yet?* Yes, narrowly: on the two hardware legs, natively on the GPU and in Edge, the cube
      is held only to being drawn (the window's size, and its centre unlike its corner), so a fault only a real GPU
      shows passes; step 2's mutations proved it ("a hardware frame held to nothing", not caught). kyoten's hello
      cube and every game's screenshot tests run on players' GPUs too. FLIP reaches only a program that compares
      images, never a game's build.
- **Built, GFX-1's part 6, step 3, FLIP** (the forty-second session, 2026-11-20; kama-imagediff `7ebd98b`, `ea40fe1` and
  `0ab9ea5`; kama-graphics `5aef69c`), as the three decisions of 2026-11-20 above laid it out:
  - **`@kama/imagediff` seeded** (`../kama-imagediff`, for `cosmic-canopy/kama-imagediff`), on `@kama/image`, its
    interface general and its build what step 3 needs: its own `AGENTS.imagediff.md`, `SPEC.md`, `ROADMAP.md` (the rows
    this record's decision of 2026-11-20 lists, ids `DIFF-<n>`), NVIDIA's notice in `THIRD-PARTY-NOTICES.md` and in the
    port's header, `tests/` one program, and `tools/test.sh` natively and on wasm under node, debug and release.
  - **DIFF-1, the exact comparison:** `compareExact(reference:, test:)` on any pixel format, never failing, answering in
    order a size, a format, a colour space or an alpha mode that differs, or how many pixels differ, the first in row
    order and both its samples. Samples compare by their bits; a colour space by its primaries and transfer, the gamma
    under a gamma transfer, custom chromaticities and an ICC profile's bytes; alpha modes by their meaning, the same
    picture wherever every alpha is at its maximum. 43 cases, 30 of 30 mutations caught.
  - **DIFF-2, FLIP, LDR, on 8-bit sRGB images:** `compareFlip(reference:, test:, options:)`, a `FlipMap` of every
    pixel's error with its mean summed in a double and the count and share above an error; any other image refused with
    a typed `DiffError` naming what it lacks. FLIP.h's CPU path in float32 in the same order. Held to NVIDIA's own
    answers as decided: a reference program on NVIDIA's `FLIP.h` (fetched pinned, never committed) gives NVIDIA's
    published 0.159693 on NVIDIA's pair, and writes the maps of the package's own twelve test pairs (15 runs, three at
    other viewing conditions). **Natively on Windows the port is FLIP.h value for value** on every run, debug and
    release; on wasm emscripten's `powf` and `expf` move at most 13 values of a pair by at most 2.5e-6 and a mean by at
    most 3.0e-8, so the tests hold 1e-5 a value and 1.2e-7 a mean; NVIDIA's pair, fetched once per machine by
    `tools/fetch-flip.sh`, is held to 0.159693 on every leg. 51 cases, 53 of 54 mutations caught, the one left an image
    of no pixel, which `@kama/image` never makes.
  - **The hardware legs held by it** (kama-graphics): the tests' `golden.kama` and the cube's `check.kama` call
    `compareExact`, keeping their words; `examples/cube --flip-against <gpu>` holds a frame drawn on a player's GPU to
    that software GPU's golden by FLIP; the gate holds the GPU natively against WARP's golden and Edge, at Chrome for
    Testing's scale of 1.5, against SwiftShader's, debug and release, and the cube stopped 30 degrees short must fail
    both limits. 12 of 12 mutations caught, step 2's "hardware frame held to nothing" among them.
  - **The two limits, measured** (GFX-1's question 4), from the cube on this machine's AMD Radeon 880M, the same on every
    run, debug and release: natively against WARP's golden, a mean error of 0.00121 and no error above 0.037; in Edge at
    1.5 against SwiftShader's, a mean of 0.00053 and 6 pixels of 576,000 above 0.1, at most 0.118, on the cube's edges.
    The threshold is 0.1, above every error the GPU's frames hold but those six edge pixels'. Each limit is four times
    the most measured, rounded up: **a mean of 0.005, and a share of 5e-5 above 0.1.** For scale, the cube a degree from
    its golden's turn has a mean of 0.0117 and 2 % of its pixels above 0.1, and fails both. Raising a limit takes a
    written reason, as every budget does.
  - **Settled while building, and reported:**
    - the cube's flag is `--flip-against <gpu>`, never beside `--golden`; a failing hardware frame prints itself as
      `frame-png cube <gpu> <base64>`, which `tools/update-goldens.sh` never writes as a golden; FLIP's magma map waits
      for its row in `@kama/imagediff`;
    - **Edge's tests run at 1.5 too,** so one rule covers every Chromium leg in `@kama/graphics`' `browsers.mjs`;
      `@kama/gpu`'s copy keeps Edge at 1, since its Edge leg holds no golden;
    - the cube's wasm build may grow its memory: FLIP on a 960 x 600 frame needs about 35 MB, past emscripten's 16 MB;
    - `compareExact` compares alpha too, which the cube's own copy did not; every golden was written from the frame's
      four channels, so none moved;
    - in `@kama/imagediff`: an unspecified colour space is refused, never taken for sRGB, so a program reading NVIDIA's
      untagged PNGs says they are sRGB; an `Opaque` image is taken at its word; pixels per degree are above 0 and at
      most 10,000; its tests are not built with `reproducible-float`, and built with it, native and wasm gave the same
      maps;
    - planning the mutations found a gap: a leg whose hardware golden came back empty went back to being held as drawn,
      and passed, so the gate fails a leg that holds the cube to no golden.
- **2026-11-20, the owner: GFX-1's part 6, step 4's three questions, each (A): the ratchet measures the cube as a player
  gets it, the cube enters with what it measures while the gauge shows growth, and the rows the cube built share its
  measurement** ("1. A yes", "2. I think A makes sense... the guage is just a budget we want to identify growth.", "3. I
  don't have a preference here... I will go with your rec.", asked in full in the chat at the forty-second session's
  readying). The questions came from a stand-in measurement on the pin (`.scratch/s42/size/`, web-baseline.md §
  Method, `brotli -q 11`, the release JS run through Closure): `examples/cube` as built is 213.8 KB of code (wasm 192.2,
  JS 21.6); without its harness (`src/check.kama`: PNG decoding, FLIP and the goldens), 160.9 KB; with
  `ENVIRONMENT=web` and emmalloc, the free savings web-and-native.md's question 4 names, 158.7 KB, above the hello
  cube's 150 KB gauge. Of the player's build's 426 KB of raw code, `@kama/graphics` holds 199 KB.
  1. **The ratchet measures the cube as a player gets it.** The gate builds `examples/cube` a second time, release, with
     its harness left out by a build flag, from the same source, and measures that build's wasm plus JS, without the
     page shell or assets, as web-and-native.md's question 4 measures every example. **A flag cannot leave the goldens'
     loader out (kama's KY-63), so the build is measured with it in:** the second asking's question 3, below. What is
     measured is what a game
     ships, at the cost of one more release build in the gate. Set aside: (B) the example as built, 53 KB of it test
     code no player gets, which moves whenever the harness does; (C) two programs, one measured and one held to its
     goldens, where the program checked is not the one measured and the two drift apart.
  2. **The cube enters with what it measures, and the gauge shows growth** ("the gauge is just a budget we want to
     identify growth"). Step 4 records the player's build's measurement as the cube's ratchet, which fails only when the
     cube grows without a written reason, as the owner's rule of 2026-11-11 holds every budget. A row of
     `@kama/graphics`' (GFX-20) looks for what brings the cube under 150 KB, each saving measured and no feature
     dropped. The 150 KB stays the hello cube's gauge, measured at kyoten's join and reported beside its ratchet; as
     every budget, it never holds a slice back (web-and-native.md's question 4 and examples.md's A1 row point here).
     Set aside: (B) shrinking the cube before step 4 closes, which delays the hello cube; (C) raising the gauge now.
  3. **The rows the cube built share its measurement.** **Not all 22 were built, and each row's status is the second
     asking's question 1, below.** FEATURES.md asks each row's budget as the web code the feature
     adds. The cube's 22 rows (the renderer, the scene graph, the camera, the box, the standard material, two lights,
     tone mapping, anti-aliasing and the rest) cannot be measured apart: no cube draws without its core, so none can be
     left out, and `-Oz` inlines them together (`Cube.render` alone is 59 KB, the renderer's draw most of it), so a
     split by function name would be false. Each of those rows records the cube's measurement as theirs in common;
     from the next example on, a feature's budget is what it adds to the first example that uses it, that example
     built with and without it. Step 4 writes the rule into FEATURES.md § How to read a row and its
     `tools/check-features.sh`. Set aside: (B) a split by function name from a build with inlining turned off, whose
     numbers add up to something other than what ships and move whenever the compiler inlines differently.
  - **The owner confirmed the reading of 2 the same day,** asked whether a hello cube above the gauge still counts as
    done: "Yes we should not hold a slice back due to our arbitrary guage.  we likely will increase the guage and
    determine if there is something that can be done to lower and get back into range.  but that is arbitrary." The
    gauge is arbitrary: it is likely raised, and GFX-20 is the finding of whether anything brings the cube back into
    range.
  - The rows' GPU time waits on `@kama/gpu`'s timestamps (GPU-6), as GFX-1's row already said, so step 4's budgets are
    web code alone.
  - **Settled while recording it, for the owner to object to:** GFX-20 sits in `@kama/graphics`' ALONGSIDE, its
    timing the owner's call, since the gauge holds nothing back; the build flag's name, the ratchet's file and its
    words are settled in step 4's build.
- **2026-11-20, the owner: GFX-1's part 6, step 4's second asking, three questions found by reading the code for it,
  each (A): every cube row says what is true, every built feature keeps a golden of its own, and the goldens' loader is
  measured in until kama gives a build a way to leave assets out** (each "A (Recommended)", asked in full in the chat
  at the forty-third session's start, then through one pointer). The first asking's answers, above, took three things
  for granted that the code does not hold.
  1. **Each row says what is true.** Of the 22 rows the first asking's third answer called built by the cube:
     - **13 are built wholly:** the renderer on the web and natively, headless rendering and readback, the scene graph,
       size and pixel ratio, depth precision, quality presets, pipelines compiled off the frame, the perspective camera,
       the standard material, material values without recompiling, node materials, the ambient and the directional
       light;
     - **7 in part:** tone mapping (Blender's AgX, r187's AgX and none; not Neutral, ACES or Reinhard); anti-aliasing
       (both 4x MSAA resolves and none; not TAA, 8x, SMAA or FXAA); the flat core (the packed buffer; nothing an engine
       drives it by yet); render targets (one colour target; not several at once); buffer geometry (index and groups
       inside the box; a program cannot make its own, since its constructor is not public); primitive shapes (the box;
       not the other ten); physical light units (exposure in EV100; lux and candela neither stated nor tested);
     - **2 not at all:** color spaces (sRGB textures decoded when sampled; there are no image textures yet) and depth
       textures (nothing lets a program read depth as a texture);
     - **3 rows outside the 22 were built by GFX-1:** the unlit material, whole; slot overrides (node expressions, not
       the WGSL escape) and exposure (manual, in EV; not automatic), in part.

     A row is `built` when every method and everything it names is built, and `partial` otherwise, ✓ on the built part;
     a row with one method has its cell split into what it names, so a ✓ can sit on the built part ("the box ✓ · the
     other shapes"). A partial row keeps `cube`, the example that first needed it. Color spaces moves to `level`, where
     images come, and depth textures to `shooter`, for soft particles, both `planned`. Every built or partial row whose
     code the cube's player build holds records the cube's measurement in common, as the first asking's third answer
     says; the unlit material, which that build leaves out at link time, reads `with editor` until its first example
     measures it. Set aside: (B) all 22 `built`, which claims what a program cannot use (a sphere, several targets at
     once, an sRGB texture); (C) only the 13 whole rows `built`, which loses what `partial` says and leaves built code
     unmeasured.
  2. **Every built feature keeps a golden of its own.** FEATURES.md's test is "the feature's golden-image test, with a
     golden per method" (area 5, 2026-11-11), and GFX-1's row gives every feature it builds one. Parts 3 and 4 kept the
     rule; parts 1, 2, 5 and 6 held their features by cases (texels exact against float64, counts of compiles and draws)
     and by shared goldens (`boxes`, `readback`, `harness`, the cube's). Of the 23 rows built or in part, 6 had goldens
     under their test's name, 4 passed `check-features.sh` only because the name is a word somewhere in `tests/`
     (`renderer`, `nodes`, `resize`, `presets`), and 13 had nothing (the question as asked said 25 and 15, counting the
     two rows not built; corrected while building, the same day). Step 4 adds about twelve, each a small scene in
     which the feature changes pixels, held byte for byte on WARP and SwiftShader: the scene graph, a render target,
     resize, depth precision at 5 km, the perspective camera, the box with segments, a program's own node material,
     slot overrides, the unlit material, tone mapping's none, light units and exposure. The renderer's row names the
     cube's goldens. The four features that draw nothing of their own (the flat core, presets, pipelines compiled off
     the frame, values without recompiling) are held by named cases, and § How to read a row says so.
     `check-features.sh` holds a built row's test to a golden folder or a named case, never to a word anywhere. Unity's
     and Unreal's graphics test projects keep a scene and a reference image per feature, so a failure names what broke.
     It costs about a session before the join. Set aside: (B) a row's test as whatever holds it today, names no longer
     unique, with no new tests; (C) (B) now, and the goldens as a row of their own before GFX-2.
  3. **The goldens' loader is measured in, and kama's KY-63 asks for a way out.** kama packs a manifest's `assets` into
     every build (its `src/kama.driver.cpp`, where the root manifest's `assets` is always preloaded), and no `--define`
     or `select` value leaves them out: a `select.TARGET` value takes `preloadFiles` but not `assets`, and `std::asset`
     reads only the `assets` record. So the first asking's flag takes the harness's code out and leaves emscripten's
     file packager in. On the pin, KY-63's repro's flagged build has the same 780-byte wasm as a build with no `assets`,
     and 6.8 KB more JS after brotli (8,911 B against 2,072 B). The ratchet measures the flagged build as kama makes it,
     its record saying the loader is in, and is lowered with that reason when kama gives a way out. The gap is kama's;
     the stopgap is the package's. Set aside: (B) a second manifest for the player's build, held equal to the first
     but for `assets` and `@kama/imagediff`, two manifests to keep in step; (C) the loader's bytes subtracted by the
     script.
  - **Settled while asking, for the owner to object to:** `ENVIRONMENT=web` in the cube's manifest, a free saving
    web-and-native.md's question 4 names, since the cube runs only in a browser; emmalloc left to GFX-20, since it
    trades speed for size; a build under its record passes, saying to lower the record, which a script writes, as
    `tools/update-goldens.sh` writes goldens; the player's build runs once in Edge, so the build measured draws.
- **Built, GFX-1's part 6, step 4, and so part 6** (2026-11-20, the forty-third session; kama-graphics `e511387`,
  `2d22905` and `8a11af9`), as both askings laid it out, in three commits each gated on its own tree:
  1. **The ratchet.** `examples/cube --define CUBE_PLAYER`, the player's build, leaves the harness out (the goldens, PNG,
     FLIP and the adapter hold), says `harness: out`, and refuses a run naming a golden before it draws. The gate builds
     it for the web at `--release`, holds its JS to Closure, runs it once in a player's browser, and measures its wasm
     plus JS at brotli quality 11 against `examples/cube/web-size.json`'s last entry for the emcc that built it:
     **169,091 B** (wasm 148,800, JS 20,291) on kama 0.9.978 and emcc 6.0.13, two builds of one tree the same bytes. Above
     the record the gate fails, saying by how much; below it, it passes and says to lower it; only
     `tools/update-web-size.sh "<why>"` writes it, an entry with its reason. Against the stand-in's 158.7 KB: 6.8 KB of
     emscripten's file packager for the goldens (KY-63), 1.9 KB of the example's own argument handling and frame read,
     and no emmalloc (1.8 KB, left to GFX-20); `ENVIRONMENT=web` saves 0.7 KB. 16 crafted cases hold the comparison.
  2. **A golden for each feature GFX-1 built that draws something of its own,** twelve, named as FEATURES.md names their
     tests: `scene-graph`, `camera-perspective`, `depth-precision`, `geometry-primitives`, `render-target`, `nodes`,
     `nodes-override`, `material-unlit`, `light-units`, `exposure`, `tone-mapping-none` and `resize`, each a small scene
     in which the feature changes pixels, each frame looked at enlarged before `tools/update-goldens.sh` wrote it.
  3. **FEATURES.md as built:** 14 rows built and 9 partial, color spaces moved to `level` and depth textures to
     `shooter`, every built or partial row sharing "169.1 KB, the cube's" and the unlit material waiting `with editor`.
     `tools/check-features.sh` holds a built row's test to its golden, an example's goldens or cases named for it, never
     a word somewhere in `tests/`, and its budget to its example's record or `with` its own live example.
  - **Settled while building, and reported, for the owner to object to:**
    - the flag is `CUBE_PLAYER`, and the record `examples/cube/web-size.json` keeps an entry per emcc, since a build's
      bytes are its toolchain's as much as its source's: Closure breaks the JS's lines with the host's line ending, and
      the Mac's emsdk is 7.0.0 where this machine's is 6.0.13;
    - the player's build keeps the frame read under `--frames N` and its as-drawn hold, so the run the gate makes of
      the build it measures holds it to drawing;
    - **the gate's last word on itself:** a run that printed a FAIL line fails, whatever its status said. A mutation
      dropping the ratchet's status got through without it; a passing gate in any package prints none;
    - `resize`'s golden is the window's first frame at its size in device pixels: a posted Resize cannot be one, since
      natively the frame takes the posted size and on the web the canvas keeps its own, so WARP's two legs would differ;
    - `light-units`' scene is a physical one (a 100,000-lux sun at EV100 15), but lux itself stays unstated and unheld,
      so the row marks only exposure in EV100 built;
    - buffer geometry's built part and the four features that draw nothing of their own are held by existing cases
      named for them: `flat-core:`, `presets:`, `pipeline-cache`, `material-values:` and `geometry-buffer:`.
  - 475 cases natively, 476 in Firefox and in Chrome for Testing, 451 in Edge, each debug and release. **Mutations:** the
    ratchet's 24 of 24, the last once the gate's net was added; the goldens' 12 of 12, each caught by its own golden,
    `depth-precision`'s once its nearer slab was drawn first (drawn last, a 24-bit depth gave it the overlap by order);
    and the map's 11 new failure cases, each failing on a mutated map. Next: the join, FIRST-SLICE's step 7.
- **2026-11-27, the owner: step 9's two questions, each (A), question 1's in its production form** ("if your recs are
  the production answer I will go with them", having asked of each "is A the production answer?"; § The questions for
  step 9, asked in full in the chat at the fifty-second session's readying). Each (A) was checked against the peer
  engines before it was taken. Each is their shape, but question 1's, as asked, listed every drawn entity every frame,
  which none of them does, so it is taken in the form they use.
  1. **What Output draws reaches the GPU through a frame-tier render list that the platform draws.** After Output, the
     generated world writes a `RenderFrame`, as it gathers `Requests`. The loop hands it to the platform's `present`,
     the open platforms draw it through `@kama/graphics` on their own window, keeping one library instance per entity
     handle, and each camera's `DrawnView` comes back to the input source. A headless run or a server draws nothing,
     and no game code touches the GPU.
     - **The peers keep the simulation apart from a render-side copy they push into:** Unreal's scene proxies on its
       render thread, Godot's `RenderingServer` under its nodes, Unity's Entities Graphics and Bevy's render world. It
       is also what lets the drawing of frame N overlap the next steps when a measurement asks (question 4's item 10),
       since the platform reads only the list.
     - **The list carries what changed, never the whole scene each frame.** As asked, it held every drawn entity, and
       the platform compared each against its copy, a cost every frame for scenery that never moves. Unreal's
       components push a new transform to their proxies when it changes, Godot's nodes set their instance's when it
       changes, Unity's Entities Graphics uploads the chunks whose change version moved, and Bevy's render world is
       retained since 0.15. So the list holds:
       - what entered, changed and left since the last list, each drawn entity by handle;
       - each entity whose `Transform` changed in the last step, blended at the frame's time, so it is in every list
         until a step leaves it still;
       - the whole scene when the platform asks: its first frame, and a device lost and made again (`@kama/gpu`'s
         GPU-18).

       The world knows what changed by a change version per chunk and column, which the generated world bumps whenever
       it hands a processor that column to write, as Unity's Entities keeps one per chunk
       ([../research/component-models.md](../research/component-models.md)): an integer per column per chunk, and no
       comparison.
     - **It places question 4's item 8:** the extract is the generated world's, as `Requests`' gathering is, and the
       write into the library's buffers is the platform's, since the platform owns the window the renderer borrows.
       Interpolation and the camera-relative position stay in the extract.
     - Where the drawing code sits, in `kyoten::platform` or in a module of its own handed to the open platforms as the
       binder is handed to the loop, is step 9's layout, under the tier rule. What a game sees, the components and
       their defaults, is in `kyoten::world` and the engine's records, as § The questions for step 9 settles.
     - Set aside: (B) the renderer handed by `ref` to the engine's Output processors, which names a GPU type in the
       world's Output and needs an exception to the import rule; (C) no render module, every game writing the same
       glue.
  2. **The platform drives `@kama/graphics`' flat core, through an engine surface designed first,** as the library's
     GFX-21: instances by id, each with a world matrix written straight from the extracted transform (the core keeping
     the previous one for motion vectors, area 3's question 4), a geometry and a material; the changed records uploaded
     together; lights and cameras as data. Godot's `RenderingServer` (instances by RID), Unreal's GPU scene (instance
     records in one buffer, the changed ones uploaded together), Unity's `BatchRendererGroup` under its GPU Resident
     Drawer and Bevy's instance buffers have this shape. It is the library's own decision of 2026-11-11 (area 1's
     question 1), which left only the public surface until an engine first drove it. It is designed, measured and asked
     in kama-graphics before the hello cube draws. Set aside: (B) the public scene graph now, a stopgap.

- **2026-11-27, the owner: step 9's kyoten half, its four questions, each (A)** ("A (Recommended)" to each, asked in
  full in the chat at the fifty-third session's start, then in one dialog; § The questions for step 9's kyoten half).
  1. **The five render components are the frame tier's,** beside `DrawnView`, `Cursor`, `TextEntry` and `PadLock`:
     `Mesh`, `Material`, `Camera`, `Light` and the world component `Environment`. `RenderFrame` carries each as it is,
     with what the extract derives. It supersedes the settled placement in `kyoten::world` (§ The questions for step 9)
     and components question 8's "render" column, since the frame-tier `World` contract names the list and the frame
     tier names no other tier. A game names them `kyoten::frame::Mesh` and so on, as it names `kyoten::frame::Time`.
     Set aside: (B) frame-tier records of their own beside world-tier components, two types a kind.
  2. **Each view places what it draws relative to its own camera.** The list carries each drawn entity's zone and its
     place within that zone, blended at the frame's time, and each view subtracts its camera's zone as it draws. It
     amends 2026-11-07's item 8, where the extract placed everything relative to the camera's zone: a camera crossing a
     zone now rewrites nothing, and split screen keeps its precision in every view. `@kama/graphics`' instance record
     carries a cell for it, which GFX-21 designs. Set aside: (B) item 8 as it was.
  3. **`Transform.place(zone:, position:)` cuts the blend,** as a teleport: the new place is drawn at once, with no
     motion vector. Writing `position` or `rotation` blends, and the engine's rebasing does not cut. `Transform` keeps
     a count of its cuts, which no record sets, and the extract compares the two samples' counts. Set aside: (B) a snap
     past a distance; (C) none yet.
  4. **The default camera and light are engine prefabs, `camera` and `sun`,** which the engine's `app` record lists as
     the prefabs every world starts with. A game patches a prefab field by field, or replaces the list to start with
     its own. `Environment` takes its defaults from an engine record laid over its code default, and two cameras
     drawing one player's view are refused at load, naming both. Set aside: (B) a camera and a light added when none is
     placed; (C) each game placing its own.

  The rest, settled by the decided rules and reported (§ The questions for step 9's kyoten half): `Handle` in the frame
  tier; the drawing in the open platforms, behind `Platform.present`; a change version per column per chunk, bumped on
  a `ref` hand-off and on add, with `Transform`'s history kept at the same hand-off; the clock's fraction handed to the
  extract; the first scene's `zoneSize` held at run time; each component offering only what the library draws; what
  left a world in the list once `Destroy` is built; and each camera's `DrawnView` joining the game's own.

- **2026-11-27, built: step 9's kyoten half, its first two parts** (the fifty-third session), on kyoten's pin,
  `0.9.1033+g03c39cb2`, each gated by `tools/test.sh`.
  1. **The render components in the frame tier, and `Handle` moved there** (kyoten `ff67545`):
     - `kyoten::frame` gains `Mesh { shape }`, `Material { color, metallic, roughness, emissive, emissiveIntensity }`,
       `Camera { player, view, fov, near, far, exposure, toneMapping }`, `Light { color, intensity }`, the world
       component `Environment { ambient, ambientIntensity, background }`, and `Color { r, g, b }`;
     - the frame tier's records: `Mesh` requires `kyoten::world::Transform` and `kyoten::frame::Material`, `Camera` and
       `Light` require `Transform`, and `Environment` is stored `World`, so every world holds one;
     - `kyoten::world::Handle` is `kyoten::frame::Handle`, every import moved, the tool's included;
     - 31 of 31 mutations caught, the records' by their generated-text cases as well as the fixture's build.
  2. **`Transform`'s blend and history, and the change versions** (kyoten `a27f87e`):
     - `kyoten::world::ColumnStamp`: the step a chunk's column was last handed to a processor to write, its change
       version, and for a column that blends the step of the sample before; a second hand-off at one step moves nothing;
     - `Transform` counts its cuts, one each `place`, which no record sets, and blends toward a later sample
       (`blendedTo(to:, at:, zoneSize:)`): position linearly in the later sample's zone, by `offsetTo`, rotation by
       std's `Quat.slerp`, scale linearly; at 1 or past it, and across a cut, the later sample bit for bit;
     - the world tier's records declare `Transform`'s `"blend": "Linear"`. The tool reads `blend`, and refuses it on
       any other component;
     - each generated chunk keeps a stamp a column, and `Transform`'s previous sample beside it, counted in a row's
       bytes and added with each row; each processor taking a component by `ref` stamps that column as each chunk is
       handed to it, `Transform`'s copied to its previous sample first at its first hand-off of a step;
     - 23 of 23 mutations caught.
  - **Settled while building, for the owner to object to:**
    - **A colour is kyoten's own `Color`, sRGB from 0 to 1,** as three.js's `Color.setRGB` and `@kama/graphics'
      `Color.make` take it: the frame tier names no library type, and a value type cannot hold a hex string. A record
      writes `"color": { "r": 0.2 }`, keeping green and blue.
    - **The defaults are the library's where it has them:**
      - a camera's exposure is three.js's exposure of 1 in EV100, −log2(1.2), the library's own default bit for bit;
      - its tone mapping is the library's `BlenderAgX`;
      - a light is white at 1 lux, the library's and three.js's.

      Beside them, the first cut's camera of 60 degrees from 0.1 m to 1 km, and its white material, metallic 0,
      roughness 0.5.
    - **A camera is player 1's by default,** naming no view, since the default makeup has one local player.
    - **A light shines along its entity's −Z,** as Bevy's and Godot's directional lights do, so only its turn matters.
    - **`Material` gains `emissiveIntensity`** beside the first cut's `emissive`, since the library draws it, as glTF's
      `KHR_materials_emissive_strength` does.
    - **`Environment`'s code default adds nothing,** no ambient light and black behind; the default makeup's ambient
      light comes from the engine's record laid over it (question 4).
    - **`Transform` grows from 52 bytes to 56** with its cut count, a `uint32` that wraps.
    - **Every component's column is stamped, not only those drawn,** so any later reader of what changed (a save, the
      network) has it, at 16 bytes a column a chunk.
    - **A game's component may not declare a `blend` yet.** Only the engine's `Transform` blends, and nothing reads a
      game component's samples, so a declared blend would keep them for nothing.
  - **Next, part 3:** `RenderFrame`, `World.extract` at the frame's render time and the generated extract, the clock's
    fraction kept, `Platform.present` on a fake platform, and Output's processors reading `Transform` blended at the
    render time, as frame-phases' rule of 2026-11-04 has it ("Output asks for the component at its render time"). The
    render time is one base step behind the newest settled step plus the fraction, so a 60 Hz writer blends at the
    clock's fraction and a 30 Hz one over its two steps. *(Corrected 2026-12-02, below: one render time a base step
    behind holds a 30 Hz writer still for a step, so each blending column is drawn one of its own writer's periods
    behind, and a component's blend is its own.)*
- **2026-11-27, the owner: `@kama/graphics`' GFX-21, its four questions, each (A)** (the fifty-fourth session, asked in
  full in the chat once measured, research/graphics.md § 11). Questions 1 and 4 were "A (Recommended)" at once. On 2 and
  3 the owner asked back: "Is option 1 the most performant production answer? is that what the Unity and Unreal and
  Bevy do?" and "is A the production answer? can you check if that is what the peers do?" Each was checked at the
  peers' source, and question 2 was asked again in its production form, since the (A) first offered staged the
  peers' answer behind a stopgap. Then each was "A (Recommended)".
  1. **An instance is an owned handle the core hands back,** a resource the engine keeps (kyoten's platform, by entity),
     its slot freed when it is dropped. kama's ownership makes a leaked or doubly freed instance impossible, and a
     handle used on another core is refused. The scene graph's own meshes hold their records this way today
     (`scene.kama`'s internal `Instance`). Godot's RID and Unity's BatchID are the same table, each with an explicit free.
     Set aside: (B) an id with a generation, freed by `release(id:)`, which leaks when the release is forgotten;
     (C) the engine's own key, looked up inside the core at every write.
  2. **A frame's changed records reach the GPU as the peers' compute scatter,** so `@kama/gpu`'s compute (GPU-5) is
     brought forward, before GFX-21's upload is built.
     - **How it works:** the changed records and their slots go up in one write, and a compute pass places each in the
       instance buffer.
     - **The fallback:** above a share of records changed, the whole buffer goes up in one write instead, as Bevy's
       `SPARSE_UPLOAD_THRESHOLD` of 0.15 does ("obtained experimentally"). The share's default is measured here.
     - **Checked at source:**
       - Bevy scatters below its share (`sparse_buffer_vec.rs:97-103`);
       - Unity's Entities Graphics 1.5.0 always scatters: its changed data is written into pooled upload buffers
         (`SparseUploader.cs:723`, `LockBufferForWrite`) and copied by a compute kernel (`:755`);
       - Unreal's scatter-upload classes (`FScatterUploadBuffer`, `FRDGScatterUploadBuffer`, `UnifiedBuffer.h`) are
         named in Epic's API reference, unchecked beyond their names.
     - **Measured here** (10,000 records of 128 bytes): one `writeBuffer` a record costs about 1.8 µs each, 4.0 ms at
       15 % and 27.5 ms with all; the whole buffer 0.2 ms whatever changed. The scatter's gain grows with the scene,
       at 10⁵ and beyond.
     - **The rest of GFX-21 does not wait for it,** since the upload is the core's own.
     - **Set aside:** (B) runs and the whole buffer now, the scatter later, whose first half is a stopgap; (C) always
       the whole buffer, whose cost grows with the scene, not the change; and one write a record, as today.
  3. **Views are data.** The engine makes views, each a camera in its cell, a projection, a target, a rectangle of it
     and an order, a later view drawn over an earlier one as Bevy's `order` has it. Every view of a frame is drawn
     together, each with its own frame block, and each hands back its projection and the size it drew, which kyoten's
     `DrawnView` reads.
     - **Checked at source:**
       - Godot: `camera_create`, `viewport_create`, `viewport_attach_camera`, and `viewport_attach_to_screen` with a
         rectangle (`rendering_server.h:537-583` at `7c97c29`); `RendererViewport::draw_viewports` draws every active
         viewport in a frame (`renderer_viewport.cpp:795`);
       - Bevy's `Camera` at main `5c485c4` (`bevy_camera/src/camera.rs:388-400`): a `viewport` rectangle "within the
         configured `RenderTarget`", an `order`, and `computed`, "the projection matrix and the render target size";
       - Unity: a pipeline's `Render(ScriptableRenderContext context, List<Camera> cameras)`, every camera of the frame
         at once (the script reference).
     - **From docs only:** Unreal's `FSceneViewFamily`, "a set of views into a scene which only have different view
       transforms", and `BeginRenderingViewFamilies`.
     - **Today's shape:** `render(scene:, camera:)` draws one camera a call, each its own walk, upload and submit over
       one frame block, with no rectangle, handing back only counts.
     - **Set aside:** (B) one render call a camera, as today.
  4. **A write that changes nothing marks nothing.** The core compares a written matrix with the one it holds, and
     marks the record only when it differs. Godot's `RendererSceneCull::instance_set_transform` returns when they are
     equal ("Must be checked to avoid worst evil", checked at `renderer_scene_cull.cpp:1024-1025`). kyoten's change
     versions mark every chunk a processor was handed by `ref`, so its list carries what did not move. A compare costs
     nanoseconds, where an upload costs 1.8 µs or more, and an unmoved instance keeps no false motion. Set aside: (B)
     every write marking, as Unity's change versions do.
  - **Settled beside them, for the owner to object to:**
    - **The record:** the world matrix within its cell, the previous frame's matrix (area 3's question 4, for motion
      vectors), the normal matrix, the cell (three `int32`s, question 2 of step 9's kyoten half) and flags, a mirrored
      mesh found at the write rather than each render. That is about 192 bytes, from 112. A write that cuts (kyoten's
      `Transform.place`) sets the previous matrix to the new one, as Godot's `instance_teleport` does.
    - **The draw path:** each instance keeps its draw, its pipeline, its material's group and its geometry's buffers,
      found when its geometry or material changes rather than each render. Today every render copies and compares two
      WGSL strings a mesh, which at 10⁴ takes 12.4 ms with nothing moved. Drawing a geometry and material in common as
      one instanced draw stays in GFX-2, with culling and sorting, unseen by the surface.
    - **The scene graph becomes a client of the same surface,** so `examples/cube` and a program's scene draw as before.
    - **Lights and the environment are data beside the instances,** as views are.
    - **The surface lives in `@kama/graphics`' public module and names no engine.**

- **2026-12-02, the owner: GFX-21's container, the render time, and the blend** (the fifty-sixth session's start,
  asked in full in the chat once the code had been read, kama-graphics `ef70dbf` and kyoten `74b38cf`, and the peers
  checked at source).
  1. **An engine draws into a public `FlatRenderScene`** in `@kama/graphics` ((A), "2 seems pretty good so far").
     - **What it is:** a flat container of instances (each a geometry, a material, a world matrix and a cell), the
       lights and the environment, for drawing alone. Nothing in the simulation reads it. It is never saved, hashed or
       replayed, and the platform rebuilds it from the world whenever the list is whole.
     - **Who holds one:** a three.js `Scene` holds one, so the scene graph is its client and `examples/cube` draws as
       before. kyoten's open platform keeps one, with an `Instance` per entity handle. Each `View` names the
       `FlatRenderScene` it draws, so a HUD's or a minimap's can be its own.
     - **Why it was asked:** the four answers of 2026-11-27 said what an instance and a view are, not what holds the
       instances. The table is internal today, one per `Scene` (`scene.kama:139-256`).
     - **The peers, checked:**
       - Filament's `Scene`: "a flat container of Renderable and Light instances. A Scene doesn't provide a hierarchy
         of Renderable objects, i.e.: it's not a scene-graph". Its `View` names a scene, a camera and a viewport, and
         `Renderer::render(View)` draws it (`filament/include/filament/Scene.h`, `View.h`, `Renderer.h`, main).
       - Godot's `World3D` holds a server scenario (`scene/resources/3d/world_3d.h:50, 76`). An instance joins one by
         `instance_set_scenario`, and a viewport names the one it draws by `viewport_set_scenario`
         (`servers/rendering/rendering_server.h:584, 730-753` at `7c97c29`).
       - Unreal's `FScene` is the "Renderer version of the UWorld. Objects only exist to the renderer once they are
         added to the FScene" (Epic's Graphics Programming Overview).
       - Unity's `BatchRendererGroup` registers meshes and materials for ids (its manual).
       - Bevy's render world is a sub world its extract fills (`bevy_extract/src/sync_world.rs` at `46a01dc`).
     - **The name:** the owner asked for the hierarchy, what it represents and what the peers call it, then weighed
       the names:
       - `RenderWorld`: kyoten's "world" is the simulation, and graphics' is world space;
       - `RenderContainer`;
       - `FlatScene`;
       - `RenderSceneContainer`, which reads as a container of scenes.

       The owner took `FlatRenderScene`: flat, not a tree; render, for drawing alone; and a scene's contents.
     - **Set aside:** (B) `Scene` taking instances directly beside its nodes, so that an engine holds a tree it never
       uses.
  2. **Each blending column is drawn one of its own writer's periods behind** ((A), "3 sounds good from what you
     describe").
     - **How:** a column's blend uses the time since its newest sample over the gap between its two samples. The time
       is the newest settled step plus the clock's fraction.
       - A writer at the base rate blends by the fraction, as part 3's note had it.
       - A writer at 30 Hz on a 60 Hz base glides over its two steps.
       - A column never sampled before, or a row just added, draws as it is.
     - **What it corrects:** part 3's note above ("one base step behind the newest settled step plus the fraction").
       With one render time a step behind, the blend reaches its newest sample and holds there
       (`transform.kama:72-81`), so a 30 Hz writer stood for a step, jumped half its stride, then glided. (A) is
       frame-phases' rule of 2026-11-04, "Interpolation renders up to one writer period behind", as built.
     - **The owner asked "is this pretty standard? do the other engines work this way?"** With one rate it is exactly
       theirs:
       - Unity's interpolation uses "the pose of the Rigidbody from the previous two physics updates" and "has a time
         lag of one physics update" (Unity 6.6 manual, "Apply interpolation to a Rigidbody");
       - Godot's physics interpolation draws by the fraction since the last tick, at its one tick rate (its "Physics
         Interpolation" introduction).

       Where one thing updates slower than the rest:
       - Unreal's actors with a minimum tick interval step;
       - its animation update-rate optimization offers "interpolation of animation" for the frames it skips (Epic's
         Animation Optimization page);
       - network interpolation puts every remote entity on one delay (Unity Netcode for Entities' one interpolation
         timeline), which is (B).
     - **The owner's note:** most games will run everything in Update at one tick, where (A) is the peers' lag of one
       update. Which subsystem runs at which rate (network input, human input…) stays each game's choice
       (frame-phases § Decided, question 2).
     - **What it costs:** things written at different rates draw at different lags, about 8, 17 and 50 ms at 120, 60
       and 20 Hz. So what must stay together on screen is written at one rate.
     - **Set aside:**
       - (B) one render time, the slowest blending writer's period behind, which puts the whole scene 50 ms back for
         one 20 Hz writer;
       - (C) the note's one base step, smooth only at the base rate.
  3. **A component's blend is its own** ((A), "this sounds good from what I understand"; the owner: interpolation is
     "something the game can customize as well and isn't necessarily hard coded to linear").
     - **How:** a component that blends implements a blend contract, `blendedTo(to:, at:)`, which `Transform`'s
       already fits. The engine hands it its two samples and how far between them, from 0 to 1.
     - **A game's own blend:** a game's component may then declare `"blend": "Custom"`, the record's third value
       (components § Decided: `Snap`, `Linear` or `Custom`), with its own curve.
     - **Where it is built:** in step 9's part 3, its second commit, where Output first reads blended values. That
       lifts the refusal a game's blend met until then (`schedule.kama:467-473`). `Transform` keeps its linear position
       and slerp.
     - **The peers, checked:**
       - Unity's `RigidbodyInterpolation`, per body: `None`, `Interpolate` or `Extrapolate`, which "will predict the
         position of the rigidbody based on the current velocity";
       - Godot's `physics_interpolation_mode`, per node: inherit, on or off, with `reset_physics_interpolation()`
         (`scene/main/node.h:99-102, 763-767` at `7c97c29`);
       - `bevy_transform_interpolation` (`59a46cc`): interpolation or extrapolation, "optional Hermite interpolation …
         that considers velocity", per-entity and per-property opt-outs, and "custom easing backends".
     - **`Transform`'s per-entity modes,** off, extrapolation and Hermite, need a velocity, which physics brings. They
       are KYR-79, with KYR-17.
     - **Set aside:** (B) a per-entity switch, on and off, now as well; (C) all of it after the FPS demo.

- **2026-12-02, built: step 9's kyoten half, its third part, the extract** (the fifty-sixth session), on kyoten's pin,
  `0.9.1045+g9a5ac562`, each commit gated by `tools/test.sh`.
  1. **The render list, the extract at the frame's time and the platform's `present`** (kyoten `e0206ae`):
     - `kyoten::frame` gains `FrameTime` (the newest settled step and the clock's fraction), `RenderFrame` and its entries
       `DrawnMesh`, `DrawnCamera` and `DrawnLight`, each by its entity's `Handle`, placed by a `Pose` (its zone, its
       place in it and its turn) with a mesh's scale, and `Pose.of`;
     - `ColumnStamp.blendAt(at:)`: how far between its two samples a column is drawn at the frame's time, the time since
       its newest over the gap between its two, so each column is drawn one of its own writer's periods behind (§ Decided,
       2026-12-02, question 2);
     - the `World` contract's `extract(into:, at:)`, which the generated world implements, and the `Platform`
       contract's `present(list:, views:)`, which answers whether the next list must be whole;
     - the loop keeps the clock's fraction, extracts at the frame's time after Output, hands the list to the platform,
       and joins each camera's view it drew to the world's own before they go to the input source;
     - the first scene's own record read at load for its zone size, which the generated world is made with;
     - the generated world's `extract`, a stamp beside each world component, and each chunk's rows as of the last list;
     - the tool's `drawn` fixture: cubes moved at 60 and 30 Hz, a teleport, a mesh and a material written, a camera, a
       light, the environment and a cube crossing into the next zone, each list held to values worked by hand.
  2. **Output reads each blending component as it is drawn** (kyoten `c39768a`; frame-phases § Decided, 2026-11-04,
     "Output asks for the component at its render time"):
     - `kyoten::frame::Blendable`, the blend contract `Transform` implements, and `blended`, which the generated world
       calls; `"blend": "Custom"` for a game's component, its own curve (§ Decided, 2026-12-02, question 3);
     - the `World` contract's `output` handed the frame's time, and each Output processor reading a blending component
       by `const ref` handed it blended there;
     - `Linear` declared on a game's component, and a blend on a world component or Output's own state, refused, each
       saying why;
     - spin's Output turns are its last two blended, half a step past the newest by hand and at the run's last
       fraction through `run`, still bit for bit; the `drawn` fixture's shine eases in by its own curve.
  - **Settled while building, for the owner to object to:**
    - **The list carries a `Pose`, a scale and the cut count,** since the frame tier names no world type: a teleport
      reaches the platform as a cut count it compares with the one it last drew, so a `place` in an earlier step of a
      frame that owed several is not lost.
    - **A chunk's rows are listed** when the list is whole, when a column they show was handed out since the last list,
      or while their `Transform` was still blending at the last list; else only the rows that entered since, each marked
      `entered`. A column with no sample before is drawn as it is, for one writer period.
    - **A row's entry is seen by its chunk's row count, not a stamp:** the generated `add` has no step, and the loader
      adds at step −1, which a stamp reads as "never". This is how rendering's "bumped when a row is added" is built;
      `Destroy` brings what left.
    - **The scene record's zone size is laid over by layer** and refused below a metre, the other fields read and not
      yet acted on, as before.
    - **The open platforms' `present` asks no whole list:** it draws nothing and keeps nothing until step 9's drawing
      part, so there is nothing to rebuild. The plan said it would ask a whole list until it had a renderer.
    - **The camera's view the platform drew wins** over a game's own `DrawnView` naming the same player's view, since it
      is what was drawn; one naming no player of the world's, or no view, is dropped.
    - **The blend contract takes the zone size too,** which `Transform` needs to blend across zones, so its signature is
      `blendedTo(to:, at:, zoneSize:)`, as `Transform` already had it.
    - **Output and the extract each blend what they read,** row by row, not once a frame into a column of its own,
      which would grow every blending row and shrink chunks; a measured scene decides otherwise.
    - **The generated calls name the blend's type,** `blended::<Transform>(…)`: kama did not infer it from a chunk
      column's element in the generated files (0.9.1045), and a small program with the same shapes did infer it, so
      it is not yet a gap with a repro.
    - **The player's own view is not yet built as decided:** a camera moved in Update is drawn one writer period behind,
      where camera look takes the newest input every frame (frame-phases § Decided, question 2). The first-person
      controller (KYR-11) applies look in Output.
  - **Mutations:** 44 of 44 caught for the first commit, 9 of 9 for the second. Before the first batch the plan found
    gaps the tests could not see, each now a case: a scene record the reader refuses, the platform's views kept from one
    frame to the next, the open platforms' answer, and a world ignoring its zone size (the `drawn` fixture's crossing
    cube). Two guards nothing could reach were removed from `blendAt`, and one from the extract.

- **2026-12-03, built: `@kama/graphics`' GFX-21, its first part, an engine's instances in a flat scene** (the
  fifty-seventh session; kama-graphics `1c0ec87` and `900c08a`, its SPEC § The flat scene), on kyoten's pin,
  `0.9.1045+g9a5ac562`, each commit gated by the package's `tools/test.sh` on every leg.
  1. **`FlatRenderScene`, `Instance` and `Cell`, the record of 192 bytes** (kama-graphics `1c0ec87`):
     - `new FlatRenderScene.make(cellSize:)`, the internal table made public. `Scene.flat()` hands out a scene's own, its
       cells 64 wide, so an engine's instances draw beside the tree's meshes, which are placed through the calls an
       `Instance` makes;
     - `Instance.make(scene:, geometry:, material:)`, the owned handle (2026-11-27, question 1): `place(world:, cell:)`,
       `teleport()`, `setGeometry`, `setMaterial` and `setWhileCompiling`, and their readers, `previousWorld()` among
       them;
     - the record: the world matrix within its cell, the previous frame's, the normal matrix, the cell and the flags,
       the mirrored flag found at the write;
     - `place` compares bit for bit and marks nothing when equal (question 4). `RenderInfo.records` counts what a render
       uploaded;
     - the previous matrix kept as Godot's forward renderer keeps it, read at source at master
       (`GeometryInstanceForwardClustered::set_transform`, `reset_motion_vectors` and `_fill_render_list`, and
       `RendererSceneCull::instance_set_transform` and `instance_teleport`). The first move of a frame keeps the matrix
       it moved from, and the frame after a stop settles it to the world with one upload more. `teleport()` sets it at
       once, and an instance not yet drawn shows no motion;
     - world space in a shader relative to the camera's cell. The frame block grows to 112 bytes, with the camera's cell
       (the origin's until part 2's views) and the cell size. `modelWorldMatrix()` and the new
       `modelPreviousWorldMatrix()` read a record moved by its cell's offset from the camera's;
     - every golden and `examples/cube` unchanged byte for byte. The cube's player build grew 2,687 B of wasm, to
       175,649 B, its record raised with that reason.
  2. **Each instance keeps its draw** (kama-graphics `900c08a`; 2026-11-27, settled beside the four questions):
     - a renderer keeps, for each flat scene it draws, each record's pipeline entry with what it was found for: the
       record's draw version (a new instance in it, another material, its mirror), its material's graph version and the
       samples a texel;
     - so a render that changes nothing copies no WGSL and compares none;
     - the cube grew 1,101 B more, to 176,750 B.

     Measured at 10,000 meshes with kama quiet, two rounds in release (research/graphics.md § 11), `render()` with nothing
     moved:

     | build | round 1 | round 2 |
     |---|---|---|
     | before | 12.0 ms | 13.3 ms |
     | after the first commit | 12.2 ms | 13.0 ms |
     | after the second | 11.7 ms | 12.5 ms |

     **The lookup was not most of the 12 ms,** as the fifty-fourth session's reading had it: keeping the draw saves 0.3
     to 0.8 ms. The rest is the draws, which batching (GFX-2) and render bundles (`@kama/gpu`'s GPU-7) address. With
     every mesh moved it is 29.0 and 29.8 ms before, and about 33 ms after: the larger record and its compare, whose
     upload is part 4's scatter.
  - **Settled while building, for the owner to object to:**
    - **`Cell` is a type of its own, not a stopgap** (the owner asked, 2026-12-03, whether it is one, whether std::math
      should have integer vectors, whether generics could do it, and whether kama plans it):
      - a cell means one thing, as kyoten's `ZoneCoord` does, and Bevy's `big_space` keeps its own `CellCoord` though
        `IVec3` is in its dependencies (`src/grid/cell.rs`, main);
      - only its three hand-written fields are owed to the gap: std::math's integer vectors are KY-40, in kama's KR-343
        (UNSCOPED, "scheduled, design first");
      - kama's generic form is bound by `Real<T>`, which leaves integers out, unless a bound both satisfy is chosen (the
        prelude's `Arithmetic<T>` covers the operators, not `length()`);
      - when kama has one, `Cell` may hold it inside.
    - **The frame block grew in this part,** so the 27 hand-written WGSL expectations moved once, not again in part 2.
    - **`modelPreviousWorldMatrix()` is public:** a test holds the record's previous matrix through it, and motion
      vectors (GFX-4) read it.
    - **The general form reads the record's mirrored flag,** where it took WGSL's `determinant`, so the two can never
      disagree. A program's function may now be named `determinant`, and `objectShift`, `objectWorld` and
      `objectPrevious` are names the compiler writes.
    - **A cell size a view cannot draw is refused with part 2, not here,** as the plan had it. A renderer draws only a
      `Scene`, whose flat scene's size is the library's, so the refusal could not be reached, and an unreachable guard is
      removed rather than kept.
    - **The writers are `setGeometry`, `setMaterial` and `setWhileCompiling`,** as `@kama/gpu`'s pass setters are named.
      An instance's data lives in its scene, so no `ref` into it can be handed out.
    - **An instance is drawn from the render after it is made,** at the identity until placed, as Godot's.
    - **A frame is one upload of a scene's records,** one render of it. A scene rendered twice in one program frame
      settles after the first; part 2's views draw every view of a frame in one render.
    - **A renderer's kept draws are its own, per flat scene, the scene held weakly,** so two renderers drawing one
      scene keep theirs apart and a dropped scene is let go.
    - **A material is told from another by the address of the compiled state it hands out by `ref`:** kama does not call
      `Shared`'s own `deref()` on a `Shared` of a contract, filed as KY-71.
  - **Mutations:** 39 of 39 caught for the first commit, 8 of 8 for the second.
    - **One was caught only after a case was added:** `teleport()` that did not mark its record was masked by the
      `place` the same frame, so a case now teleports a frame after the move.
    - **The mutation plan found two gaps before any run,** each now a case: an instance made and never placed, whose
      record must still go up; and a dropped instance's record taken again with another material.
    - **Two change nothing a render draws:** the entry never kept, and dropped scenes never let go. The measurement
      holds the first; the second is a leak no case can see.

- **2026-12-03, the owner: GFX-21's part 2, views as data, its three questions** (asked in full in the chat at the
  fifty-seventh session's end, the peers' view surfaces read from source; kama-graphics' ROADMAP_DETAIL § GFX-21).
  1. **A view's rectangle is fractions of its target, from its bottom-left corner, y up** ("I do like being pixel
     agnostic so we support high DPI and such easily"; then "B, bottom left"). A resize or a display's scale then changes nothing, and each view hands back the pixel
     size it drew. Set aside: (C) pixels, as three.js's `setViewport` (logical) and Bevy's `Viewport` (physical), which a
     program recomputes on every resize.
     - **The corner, (B), bottom-left:** the owner asked why top-left was first recommended, leaning to bottom-left for
       a positive y. Answered: top-left matches the GPU's own viewport, framebuffer and texture coordinates, the window's pointer
       (logical pixels from its top-left), three.js, Bevy and readback's top row first; bottom-left, y up, matches clip
       space (WebGPU's y is up), the world, Unity's `Camera.rect`, Filament's `Viewport`, and everything kyoten exposes:
       `DrawnView` already runs from the bottom-left, y up, and kyoten's platform flips the pointer to y up at its
       boundary (`engine/src/platform/open.kama`). With fractions the conversion is one line inside the library either
       way, so the recommendation became bottom-left, y up, which the owner took: kyoten copies the rectangle into
       `DrawnView` as it is, and only a program picking from the raw window pointer flips y once. Set aside: (A)
       top-left, y down.
  2. **Where views overlap, (A):** each view clears its own depth always, and its colour by its own setting: the
     renderer's clear colour by default, a colour of its own, or none, keeping what an earlier view drew; it then draws
     over it, opaque. Unity's `clearFlags` and Godot's clear mode for each viewport are of this kind, and Bevy sets a
     clear for each camera. **Layering with transparency is screen layers'** (the owner: "The layering happens with
     screen layers"), as REFERENCE's screen layer and `@kama/graphics`' GFX-4 HUD have it. Set aside: (B) the renderer
     clearing the target once, as Filament's `ClearOptions`, so no view has a background of its own.
  3. **GFX-21's parts 4 and 5 follow the hello cube, (A)** ("A sounds fine"): parts 2 and 3, then step 9's drawing part
     and its default prefabs, so the hello cube draws, then the scatter and the numbers at 10⁴ before the level (A2),
     whose instances they serve. Nothing is dropped; the cube's one mesh needs neither (the owner's FPS demo first,
     2026-12-02). Set aside: (B) all five parts first.

- **2026-12-03, the owner: GFX-21's part 2, its fourth question, (A): a view over part of its target draws into
  textures of its own, sized to its rectangle** (asked in full in the chat at the fifty-eighth session's start, after
  reading the renderer and the peers at source). The answer: "I believe A is what I typically see. Everything renders
  to it's own 'target' (render to texture, etc.) and then if there is a need to optimize and blend them into a single
  texture or something that would be a post process I believe?"
  - **Why it was a question.** WebGPU's load-op clear covers a whole texture, never a rectangle, and today a render
    draws into its target's own full-size textures. A view drawn into part of its target, such as a minimap in a
    corner, needs textures whose clears touch only what it owns, since each view clears its own depth (question 2).
  - **What the peers do, read at source.** None of the five clears with a scissored quad. They split two ways:
    - **Filament, Godot and Unity URP give each view its own textures, sized to its rectangle (A):**
      - Filament sizes a view's buffers from its viewport (`svp`, `filament/src/details/Renderer.cpp` at `91f3ea0`).
        A `TRANSLUCENT` view clears its own buffer to transparent (`RendererUtils.cpp`) and is blended over the target
        with ONE and ONE_MINUS_SRC_ALPHA (`PostProcessManager.cpp`);
      - Godot gives each viewport its own buffers at its size (`_viewport_set_size`,
        `servers/rendering/renderer_viewport.cpp` at `52535d7`);
      - URP sizes each camera's textures as `scaledWidth = camera.pixelWidth * renderScale`
        (`UniversalRenderPipeline.cs` at `09e812d`), and leaves the backbuffer uncleared so the other cameras'
        rectangles survive.
    - **Bevy and three.js share the target's full-size textures, view after view (B):**
      - Bevy's main textures are shared by target, format and MSAA (`MainTextureKey`), and its depth by target
        (`core_3d/mod.rs` at `46a01dc`);
      - each Bevy camera clears them whole, and only its output pass is scissored to the viewport. The second camera
        on a target blends with `ALPHA_BLENDING` (`upscaling/mod.rs`);
      - three.js keeps one full-size framebuffer target for each output (`Renderer.js` at `0e50319`).
    - **Unreal's split screen renders a family's views into rectangles of shared scene textures,** going by Epic's
      documentation; its source was not read.
  - **Why (A).** A view's passes touch only its own texels, which a tiled GPU (Quest 3, phones) needs, since WebGPU has
    no render area and a pass loads and stores its whole attachment.
    - **Memory:** split screen's two halves take turns with one half-size set, about 58 MB at 1920×1080 with 4× MSAA,
      against 116 MB for a full-size set. A minimap in a quarter-by-quarter corner costs about 7.3 MB more.
    - **`ViewClear::None` composites exactly,** Filament's way: the view's own scene is cleared to transparent, and its
      output pass blends premultiplied over what is there, so what lies beneath keeps its own camera's tone mapping.
      Under (B), `None` would load the earlier view's HDR, which `Msaa4` discards after its resolve (Bevy's
      `msaa_writeback` copies it back first), and the minimap's camera would tone map it again.
    - **A view over its whole target is unchanged:** it draws into the target's own textures, as Filament's fast path
      draws straight in, so every golden stays byte for byte, the hello cube's one view among them.
  - **The owner's "a post process?": yes.** The step that puts a view into the window or a target is the output pass,
    already a post process. It tone maps the view's own scene into the view's rectangle, replacing what is there, and
    blends only under `ViewClear::None`. Layering with transparency stays with screen layers (question 2).
  - **Set aside: (B),** the target's full-size textures shared view after view, as Bevy and three.js do.

- **2026-12-03, built: `@kama/graphics`' GFX-21, its second part, views as data** (the fifty-eighth session; kama-graphics
  `16badc5` and `615694e`, its SPEC § Views), on kyoten's pin, `0.9.1045+g9a5ac562`. Each commit was gated by the
  package's `tools/test.sh` on every leg.
  1. **Views over whole targets** (kama-graphics `16badc5`):
     - `View`, held through `Shared` (`new View.make(scene:, fovRad:, near:, far:)`, `withInfiniteFar`), a view of a
       `FlatRenderScene`. Its camera is data: `place(world:, cell:)`, as an `Instance` is placed, with
       `PerspectiveCamera`'s projection and look as property pairs. It has its `target`, its `order` and its `clear`, a
       `ViewClear` (`Renderer` or `Custom(color:, alpha:)`);
     - `drawn()`, a `ViewDrawn`: its size in pixels and its projection, its aspect resolved, at the last render, which
       kyoten's `DrawnView` inverts. It reads 0 by 0 when the view drew nothing;
     - `renderer.renderViews(views:)` draws a frame's views in one render, in ascending order, ties in the list's
       order. Each flat scene's records and lights go up once, so a frame stays one upload, and each view has a frame
       block of its own, its `cameraCell` filled. `compileViews(views:)` is its compile;
     - `render(scene:, camera:)` and `compile(scene:, camera:)` are one view of the scene's flat scene, so every
       golden and the cube are unchanged byte for byte;
     - a flat scene holds its lights, so a view of a `Scene`'s flat scene is lit by them;
     - part 1's deferred refusal is in: a cell size that is not a finite number above 0 is refused once, as the new
       `GraphicsErrorKind::View`;
     - the cube's player build grew 3,925 B, to 180,675 B, its record raised with that reason.
  2. **Rectangles** (kama-graphics `615694e`):
     - `ViewRect`, `at` and `span`, in fractions from the bottom-left corner, y up (question 1). Each edge is rounded
       on its own and clamped to the target, so the halves of 63 pixels are 32 and 31 wide and meet exactly;
     - a view over part of its target draws into textures of its own, sized to its rectangle (question 4). The
       renderer keeps them by size and samples a texel, and lets a set go after three renders unused, as Bevy's
       `TextureCache` does. Its output pass writes the rectangle under a scissor, reading the scene at the rectangle's
       corner;
     - `ViewClear::None` blends premultiplied over what is there, as Filament's `TRANSLUCENT` view does. A float
       target takes a view's scene onto its rectangle as it is;
     - what no view of a render covers is the renderer's clear colour;
     - a rectangle with a number that is not finite, or a span not above 0, is refused once until it changes;
     - the cube grew 2,642 B more, to 183,317 B.
  - **Settled while building, for the owner to object to:**
    - **A view is an object kept from frame to frame, held through `Shared`,** as Filament's `View`, Godot's viewport,
      Bevy's camera entity and Unity's `Camera` are, so the state TAA and motion vectors will keep for a view (GFX-4)
      has somewhere to live. What it drew comes back on it, `drawn()`, rather than in a list the render returns.
    - **The calls are `renderViews(views:)` and `compileViews(views:)`,** not `render(views:)`: kama has no
      overloading, and `render(scene:, camera:)` keeps its name.
    - **The camera as data is `PerspectiveCamera`'s settings on the view,** with `place(world:, cell:)` for its pose.
      An orthographic projection joins both with GFX-7.
    - **`ViewClear`'s cases are `Renderer`, `Custom` and `None`,** Bevy's `ClearColorConfig` cases, its `Default`
      named `Renderer` for whose colour it is.
    - **What no view of a render covers is the renderer's clear colour, as `clear(target:)` writes it,** filled by
      the first pass into a target or the window's frame that render, as Bevy's first camera clears its output. A
      window frame acquired for views that draw no pixel is filled too, since its contents are undefined after
      acquire. A target is not kept across renders: a frame's views go in one render.
    - **A rectangle that rounds to no pixel draws nothing and reports nothing,** as a minimised window does. One
      partly off its target is clamped and drawn in what remains, its aspect following what remains.
    - **The output pass sets no viewport:** one full-screen triangle under a scissor, each texel read by its own place
      less the rectangle's corner. A mutation showed the viewport changed nothing beside the scissor, so it came out.
    - **Under `None`, an 8-bit target's colour is clamped before the blend,** since the format would clamp the scaled
      colour, not the mapped one. An over-exposed box's edges then lie on the line to its clamped colour.
    - **A float target is drawn through no curve,** whatever the view's tone mapping. A view over the whole of one with
      a clear of its own draws into it directly; any other is passed onto its rectangle.
    - **The lights moved into the flat scene now,** inside the library, so a view of a `Scene`'s flat scene is lit.
      An engine's own lights in a flat scene are part 3's API.
    - **A `Scene` drawn in several views waits for GFX-6** ("several views at once" is already in its row), since its
      walk must run once for every view. It is off the FPS path.
    - **`info()` sums a render's views:** `objects` counts each flat scene once, and `records` sums each one's upload.
  - **Mutations:** 34 of 34 caught for the first commit; for the second, 34 of 38 caught, 2 removed with their code and
    2 equivalent.
    - Six were caught only after a case was sharpened:
      - a camera's aspect not copied into its view: no case drew through a camera with an aspect of its own;
      - the scale left in a view's matrix: a uniform scale cannot show it, since the perspective divide undoes it, so
        the case scales x alone. `PerspectiveCamera` had the same gap;
      - the scissor set to the whole target, once the viewport was gone;
      - a float target's rectangle drawn through the view's curve: every float view in the cases had `None`;
      - a refused rectangle never reset, and refusals compared without `at`: each needed an invalid rectangle that
        comes back, or that moves with the same span.
    - **The two removed:** a guard in the pixel area that could not be reached, and the redundant viewport.
    - **The two equivalent:** a whole-target view drawn into pooled textures (the same pixels, at more memory and one
      copy), and the pool never letting go, a leak no case can see.
    - **Planning the mutations found eight gaps before any run,** each now a case:
      - an infinite or NaN cell size;
      - records summed over two flat scenes;
      - a deferred `compileViews` masked by the scene's own compile;
      - a rectangle past the top-right corner;
      - an over-exposed box under `None`;
      - a pooled size reused after the samples a texel change;
      - a float target wholly covered by a view under `None`;
      - a window frame no view writes.

- **2026-12-03, the owner: GFX-21's part 3, lights and the environment as data, its three questions, each (A)** (asked
  in full in the chat at the fifty-ninth session's start, the peers read at source: Filament `91f3ea0f`, Godot
  `5ba7e0ac`, Bevy `46a01dcb` and three.js `0e503199`, the key lines fetched again by curl; Unity from its docs; Unreal
  unread, its docs refusing a fetch). The owner asked back on each before answering, and each answer below is recorded
  with it.
  1. **A light in a flat scene is one owned handle, `LightInstance`, whose `LightKind` cases carry each kind's own
     settings:** `Directional` now, a point light's range and a spot light's cone as cases of their own with GFX-4.
     Colour, intensity and placement are one set of calls for every kind, and the kind may change after it is made, as
     kyoten's `Light` names its `kind` (the first cut, 2026-11-07).
     - **What the peers do, at source:** Filament has one light type, its kind fixed at `Builder(Type)`, with setters
       some kinds ignore (`setFalloff`, "ignored for directional", `LightManager.h`); Godot one RID made by a create call
       a kind (`directional_light_create`, `omni_light_create`, `spot_light_create`, `rendering_server.h:312-314`) and
       one `light_set_param` some kinds ignore (`:318`); Unity, from its docs, one `Light` whose `type` may be set, its
       `range` one that "does not apply to directional lights"; Bevy a component a kind; three.js a class a kind.
     - **The owner asked "is that the production grade solution?"** Answered yes, with no stopgap in it: the handle owns
       its slot, so a light is neither leaked nor freed twice; a kind's settings live in its own case, so a cone on a
       directional light cannot be written, where under Filament, Godot and Unity it compiles and does nothing; GFX-4's
       kinds are new cases, so its shape does not change; and kyoten's one `Light` maps to one handle. Filament and Godot
       fix the kind when a light is made; it may change here, as Unity's may, since kyoten's component can.
     - **Set aside:** (B) a handle a kind, `DirectionalLightInstance` now and a point and a spot light's later, as Bevy
       and three.js have it, as safe but with the shared calls repeated on each type and a kind changed by dropping one
       and making another; and one handle with setters some kinds ignore, as Filament, Godot and Unity have it.
  2. **A light is placed as an `Instance` and a `View` are, `place(world:, cell:)`, and shines along its −Z.** The
     library reads its direction from the matrix, its Z column normalized, so a scale changes nothing; point and spot
     lights take their position and its cell from the same call, so a lamp far from the origin keeps its precision.
     - **What the peers do, at source:** Godot reads the instance's transform, `basis.xform(Vector3(0, 0, 1))
       .normalized()` towards a directional light (`renderer_rd/storage_rd/light_storage.cpp:764`), and −Z along a spot
       light (`:1087`); Bevy `dir_to_light: light.transform.back()` (`bevy_pbr/src/render/light.rs:1817`), its light
       shining "along the forward direction of the entity's transform … the negative-Z axis"
       (`bevy_light/src/directional_light.rs`); Filament takes a direction, then multiplies it by the entity's world
       transform for normals (`filament/src/details/Scene.cpp:353`); three.js aims from its position at a target.
     - **The owner asked "Is that the general consensus among existing engines? is that production grade?"** Answered
       yes to both: every engine that places a light reads its direction from its transform (Godot and Bevy at source,
       Filament through its world transform, Unity's spot cone along its forward Z from its docs, Unreal's +X forward
       from general knowledge, unchecked). three.js's target is a scene graph's convenience, which the library's own
       `DirectionalLight` keeps. One call places every kind, so nothing changes when point and spot lights come.
     - **Set aside:** (B) a direction handed in, `setDirection(towards:)`, and a position later, the platform turning
       each rotation into a vector itself.
  3. **What is behind everything is the flat scene's, with its ambient light:** a `FlatRenderScene` holds its
     environment, an ambient light and a background, none by default, a colour now. Every view of it draws its
     background by default, and the renderer's clear colour where the scene has none, as three.js's `Background.js`
     does ("no background settings, use clear color configuration from the renderer"); a view may still clear to a
     colour of its own or keep what is there, an opt-out for that view.
     - **What the peers do, at source:** Filament keeps a `Skybox` on its `Scene` ("drawn last and covers all pixels not
       touched by geometry", `Scene.h:72`), and its indirect light there too; Godot keeps an `Environment` on its
       scenario, a camera's own winning (`renderer_scene_cull.cpp:3752-3761`), whose `ENV_BG_CLEAR_COLOR` takes the
       default clear colour (`render_forward_clustered.cpp:2117`); three.js's `scene.background` beats the renderer's
       clear colour (`renderers/common/Background.js:66`); Bevy keeps a world `ClearColor` and `GlobalAmbientLight`,
       each overridden on a camera, its `Skybox` on the camera (`bevy_camera/src/clear_color.rs:17`,
       `bevy_light/src/ambient_light.rs:8`); Unity, from its docs, a camera's solid colour and a global skybox and
       ambient light.
     - **The owner: "I'm not sure I understand this one... We already are planning various types of skyboxes and such
       so I assume this doesn't override that sort of behavior?"** Answered: no, it is the slot they go into. A flat
       scene, one a world, holds its background: a colour today, and later GFX-3's HDR background and GFX-12's sky and
       atmosphere as further kinds of the same setting. Every view of the world draws it, skybox included, with nothing
       wired a camera, as Filament, Godot and three.js have it; a view's own clear is only for a special view, such as a
       minimap's flat colour or an overlay keeping what is beneath it. Under (B) the colour would sit on every camera,
       and a sky would either sit there too, as Bevy's `Skybox` does, or the colour would move when the sky comes.
     - **Set aside:** (B) each view's clear, kyoten writing the background into every view it keeps, the library adding
       nothing for it, as Bevy's `ClearColor` and its camera's `ClearColorConfig`.

- **2026-12-03, built: `@kama/graphics`' GFX-21, its third part, lights and the environment as data** (the fifty-ninth
  session; kama-graphics `3b34cc3` and `050fde1`, its SPEC § The flat scene), on kyoten's pin, `0.9.1051+g2f590b38`. Each
  commit was gated by the package's `tools/test.sh` on every leg. Before them, the bump's follow-up (kama-graphics
  `3718bca`): `std::memory::sameObject` compares materials, flat scenes and the scene graph's anchors, where a material was
  told from another by the address of its compiled state (KY-71's workaround, now removed), and the library's manifest
  needs 0.9.1051.
  1. **Lights as data** (kama-graphics `3b34cc3`):
     - `LightInstance.make(scene:, kind:)`, an owned handle holding a slot in its flat scene's lights, freed when it is
       dropped; `LightKind { Directional }`, each kind's own settings in its case (question 1);
     - `place(world:, cell:)`, shining along its −Z, its direction the matrix's Z column normalized in float64, so its
       place and its scale change nothing, as Godot and Bevy read a light's transform (question 2); `setColor`,
       `setIntensity`, and `kind()`, `world()`, `cell()`, `color()`, `intensity()`;
     - a light's slot, the scene graph's lights' too, written only when its kind, direction or colour × intensity differs
       bit for bit, and `RenderInfo.lights`, the directional lights a render wrote;
     - a place whose Z column is zero or not finite gives no direction: the light lights nothing, reported once as
       `GraphicsErrorKind::Light` until it is placed again, and printed, which the gate counts;
     - a standard box lit by a light instance facing down is, byte for byte, the scene graph's lit by its default
       `DirectionalLight`;
     - the cube's player build grew 721 B, to 184,145 B: the light table's compare, the count and the refusals taken at
       each render. `LightInstance` itself, which the cube does not reach, is left out (its refusal's words are not in
       the wasm).
  2. **The environment** (kama-graphics `050fde1`):
     - a flat scene's ambient light, `ambientColor` and `ambientIntensity`, white at 0 by default, added to its tree's
       `AmbientLight`s; and its `background`, a `Background`, `None` by default or `Color(color:)`, opaque and exposed as
       the scene's light (question 3);
     - `ViewClear::Background`, a view's new default: its scene's background, or the renderer's clear colour where it has
       none, as three.js's `Background.js` reads `scene.background`, so `render(scene:, camera:)` shows it too;
       `ViewClear::Renderer` shows the renderer's whatever the scene's;
     - every golden and `examples/cube` unchanged byte for byte; the cube grew 29 B, to 184,174 B.
  - **Settled while building, for the owner to object to:**
    - **The handle is named `LightInstance`,** as Filament names a light's component `LightManager::Instance`, beside
      `Instance` for a mesh, and its kind is given when it is made, `make(scene:, kind:)`, as Filament's
      `Builder(Type)`. **`setKind` joins with the second kind (GFX-4):** with one case it could change nothing, and
      an unreachable writer is not kept.
    - **A light's own data lives in its handle,** and only what the GPU reads, its kind, direction and colour ×
      intensity, in its scene's slot, so the writers are `setColor` and `setIntensity`, as an `Instance`'s are, and
      `place` compares the matrix and cell bit for bit before anything else.
    - **The table's compare is the one "a write that changes nothing marks nothing":** the writers' own compares for
      colour and intensity were removed as redundant beside it, found while planning the mutations. A directional light
      moved without turning, or scaled, now writes nothing, the scene graph's too.
    - **A direction-less place is reported at the next render through the flat scene,** as the scene graph's light at
      its target is through the walk; colour and intensity never report it, only a place.
    - **The environment's calls are property pairs on `FlatRenderScene`,** `ambientColor`, `ambientIntensity` and
      `background`, as the renderer's `clearColor` is: read at every render, nothing to mark. Its ambient light adds to
      the tree's `AmbientLight`s, as three.js's lights sum.
    - **`Background`'s colour is opaque and the scene's light:** a view's exposure scales it as it scales a `Custom`
      clear, byte for byte, and the renderer's clear alpha shows only where the scene has none.
    - **`ViewClear::Background` is the new default and `Renderer` stays a choice,** so a minimap or a tool view can still
      show the renderer's colour whatever the scene's. What no view covers is still the renderer's clear colour.
    - **three.js's `scene.background` on `Scene` waits for GFX-3,** with its images, and FEATURES' "Environment and
      background" row stays planned; a program sets its scene's flat scene's (`scene.flat().backgroundMut()`)
      meanwhile, and the flat core's row ticks "lights and the environment as data".
  - **Mutations:** 33 of 33 caught for the first commit, 12 of 12 for the second, and 11 of 13 for the bump's
    follow-up, whose other 2 are equivalent (a material set again finds its pipeline again; a flat scene named by two
    views has its pipelines asked twice): each only repeats work.
    - **Planning the mutations found gaps before any run,** each now a case: the same direction-less place twice; a
      light made in a dropped light's slot holding the same values, which only the table compare's kind can tell; and
      two flat scenes' lights in one render, summed.
    - **Three were caught only after a case was sharpened:** a recolour that pushed nothing and a compare blind to z
      (every recolour came with an intensity or a place, and none changed blue alone), and `compileViews` skipping every
      flat scene after the first (the second scene's box shared the first's pipeline until it took a standard material).
    - **A case that passed on the stub was blind:** the byte-for-byte compare of the standard boxes compared two black
      frames, the camera below the only face the light reached; raised, and held to a lit top face.

- **2026-12-03, the owner: the drawing part's three questions (the first slice's step 9, KYR-9), each (A)** (asked in
  full in the chat at the sixtieth session's start, found while reading the open platforms, `@kama/graphics` and
  `@kama/window` for the drawing part's plan; the peers read at source, Godot `5ba7e0ac`, Bevy `46a01dcb`, Filament
  `91f3ea0f` and three.js `0e503199`, the key lines fetched again by curl, Unity and Unreal from their docs). The first,
  a run that draws with no window, and its switches' names (`--no-window`, `--no-draw`), are recorded in
  [target-platforms.md](target-platforms.md) § Decided, 2026-12-03, since they amend the run's options.
  1. **How a check sees what a run drew: a run option, `--write-frame <file>`.** The owner: "A: --write-frame
     (Recommended)". With `--quit-after N`, the platform reads the last frame back and writes it as a PNG: natively to
     the file, on the web as one printed line, which the gate (later the `kyoten` tool) writes to the file, since a page
     cannot write one, as `@kama/graphics`' goldens already print theirs (`golden-png <test> <gpu> <base64 PNG>`). The
     comparison stays outside the game: the tool's tests decode the PNG and hold it, and the hello cube's fourth check
     ("a headless readback sees the cube", FIRST-SLICE § A1) reads the same file; goldens with a tolerance come on it
     later.
     - **The problem it answers:** a drawn frame left nothing a test could hold, and A1's fourth check and the gate's
       GPU leg each need one.
     - **What the peers do:** the run writes an image, and something outside the game compares it. Godot's
       `--write-movie <file>` ("--fixed-fps is forced when enabled", "--quit-after can be used to specify the number of
       frames to write", `main.cpp:576-579`), read from the main window's viewport (`servers/movie_writer/movie_writer.cpp:200-202`);
       Bevy's `CiTestingEvent::Screenshot` at a frame, saved as `screenshot-{frame}.png`
       (`bevy_dev_tools/src/ci_testing/config.rs:37-43`, `systems.rs:29-44`), compared by a service outside the repo;
       three.js's page screenshots, compared with a tolerance (`test/e2e/puppeteer.js:96-97`, `:543`).
     - **Why it serves kyoten's goals beyond the check:** an agent can look at what its change drew, the AI-driven brief
       of [../VISION.md](../VISION.md), and the same read is what QA reports and promo shots (KYR-69, KYR-70) start from.
     - **Its cost is measured before it is built:** the PNG encoder in a game's web build, brought back to the owner if
       it is large.
     - **Settled with it, to report:** `--write-frame` without `--quit-after`, or with `--no-draw`, is refused as a
       malformed option (status 2), since no last frame is drawn.
     - **Set aside:** (B) the engine printing a measure (the covered share and the mean colour) instead of an image,
       enough for A1's check, but nobody can look at the frame, and the decided golden "with a tolerance" for every
       example needs the image anyway (§ Decided, 2026-11-10, "Every example is a test"); (C) nothing in the engine, a
       check screenshotting the browser's page or capturing a window natively, which needs a display, and kama's runner
       takes no screenshot.
  2. **Who states that a game uses the GPU: the `kyoten` tool passes `--webgpu` to kama.** The owner: "A: The kyoten
     tool (Recommended)". kama reads `"webgpu": true` from the root manifest only ("a dependency must not change what
     compiles in your program or make your build demand an SDK", kama `docs/targets.md:851-853`), so once the engine
     depends on `@kama/graphics` something must state it for every program on the engine. `kyoten check`, `build` and
     `run` pass `--webgpu` when they build a game for an open platform; a game's manifest names no graphics API, and a
     console's platform with its own GPU, or a build that draws nothing, later passes something else with no change in
     any game. The engine's own programs (its tests) set the key in their own manifests.
     - **Why:** Unity's, Unreal's and Godot's projects name no graphics SDK: the engine's build links it. A game built on
       kyoten already goes through `kyoten`, since its generated code needs the tool (KY-28).
     - **Its cost:** a plain `kama build <game>/kama.json` fails, naming the key; the tool's help says to build through
       `kyoten`.
     - **Set aside:** (B) each game's manifest saying `"webgpu": true`, written by `kyoten new`: plain kama works, but
       every game names a graphics API, which a platform with its own GPU would have to override game by game.

  **Settled by the decided rules, to report** (the owner may object to any):
  1. The mapping from a `RenderFrame` to the library is a type of its own in `kyoten::platform`, `Drawing`
     (`engine/src/platform/draw.kama`), shared by both `OpenPlatform` declarations, as `pumpInto` is. It keeps the
     world's `FlatRenderScene`, an `Instance` and its material per drawn entity handle, a `LightInstance` per light, a
     `View` per camera and one unit box, and needs no GPU.
  2. Its tests need no fake: they hand it lists and read the library's own types back (an instance's `world()`,
     `cell()`, a light's `color()`, the flat scene's `instanceCount()`), on every leg, node included. The peers test the
     same mapping without a GPU in their own ways: Bevy's logic tests and its wgpu NOOP device
     (`bevy_render/src/test_utils.rs:13-17`), Filament's recording `MockDriver` under a NOOP engine
     (`filament/test/MockDriver.h:36-42`, `test_RenderPassAutoInstancing.cpp:75`), Godot's dummy rasterizer. Here the flat
     scene is plain data, so not even a null device is needed.
  3. The platform makes its renderer with its window, in `openWindow`, as Godot's display server makes its rendering
     device with the main window (`platform/windows/display_server_windows.cpp:8261-8297`) and as "the platform owns
     the window the renderer borrows" (2026-11-27) already says; under `--no-window`, a device with no surface, as
     Bevy's `headless_renderer` and Filament's headless swap chain have it. Until the GPU answers, `present` draws
     nothing and asks for a whole list.
  4. A run that should draw and finds no GPU ends with 1, why printed once, as a window that cannot be opened does, and
     as Bevy's "Unable to find a GPU!" (`bevy_render/src/renderer/mod.rs:160`). `present`'s answer becomes three cases,
     kept, whole next and refused, so the loop can end the run.
  5. `RenderFrame` carries the world's zone size, which the generated extract writes: the flat scene's cell size is the
     zone size and an entity's cell its zone, so each view subtracts its camera's zone (2026-11-27, the kyoten half's
     question 2).
  6. An entity whose cut count differs from the one last drawn is `Instance.teleport()`, so it is drawn with no motion
     vector (the kyoten half's question 3).
  7. A camera is a `View`: `fov` in radians, `near`, `far`, `exposure`, `toneMapping`, placed by its pose; its
     `DrawnView` from the view's `rectangle()` and `drawn()`, `viewFromClip` the inverse of the drawn projection.
  8. `Environment` goes onto the flat scene's ambient light and `Background::Color`, each colour through
     `@kama/graphics`' `Color.make`, sRGB.
  9. `kyoten run` puts wgpu-native's and DXC's folders on its child's `PATH`, a stopgap until kama copies a named
     library beside a program (its KR-350).

- **2026-12-03 and 04, built: step 9's drawing part, natively** (the sixtieth session), on kyoten's pin,
  `0.9.1051+g2f590b38`, each commit gated by `tools/test.sh` in a worktree holding exactly its tree and landed by copy
  and `cmp`.
  1. **The run's switches renamed** (kyoten `6711c3c`): `--no-window` and `--no-draw` in `RunOptions` and the
     `Platform` contract's `openWindow`, `--headless` refused by name. 11 cases red on a stub; mutations 7 of 7.
  2. **The engine on `@kama/graphics`, and the mapping, `Drawing`** (kyoten `e5ec54f`): `kama_workspace.json` lists
     `../kama-gpu`, `../kama-image` and `../kama-graphics`, the engine depends on the three by path, and its tests
     program asks for WebGPU; `tools/test.sh` finds wgpu-native and DXC and puts both on `PATH`, as `@kama/graphics`'
     `legs.sh` does. `RenderFrame` carries the world's zone size, which the generated extract writes.
     `kyoten::platform::Drawing` turns each list into a `FlatRenderScene` with no GPU:
     - one library object per entity handle, in a table indexed by the handle's slot, another generation replacing
       it: an `Instance` per drawn mesh, a `LightInstance` per light, a `View` per camera;
     - each placed in its zone, the flat scene's cell its zone and its size the zone size, the matrix the pose's
       position, rotation and scale; a list of another zone size remakes the flat scene, the environment kept, and
       asks for a whole list unless it is one;
     - a cut count unlike the one last drawn drawn as `teleport()`;
     - materials shared by value, one library material for every entity whose `Material` holds the same numbers,
       dropped once nothing draws with it, as an asset's handle is shared in Bevy and Unity;
     - a whole list drops what it does not name, what left is dropped by handle;
     - the environment onto the flat scene's ambient light and background;
     - each camera a view, its field of view, planes, exposure and tone mapping its camera's, into the window or a
       target the drawing was given, and its `DrawnView` once a render drew it.

     26 cases with no GPU, on every leg, node included, 21 red on a stub that kept nothing. Mutations 33 of 33, two
     caught only once their cases were sharpened: each had built its expected value with the helper it checked (the
     pose's matrix, now held to a point carried through it by hand; the light's colour, now held to the library's own
     `Color.make`).
  3. **`Renderer.gpuState()`** (kama-graphics `b1b0f34`; its SPEC § The renderer): `GpuState { Waiting, Ready,
     Refused }`, so an engine can end a run that would draw nothing. 4 cases, on every leg, one red on a stub;
     mutations 2 of 2.
  4. **The platform draws, natively** (kyoten `ceaaf84`):
     - `Platform.present` answers `Presented { Kept, WholeNext, Refused }`, and the contract gains `writeFrame(path:)`
       and `frameWritten()`, `FrameWrite { Pending, Written, Failed }`;
     - `RunOptions` a `type resource` holding `--write-frame <file>`, refused without `--quit-after`, under
       `--no-draw`, with no file, or written with `=`;
     - the loop asks for the write before the last frame, then runs no frame but presents again and asks each tick,
       ending with 0 once written, 1 when it could not be, and 1 past 60 s by the host's clock; a present refused ends
       the run with 1;
     - `kyoten::platform::Screen`, made with the window and dropped before it: on a window a renderer asking for its
       own GPU; under `--no-window` a device asked for with no surface and `Renderer.withDevice`, each view into a
       target of the app's size; none under `--no-draw`. Every list applied as it comes. A frame read only from a render
       with every draw drawn;
     - the frame written natively by `@kama/image`; on the web a stopgap that says it writes none, until the browser's
       own encoder writes it with the web's GPU leg;
     - the `kyoten` tool passes `--webgpu` for a game;
     - spin's drawing leg, natively, debug and release: a box, a camera and a sun placed, the run under `--no-window
       --fixed-fps 60 --quit-after 30 --write-frame`, the PNG read back, 1280 x 720, the box covering 1% to 20% of it,
       lit in its own colour; and under node, `--no-window` alone ends with 1, saying nothing can be drawn.

     Mutations: the loop and options 16 of 16, one caught only once a case held the file after `--write-frame` that
     reads like an option; the platform's 11 of 11, nine natively and two on spin's node legs, through a runner repeating the drawing leg's commands and bounds by hand (`.scratch/s60/spin_mut.sh`), since the tool's whole suite took over 25 minutes a mutation under load; that runner labelled one "did not compile" (the tool asking no WebGPU), though the tool built and spin's own build failed on `webgpu/webgpu.h`, which the leg catches.
  - **Found by the spike before any engine code** (`.scratch/s60/`): a headless window has no surface, so drawing with no
    window is `Renderer.withDevice` and a `RenderTarget`, which drew a lit box on the host's GPU and on WARP; the
    engine's wasm tests load under node with the WebGPU port linked, an adapter asked for there ending with "WebGPU not
    available"; the `kyoten` tool reaches nothing of the graphics packages and builds with no `webgpu` key, so no kama
    gap; `@kama/image`'s PNG encoder adds 16,224 B brotli to a web release build (176,981 B against 160,757 B).
  - **Found and fixed: a fail-fast at exit, in AMD's OpenGL driver, which nothing draws with** (kama-gpu `d52c5c6`, its
    AGENTS.gpu.md item 20; the owner: "yes please install the debugger and fix the crash"). Six of spin's drawing runs at
    once ended with Windows' fail-fast, `0xC0000409`, in about a quarter of runs, each after its frame was written;
    alone, never. It is what turned the drawing leg's first run in a fresh worktree to status 1 twice, each beside
    other GPU work. Elimination by experiment ruled out the compiles in flight, the WebGPU instance's drop, the screen's
    drop order and kama's threads (0.9.1056 crashed alike). gdb, installed for it, caught it in ten rounds: the fault
    is in `atio6axx.dll`, AMD's OpenGL driver, during `LdrShutdownProcess`. `@kama/gpu` made its instance with no
    descriptor, so wgpu-native started every backend, and its OpenGL backend's WGL thread chose a pixel format, which
    loads the vendor's driver. The package now asks for wgpu's primary backends, Vulkan, Direct3D 12 and Metal, as
    Firefox's WebGPU does outside Windows, nothing else of the default changed; its case (no OpenGL adapter offered)
    was red before it, and the six-at-once run was 72 of 72 clean after it, its frame byte for byte the same.
  - **Settled while building, for the owner to object to:**
    - materials shared by value, as above;
    - every list applied as it comes, before the GPU answers too, since the flat scene is data the first render uploads
      whole, so nothing is asked again while the GPU is pending (the plan had asked a whole list then);
    - `--write-frame`'s wait capped at 60 s of host time, so a GPU that never answers fails a check, never hangs it;
    - `--headless` refused by name, naming both switches;
    - `kyoten run` putting wgpu-native on its child's `PATH`, settled on 2026-12-03, not built: a program on the engine
      run by hand needs `$KAMA_WGPU_DIR/lib` on `PATH` until kama's KR-350, as AGENTS.kyoten.md § Build says.

- **2026-12-04, the owner: the default prefabs' one open question, (A)** (asked in full in the chat at the sixty-first
  session, found while reading the tool and the loader for the default prefabs of 2026-11-27, question 4; asked again
  more plainly at the owner's word, "I'm not sure I understand the problem fully and the pros and cons"). **Every game
  builds the engine's `camera` and `sun`.** The owner: "A (Recommended)".
  - **The problem:** a game builds a family for each prefab its content can name, since a prefab's components decide
    its table, and the generated loader refuses a prefab that content declares and the build lacks ("prefab `p` is not
    in this build"). The engine's content is every game's lowest layer, so once it declares `camera` and `sun`, either
    every game builds both families, or the loader needs an exception for the engine's.
  - **Why (A):** the loader's rule stays whole, and any content (a mod, a DLC, a later scene, a game whose start list is
    its own) can place the engine's prefabs in any game. Nearly every game draws, so its cost falls only on one that
    never does, such as a dedicated server: two small families it does not use, a `Transform` with a `Camera` and a
    `Transform` with a `Light`, and its generated module allowed `kyoten::world` and `kyoten::frame`. Unity's Camera
    and Light, Godot's `Camera3D` and `DirectionalLight3D` and Bevy's default plugins are each part of every build. A
    later build option may leave the unused ones out of a game that never draws, as a stated choice.
  - **Set aside:** (B) a game building only the engine prefabs its content uses (its start list after its layers, a
    placement, a `from`): nothing extra in a game that never draws, but the loader gains an exception for the engine's
    layer, and content added later that places one in such a game is refused at load, as code stripped from a build
    breaks content loaded after it.
  - **Settled with it, to report** (the owner may object to any):
    1. The start list is the `app` record's `start`, a list of prefab names: the engine's content says
       `"app": { "start": ["camera", "sun"] }`, and a game replaces the list whole, as every plain list is replaced
       (REFERENCE.md, how records layer).
    2. The start list's entities are made before the first scene's placements, in the list's order, each at its
       prefab's values.
    3. The defaults: the camera 4 m back on +z, looking at the origin, its other fields the code's; the sun the lighting
       of `@kama/graphics`' own lit cube (`examples/cube`): intensity 2.5, shining from above, in front and to the
       right; the ambient light white at 0.5.
    4. `Environment`'s engine record is a `world` record, keyed by world component, laid over each one's code default
       field by field as a prefab is over an entity's: `"world": { "Environment": { "ambientIntensity": 0.5 } }`. Any
       world component a game declares takes values the same way, and a misspelt one or field is refused at load.
       Godot's project default environment and Unity's per-scene lighting settings are the peers; a scene's own world
       values can join with the scene record later.
    5. "Two cameras on one player's view" is two cameras of the same player and view number, the default view -1
       counted as one, refused at load, naming both.

- **2026-12-04, built: step 9's drawing part, its web half** (the sixty-first session; kyoten `6995170`), on kyoten's
  pin, `0.9.1056+g349fde25`, gated by `tools/test.sh` in a worktree holding exactly its tree and landed by copy and
  `cmp`.
  1. **`--write-frame` on the web, through the browser's own encoder:** the engine's `engine/js/frame.js`, in its
     manifest's `jsLibraries`, declared by `engine/csrc/kyoten_frame.h` (`cincludes`) and reached by an `extern fn`
     gated to `ARCH_WASM32` in `kyoten::platform`, puts the frame's 8-bit RGBA on a `<canvas>` (`putImageData`),
     encodes it with `toDataURL('image/png')` and prints `kyoten: frame <path> <base64 PNG>`. The web `writePng`
     converts a frame of any other format to 8-bit RGBA first; `frame_png.kama`'s stopgap is gone. With no `document`
     it answers none, and the run says the frame needs a page. A game's web build carries no PNG encoder: spin's
     release build grows by 1,031 B brotli (878 B wasm, 153 B JS), the encoder's whole cost, against the spike's
     16,224 B for `@kama/image`'s.
  2. **The engine grows its web memory:** `engine/kama.json` sets `"emSettings": { "ALLOW_MEMORY_GROWTH": 1 }`, which
     kama merges into every program on the engine, a game's own manifest winning (kama's `docs/targets.md`, the
     emscripten pair). spin drawing on a page passed emscripten's fixed 16 MiB at its first frame and aborted
     (`Cannot enlarge memory arrays`), which the leg's first red run found. spin's release build is 111 B smaller with
     it.
  3. **spin's browser leg, in the tool's tests** (`tools/kyoten/tests/src/browser_tests.kama`): the gate hands the
     program `--browsers tools/browsers.mjs` where `node tools/browsers.mjs run` names one; the program asks it for the
     browsers, each one's kind and flags, and runs `kyoten run spin --target WASM --headless` with them and
     `KAMA_BROWSER` set, debug and release, the game's options `--fixed-fps 60 --quit-after 30 --write-frame <file>`;
     it decodes the printed line to `spin/out/frames/<kind>-<mode>.png` and holds it as the native leg does, at the
     app's window size times the page's scale: 1920 × 1080 in Edge and Chrome for Testing (SwiftShader), at 1.5, as
     every Chromium leg runs; 1280 × 720 in Firefox.
     The gate fails a run that held fewer frames than two a browser it named, and says `skip` with none; then holds
     the engine's JS to spin's release build with `tools/closure-names.mjs`. `tools/browsers.mjs` is kyoten's own,
     from `@kama/graphics`', and `tools/closure-names.mjs` from `@kama/gpu`'s, each package keeping its own.

     Red first on the stub: exit 1, "`--write-frame` writes no frame on the web yet" (after the memory fix); green on
     the encoder, the page's frame the native leg's to the eye (frame 30, the same box at the same angle). 11 of 11
     mutations caught, each through the gate's own text (its preamble and tool section), in Edge: on the JS, red and
     blue swapped, the canvas a row short, the data URL's prefix kept, a print answered as none, the path not named;
     on `frame_png.kama`, width and height swapped and a print taken as a failure; an option Closure renames (caught
     by `closure-names.mjs`); on the gate, the browsers not handed; on the program, the browsers skipped and only
     debug run in each, both caught by the gate's count of frames held. The gate green in 4,212 s: the engine's 1130
     cases natively and on wasm, each debug and release; the tool's 387, 6 frames held; the Closure check's 12 names
     kept; `kyoten check`; fps natively and on wasm, debug and release, and vr checked.
  - **Not held by a case, to keep in view:** the no-`document` answer, which only a web build drawing off the page
    thread reaches; the threaded web build (web-and-native § Decided, question 2) draws on a worker, where a canvas is
    an `OffscreenCanvas`, whose encoder (`convertToBlob`) answers later, so `--write-frame` there is asynchronous, as
    the native `FrameWrite::Pending` already allows.
  - **Settled while building, for the owner to object to:** the engine growing its web memory, as Godot's web build does
    (`platform/web/detect.py`, `-sALLOW_MEMORY_GROWTH=1`), with emscripten's own initial 16 MiB and 2 GiB ceiling, a
    game free to set either; the browser leg in the tool's tests, the gate handing it the browsers.

- **2026-12-04, built: the default prefabs** (step 9, 4; the sixty-first session; kyoten `6c54f0a`), on kyoten's pin,
  gated by `tools/test.sh` in a worktree holding exactly its tree and landed by copy and `cmp`. The hello cube's world now
  starts with the engine's camera, sun and ambient light, and spin's stage camera and sun are gone.
  1. **The engine's content** (`engine/content/`): `render.records.json` declares `camera` (player 1's, 4 m back on +z,
     looking at the origin) and `sun` (`@kama/graphics`' lit cube's, 2.5, from (2, 3, 2.5)), and its `world` record
     sets `Environment`'s ambient light to 0.5; `app.records.json` gains `"start": ["camera", "sun"]`. Every key is a full
     path (`kyoten::frame::Light`), so no game's own type can make one ambiguous: spin declares a `Light` of its own and
     loads them.
  2. **kyoten::content** reads `app.start`, the highest layer's list replaced whole, refusing a name no content file
     declares; the `world` record, by world component, laid layer by layer, a key twice in one layer refused, and one
     naming no world component of the game refused (`checkWorld`); and `CameraClaims` (`PlayerClaims` since 2026-12-28), which refuses a second camera of
     one player and view number, naming both, a camera drawn for no player claiming nothing.
  3. **The `kyoten` tool reads the engine's content as the lowest layer,** as `openContent` stacks it, so every game
     builds `camera` and `sun`, a family each. A game's prefab of the same name lays its keys over the engine's, its
     `from` winning, as the loader lays it; a `null` there is refused, pointing to a variant, since the loader refuses
     one on a component its family has; one layer still holds a prefab once, and one file a component once.
  4. **The generated `startWorld`** (`placeFirstScene` renamed): the world record laid over each world component, which
     the world grants it alone (`friend startWorld[world_…]`); the start list's entities in its order; then the first
     scene's placements; each made through one `make_<family>`, which claims a camera's view and names what made it
     when its table is full.
  5. **A module the `generated` module may not import is refused by the tool,** naming the entry to add, since every
     game's `generated` now imports `kyoten::world` and `kyoten::frame`, where kama would refuse the generated import
     naming neither the prefab nor the fix.

  Red first: the engine's 16 new cases, 12 of 13 and then 2 of 3 failing; spin unbuilt on the tool before it
  (`SunPrefab` unknown). 19 of 19 mutations caught, each through the case it targets: in the engine, a camera for no
  player claiming a view, another view counted the same, no claim recorded, a refusal not ending the claim, and a start
  list in code when no layer writes one; in the tool, the placements made before the start list, a patch's keys not
  joined (the camera's family losing the game's `Glow`), the world record laid over a copy, a made camera claiming for
  no player, the world record's keys not checked, the engine's content not read, the generated module's imports not
  checked, a patch's `null` laid over, one layer's prefab laid over twice, a patch's `from` ignored, a patch's file not
  the one named, the engine's `sun` by its bare `Light` (refused as ambiguous with spin's own `Light`, which is why
  the engine's content spells full paths), a component written in two layers refused, and the next layer never
  started. The gate green in 4,255 s: the engine's 1146 cases natively and on wasm, each debug and release; the
  tool's 409, 6 frames held; the Closure check's 12 names; the frame guard; `kyoten check`; fps natively and on
  wasm, debug and release, and vr checked.
  - **Settled while building, for the owner to object to:** the engine's content naming its components by full path;
    a `null` in a game's patch of an engine prefab refused; a camera drawn for no player (`player` below 1) claiming no
    view; the tool's refusal of an unlisted import.

- **2026-12-05, built: `@kama/graphics`' GFX-21, its fourth part, the scatter, and its fifth, the numbers at 10⁴** (the
  sixty-second session; kama-graphics 7b3d8df, its SPEC § The flat scene), on kyoten's pin, `0.9.1068+g41baf742`, gated
  by the package's `tools/test.sh` on every leg. With it every part of GFX-21 is built.
  1. **The scatter** (GFX-21's question 2, (A), 2026-11-27):
     - the CPU keeps a copy of every record, as Bevy's sparse buffer (`sparse_buffer_vec.rs`) keeps its values; a
       frame's changed records go up in one write, their count, their slots, then the records, and a compute pass
       places them, one thread a word, 256 a workgroup, in the frame's encoder before any pass reads them;
     - a dispatch too large for one row goes in rows of 65,535 workgroups (`scatterGroups`), so no frame is too large to
       scatter, where Bevy's one row falls back to the whole buffer (its `should_perform_full_reupload`'s FIXME);
     - the whole buffer goes up when it is new, grown or another device's; when more of the records changed than the
       renderer's share, strictly, as Bevy's test is; and while the scatter's pipeline is not ready. The first render
       drawing a flat scene asks for it, off the frame, and so does `compileViews(views:)`, whose request waits for it; a
       refusal is reported once, as `Pipeline`, and every frame then goes whole;
     - `scatterShare()`/`scatterShareMut()`, a property pair, 0.35 by default; `RenderInfo.scattered`;
     - every golden and `examples/cube` byte for byte. The cube's player build is 4,984 B more, 188,951 B: every renderer
       drawing a flat scene can scatter, so the cube carries it, though its one record goes up whole. Its record's reason
       attributes the 14.2 KB of code before compression, half of it the flat scene's upload inlined into the render.
  2. **The share, measured** (research/graphics.md § 11): natively on the AMD Radeon 880M, the scatter costs what the
     whole buffer does at about 0.35 of the records at 10⁵ and about 0.42 at 10⁴. At 10⁵, 0.07 ms for 0.1 % changed,
     0.52 ms for 10 % and 0.79 ms for 15 %, where the whole buffer takes 2.2 to 2.7 ms and one `writeBuffer` a record,
     the core's upload before, took 26 to 40 ms.
  3. **The numbers at 10⁴** (part 5; its table is kama-graphics `7b3d8df`'s ROADMAP_DETAIL § GFX-21, since that row
     left the ROADMAP, below): 10,000 instances on one box, 20,000 draws
     a frame, the probe run on the commit before part 4 and on part 4. Every instance moved, a flat scene's frame takes
     12 ms where it took 40, and the scene graph's 14 where it took 43; with 15 % moved, 11 and 12 where they took 15.5
     and 16 to 17; with nothing moved, 11 and 12 as before. So at 10⁴ the upload no longer costs more than the draws,
     about 10 ms of the render's CPU whatever moved, which GFX-2's batching and `@kama/gpu`'s render bundles (GPU-7)
     address.
  - **Settled while building, for the owner to object to:**
    - **The share's default is 0.35, measured here, not Bevy's 0.15** ("obtained experimentally" on its own upload): at
      10⁴ either way costs about a quarter of a millisecond, and at 10⁵ a wrong choice costs more, so the default is the
      larger scene's crossing. 1 gives Unity's Entities Graphics' way, always scattering, and 0 the whole buffer always;
      each draws the same frame.
    - **The web takes the native share** until a frame's GPU time can be read there, by `@kama/gpu`'s timestamps
      (GPU-6) or a submit's completion (GPU-8); the share is a measured default, and a program may set its own.
    - **The CPU's copy of every record,** 192 B each, 19.2 MB at 10⁵, so the whole buffer and the scatter read one
      source and a record is packed once, when it changes.
    - **One write a frame:** the count, the slots and the records in one buffer, read by the shader as one
      `array<u32>`, so a scatter is one `writeBuffer` and one dispatch.
    - **Rows past 65,535 workgroups,** beyond Bevy's one row, so the whole buffer is never forced by a dispatch's size.
    - **Whole while the pipeline compiles, never a wait,** as every pipeline is compiled off the frame (GFX-1's part 5);
      `compileViews` waits for it, so a program that compiles first scatters from its first frame that can.
  - **Mutations:** 16 of 17 caught (`.scratch/s62/gfx21/mutate.sh`). The one left, `compileViews` not waiting for the
    scatter's pipeline, changes only whether a program's first frames after a compile go up whole, drawing the same
    frame, and only when the scatter's 12-line compute pipeline compiles after every render pipeline the same request
    waits for, which natively it never does. One mutation, the compile never asking for the scatter, ran 26 cases to
    their 10-second deadlines, each a compile request never answered; its first run was stopped as hung, and run again
    to its end.
    - **Planning the mutations sharpened a case before any run:** the shader's case dispatched 1 x 2 workgroups, which
      could not tell a row's stride; 26 records in 2 x 3 can, and caught it.
    - **The share's first measurement was the assembly's,** a byte at a time, which crossed the whole buffer near 0.10 to
      0.12; a bulk copy a record replaced it before the share was set.
  - **Found:**
    - **KY-74** (filed): a file may import a name and declare a type of the same name, and nothing refuses it until clang
      does. `scene.kama` declares `@kama/graphics`' `View`, and importing std's `View` there failed the tests' build in
      clang. The file now names std's view by no name.
    - **A flat scene's records are bound whole,** and WebGPU's default `maxStorageBufferBindingSize`, 128 MiB, holds
      699,050 of them, past which the bind group is refused; the renderer asks for the default limits. A scene that large
      is the level's and beyond (GFX-2), where it is asked: the adapter's own limit asked for, or the records split
      across bindings.

- **2026-12-05, the owner: `@kama/graphics`' gate bounds its native cube runs, and GFX-1 and GFX-21 leave its ROADMAP**
  ("All as recommended", the sixty-third session's questions 1 and 2, asked in full in the chat).
  1. **Question 1, (A): a native run of `examples/cube` is bounded as a browser run is,** 300 s, so a run still going
     then is stopped, fails its leg and says why, naming a lost display as the usual cause. Why: the sixty-second
     session's RustDesk display went away about 7 minutes into the gate, and the gate sat 2 h 20 min on a native cube
     run with no bound until the owner reconnected; a gate never waits for ever. A run takes seconds. The lost device
     itself stays `@kama/gpu`'s GPU-18. **Built** (kama-graphics `c4b0a71`): `tools/legs.sh`'s `boundedCube`, 300 s
     unless `CUBE_BOUND` says otherwise, for `runCube` and the gate's direct FLIP run. Red first, a run of 10⁸ frames
     under a 10 s bound outliving a 45 s watchdog with the legs before it; then proved by the lost display itself, the
     first whole run losing it partway, each native cube run stopped at 300 s and failing its leg by name while the
     gate went on. Green on a display in 1,924 s.
  2. **Question 2, (A): GFX-1 and GFX-21 leave the ROADMAP with their detail sections,** as `@kama/gpu` and
     `@kama/window` drop a shipped row and the package's own check has it ("a shipped row's record is the SPEC or the
     git log"). Both are built: GFX-1's last item was kyoten's hello cube drawn through the library, and GFX-21's five
     parts. The one thing they left unfinished, the flat scene's 699,050-record binding limit, moved into GFX-2's
     detail, and ROADMAP_DETAIL's two other citations point at the SPEC. Code comments keep naming both ids as history.
     **Done** (kama-graphics `07e2417`): the level, GFX-2, is NOW, its detail taking the binding limit as a question
     and its starting point at 10⁴, 20,000 draws at 11 to 12 ms a frame natively; FEATURES.md's cube `shipped`;
     AGENTS.graphics.md's links to the removed sections pointing here; check-roadmap and check-features passing.

- **2026-12-05, built: an empty world's frame** (the sixty-third session; kyoten `1655064`, kyoten-example-fps
  `9ced04a`), the sixty-second session's find: a world with nothing placed, run with `--no-window --write-frame`, ran
  out of memory natively.
  - **The cause was the engine's, read from the code and confirmed by the run.** The screen counted a frame complete
    only when its render drew something (`info().calls > 0`) and nothing missed. A world with nothing placed draws no
    instance, so under `--no-window` its target read was never asked, and the loop presented each tick for the
    write's 60 s. Natively with no window nothing paces that loop: its private memory grew by about 380 MB a second, to
    7.7 GB at 23 s, when wgpu refused a submit ("Not enough memory left"). It was not the window read the sixty-second
    session guessed: `--no-window` reads the target.
  - **Settled while building, for the owner to object to:**
    - **A frame is complete when every view the render was asked for says it drew, and nothing missed;** its draws may
      be none. A view says so by its `drawn()`, which `@kama/graphics` leaves 0 × 0 when the GPU is not ready, the
      window or target cannot be drawn this render, or the view's rect rounds to nothing. A world with nothing placed
      writes its background alone.
    - **A world with no camera writes no frame:** no view draws it, so `--write-frame` ends the run with 1 at once,
      printing `kyoten: the frame was not written: no camera draws the world`, rather than waiting out the 60 s or
      writing a frame nothing drew.
  - **Its cases** (the tool's tests, `bare_tests.kama`, 48): the `bare` fixture, the engine's camera and sun on a
    background of blue over green over red and nothing placed.
    - Natively with no window, debug and release, the run ends with 0 and writes a PNG of the window's size, every
      pixel the background.
    - On the page in each browser, debug and release, the same frame is printed and written, and the gate counts its 6
      frames held.
    - With the camera taken out of the app's start list, the run ends with 1 at once, says why, and writes nothing.
    - Red first: 10 of its 12 native cases failed on the code before, each run ending with 1 after the 60 s, no frame
      written; the old test, put back as a mutation, failed Edge's debug leg the same way, its release leg stopped by
      the batch's 900 s bound.
  - **Mutations:** 5 of 6 caught natively, and the old test in Edge too. The one left, every view counted as drawn, is
    the window path's guard. Under `--no-window` the renderer exists only once its device answered, so every view it
    draws into its target says it drew, and on the web the page's canvas is acquired every frame, so no leg has a view
    that drew nothing: it is held by no case yet (FIRST-SLICE). Dropping the test's "some view" term is equivalent,
    since a frame with no view is refused before its read is polled.
  - **fps's web code is 226 B more,** 347,695 B, all of it wasm: `View.drawn` linked into every game, and the refusal's
    message. Its record was raised with that reason, written by `tools/update-web-size.sh`. The gate's first run
    failed on the record alone, every other leg green.
  - **The gate green in 4,017 s** on the final tree: the engine's 1151 cases on every leg, the tool's 507, the frames
    held 2, 6, 6 and 6 (fps natively and in the browsers, spin, bare), fps's 15 lines and its web code held to its
    records.
  - **Found, and asked of the owner as the session's question 10: with no window, nothing bounds the frames in flight.**
    Natively under `--no-window` nothing paces the loop, and `@kama/graphics` waits for the GPU only inside a pixel
    read, so the CPU runs ahead without limit, each frame's submission holding its memory until the GPU reaches it. The
    hello cube, 20,000 frames with no window and none written: its private memory grew to 7.7 GB in 12 s, and wgpu
    refused a submit, ending the run (exit 127). A probe told a queue from a leak (`.scratch/s63/probe-loop.sh`,
    `@kama/graphics` restored byte for byte):
    - a device poll after each render that does not wait changed nothing, so wgpu's maintenance was not what was
      missing;
    - one that waits for the queue held the run at 335 MB from its third second to its end, 20,000 frames in 18.4 s,
      ending with 0.

    So it is a queue, not a leak. With a window the surface's acquire bounds it (wgpu's `desired_maximum_frame_latency`,
    2 in its default configuration). Godot's `frame_queue_size` ("the number of frames to track on the CPU side before
    stalling to wait for the GPU", 2) and Unity's `maxQueuedFrames` (2 by default, on Direct3D 11 and 12 and Vulkan)
    bound it in their engines. The gate's runs are a few frames each, so none meets it; any long `--no-window` run does,
    as a test, a bake or a recording would.
  - **Answered, (A)** (the owner, 2026-12-05, "sounds good"): `@kama/graphics` bounds its frames in flight when it
    draws with no surface, as its GFX-22.
    - **The bound:** `framesInFlight`, a getter and setter, 2 by default. Before a frame past it is submitted, the
      oldest is waited for.
    - **What it needs:** `@kama/gpu`'s `onSubmittedWorkDone`, brought forward from its GPU-8.
    - **What stays as it is:** a window's surface already bounds the frames, and on the web the browser paces each one.
    - **Why:** it is the library's own gap, so every program drawing with no window on it is fixed, not kyoten alone.
      The rejected (B), kyoten's screen waiting itself, left every other such program exposed. The rejected (C), a
      `--no-window` run held to real time, slowed every test and fixed nothing in the library.
    - **Measured for it:** waiting after every frame, a bound of 1, still ran the cube at about 0.9 ms a frame. A bound
      of 2 lets the CPU and the GPU overlap.
    - **Its tests:** `@kama/graphics` draws 10,000 frames with no surface at memory that stops growing, and kyoten
      holds a long `--no-window` run ending with 0.
    - **When:** after step 11, the Jolt package, which the FPS demo waits on and this does not. The gate's runs are
      short and never meet the gap.
- **2026-12-12, the owner: with no window, a frame is drawn only while it is read, and every frame still hands the game
  its views** (the seventy-fourth session, CI's Windows leg on kyoten `6acd38e` lost past its gate step's 330 minutes).
  The owner: "1 A sounds reasonable", then, of the addition it needed, "it sounds reasonable but you should look at peers
  as well. we do not need to do what peers do but it is a good indicator."
  - **The cause, measured on this machine on WARP,** the adapter CI's Windows runner draws on
    (`AdapterOptions.forceFallbackAdapter(on:)` in a worktree): fps's run of 150 frames writing the last took 209 to
    215 s in debug and 231 s in release, against 1.8 s and 0.8 s on the GPU. Without `--write-frame` it took 5.5 s,
    and under `--no-draw` 135 ms. With no window every frame was drawn and submitted with nothing waiting, and the final
    read waited for the whole queue, about 1.4 s a frame of fps on WARP. fps's played cases draw 1,742 frames for each
    build mode, so its group took 9,576 s on Windows' last green run, against 875 s on Linux and 1,500 s on macOS.
  - **Decided:**
    - **With no window, the screen draws a frame only while a read of it is asked for,** the one `--write-frame` asks
      for. Nothing shows the others. The frame read is drawn as before, every view with its own pipelines.
    - **Every frame still hands the game its views,** laid out with nothing drawn, from the first frame, before the GPU
      answers too, so what a game is told never turns on which frames are read. `@kama/graphics` answers it:
      `Renderer::layout(view:, width:, height:)` says what a render into a target that size would say a view drew, its
      size and its projection, bit for bit, and a render's own `drawn()` is made by the same function. A window's views
      are still the render's own.
  - **Peers, read at source:** each knows a camera's size and projection with no render. Bevy's `camera_system` works
    them out from the target's size as a system of its own (`bevy_render/src/camera.rs`), and `viewport_to_world`
    reads them; Godot's `Camera3D::project_ray_normal` takes the viewport's size and the camera's projection on demand
    (`scene/3d/camera_3d.cpp`), and its `--headless` renders nothing; three.js's camera makes its projection from the
    aspect the program sets, which `Raycaster.setFromCamera` reads; Filament's program sets a view's viewport itself.
  - **Rejected:** (B) a run option the tests pass, which left every other run with no window drawing each frame; (C)
    fewer frames in fps's cases, which cut what the cases hold. The first form of (A), measured in a worktree, handed a
    game no view until the frame read, so a game that turns a pointer through its view would play otherwise with no
    window than in one; fps reads none, so its frame was the same byte for byte.
- **2026-12-12, built: a frame drawn with no window only while it is read** (the seventy-fourth session; kama-graphics
  `91aa54b`), as the entry above decides.
  - **`@kama/graphics`:** `Renderer::layout(view:, width:, height:)`, and a render's own `drawn()` made by the same
    function, `View`'s `drawnOver`. Its cases (`tests/src/rects.kama`, 15): 14 with no GPU, on every leg, and one
    holding it to what a render said each of five views drew, bit for bit. Red first on a stub answering nothing: 9
    failed. Mutations: 7 of 7 caught. Natively on the pin, debug and release: 731 cases, none failed, every golden as
    before.
  - **The engine:** the screen with no window renders only while `writing`, and hands the game the drawing's
    `laidOutViews`, its target's size laid out, on every frame; a window's screen hands back what its render drew, as
    before. Its cases, 10: 4 in `draw_tests.kama` with no GPU, the layout a render into the target would hand back, none
    drawn by it, a view of no pixel left out and none with no target; and 6 in `screen_tests.kama`, natively alone, a
    screen with no window on a real GPU counting its renders: none before the GPU answers, its view handed back from the
    first frame, none for five frames nothing reads, the frame asked for drawn and written, its view handed back on it,
    none after. Red first: 4 failed. Mutations: 8 of 8 caught, each restored byte for byte. Natively in debug: 1,279
    cases, none failed.
  - **Measured on WARP** (the worktree's adapter forced to the fallback): fps's 150 frames, the last written, 6.0 to
    10.3 s in debug and 14.7 to 25.8 s in release, against 209 to 215 s and 231 s before; its frame the same bytes as
    the one drawn every frame. Why release takes longer than debug on WARP was not looked into.
  - **The records:** the hello cube's web code 357,409 B to 358,740 B, and fps's 619,626 B to 621,036 B, on emcc 7.0.4,
    each written with its reason: the layout linked into every game, 1,371 B and 1,912 B, measured apart from the bump
    to kama 0.9.1126 with `@kama/window` 98a5f0a, which took 40 B and 502 B off.
- **2026-12-13, the owner: the pinned browsers' WebGPU on Linux** (the Linux box's bring-up, asked in full in the chat
  with each measurement). The owner chose both recommendations: "Yes, Linux only" and "Turn WebGPU on by pref".
  - **What the Linux box found:** the first gate run here, on the 0.9.1136 pin, failed every page leg, 52 cases. That is
    spin's and bare's, the hello cube's and fps's, in each pinned browser, debug and release. Everything else passed.
    CI's Linux leg runs no browser (`KAMA_BROWSER_LEGS=0`; web-and-native.md § Decided, 2026-12-08), so no run had met
    either cause:
    - **Firefox 160 ships its WebGPU off on Linux.** A page has no `navigator.gpu`, and kyoten's screen says "the
      browser gives this canvas no WebGPU context". With `dom.webgpu.enabled`, Firefox draws on the machine's GPU, its
      adapter not the fallback one. `@kama/graphics`' cube is then within FLIP's limits of SwiftShader's golden.
    - **Headless Chrome for Testing on Linux loses its device on a page that draws into a canvas.** Its compositor runs
      on GL, and its GPU process logs "Could not find SharedImageBackingFactory with params: usage: …
      WebgpuSwapChainTexture …". The page then aborts in `getCompilationInfo`, or a buffer's map says "A valid external
      Instance reference no longer exists". A page that draws into no canvas runs. With the sandbox off the run fails
      the same way, so Ubuntu's AppArmor rule on user namespaces is not the cause.
      `--enable-features=Vulkan --use-angle=vulkan` is the recipe Chrome's documentation gives for WebGPU headless on
      Linux. With it the cube matches SwiftShader's golden byte for byte, debug and release. Without
      `--enable-unsafe-swiftshader` the adapter is the machine's RTX 4090 (`nvidia`, `lovelace`). `--use-angle=swiftshader`
      with Vulkan also draws; ANGLE on Vulkan was taken, as Chrome's recipe names it.
  - **Decided:** on Linux alone, `tools/browsers.mjs`' `kamaRunFlags` gives the pinned Firefox
    `--firefox-pref dom.webgpu.enabled=true`, which is ahead of what a player's Firefox has there. It gives the pinned
    Chrome for Testing the two flags. Both go into kyoten's copy, `@kama/gpu`'s and `@kama/graphics`'. `@kama/window`'s
    copy starts Chrome for Testing with no WebGPU flag and is unchanged. Windows and macOS start each browser as before.
  - **Rejected:** Firefox left out on Linux by name until Mozilla ships its WebGPU there, which would leave Firefox's
    WebGPU untested on Linux; and the two flags on every platform, which Windows and macOS do not need.
- **2026-12-13, built: the pinned browsers' WebGPU on Linux** (the Linux box's bring-up), as the entry above decides. It
  is built in kyoten, `@kama/gpu` and `@kama/graphics`. Each copy's `kamaRunFlags` now takes the platform, as
  `@kama/graphics`' already did for its crafted cases.
  - **Its cases:** each gate holds the flags on each platform. On Linux, Firefox has its pref and Chrome for Testing its
    two flags; on Windows and macOS each browser starts as before; Edge is unchanged. Red first in each: the two Linux
    cases failed. `@kama/graphics`' existing Linux Firefox case now holds the pref too. Mutations: 5 of 5 caught in each
    gate, each file restored byte for byte. The five were: Firefox's pref dropped, Firefox's pref on every platform, the
    Vulkan feature dropped, ANGLE on Vulkan dropped, and both flags on every platform.
  - **kyoten on the Linux box:** the tool's three groups with page legs passed with it: browser 49 cases, template 39 and
    example 84, none failed. Each of spin, bare, the hello cube and fps holds its four frames, two browsers, debug and
    release. The gate's other groups had passed in the run before.
  - **`@kama/graphics` on the Linux box,** on kyoten's pin, its window cases skipped by `KAMA_WINDOW_NO_DISPLAY`:
    - Firefox: 707 cases, debug and release, none failed, and the cube within FLIP's limits;
    - Chrome for Testing: 731 of 732, its 23 SwiftShader goldens and the cube's matched byte for byte;
    - natively: 662 cases, none failed.
    Three things are red, none of them the change's:
    - **The cube's web-size record was stale for every host.** `Renderer::layout` (`91aa54b`) added 282 B of wasm with no
      entry. At the entry before's own commit, `69fbb6b`, the cube measures that entry to the byte here, on its pin
      0.9.1126. A new entry gives the reason.
    - **Headless Chrome on Linux reads a WebGPU canvas back as all zeros** through `drawImage` or `createImageBitmap`,
      and exactly through `toDataURL` (measured on a canvas cleared to one colour). Firefox reads it exactly all three
      ways. The tests' check that the page's canvas reads as the window read uses `drawImage`. The package decides.
    - **Firefox on Linux falls back to Mesa's lavapipe:** with lavapipe's Vulkan driver hidden it offers no fallback
      adapter, and with NVIDIA's hidden it offers lavapipe. The gate's check that a leg whose device never opens fails
      cleanly picks Firefox off Windows as a browser with no fallback adapter, so on Linux a device opens. The package
      decides.
  - **`@kama/gpu` on the Linux box,** under Xvfb: both browsers draw with the change. Three things are red, none of them
    the change's, each the package's question:
    - **13 cases fail on every leg,** native and in each browser, all drawn on the 4090, since Chrome for Testing's
      default adapter is now the GPU. A fragment's 0.5 written to an 8-bit channel reads 127 where the cases want 128.
      0.5 × 255 is exactly halfway, and Vulkan's and WebGPU's conversion lets an implementation take either neighbour,
      so the cases ask more than the specs do. The software GPUs CI draws on round up.
    - **In Firefox, the `--no-fallback-adapter` difference is wrong on Linux,** where Firefox falls back to lavapipe.
    - **Firefox's `examples/triangle` reads its window back** with "Mapping WebGPU buffer failed: Invalid buffer",
      where `@kama/graphics`' cube reads its window back in the same Firefox.
- **2026-12-13, the owner: what the packages' gates found on the Linux box** (asked in full in the chat, after the entry
  above's built record). The owner chose each recommendation: "toDataURL everywhere", "Linux has a fallback" and "Draw a
  value that isn't a tie". Each is built in its package, red first.
  - **`@kama/graphics` reads the page's canvas through `toDataURL`, in every browser.** It reads exactly in every browser
    measured, and the PNG is decoded by `@kama/image`. Headless Chrome on Linux answers `drawImage` and
    `createImageBitmap` with zeros. Proved on the Linux box; the Mac's CI leg and the Windows box confirm their
    browsers. **Rejected:** keeping `drawImage`, with Chrome for Testing on Linux skipping that one case by name.
  - **Firefox on Linux has a fallback adapter, Mesa's lavapipe.** `@kama/gpu` drops `--no-fallback-adapter` for Firefox
    on Linux, and `@kama/graphics`' step for a leg whose device never opens skips on Linux by name. Each is held by a
    crafted case. **Rejected for now:** holding Firefox on Linux to lavapipe goldens of its own, as WARP and SwiftShader
    are held; the package's SPEC already says Linux waits until lavapipe is measured.
  - **`@kama/gpu`'s 13 cases draw a value that is not a tie,** such as 128/255, so every conformant GPU writes the same
    byte, and the cases stay exact. **Rejected:** keeping 0.5 and letting the check take 127 or 128 for that channel.
  - **The commits go in now and are pushed after the Windows box's CI finishes, rebased first** ("yes you can commit now
    and push when CI is done... but you probably will need to rebase first").
- **2026-12-13, built: what the packages' gates found on the Linux box,** as the entry above decides, each red first on
  the Linux box and proved there, on kyoten's pin.
  - **`@kama/graphics`** (`a5fa45b`, `257434f`; the web-size entry `cb1a00a`): the page's canvas is read as a PNG through
    `toDataURL` and decoded by `@kama/image`. Its case was red in Chrome for Testing and is green in both pinned
    browsers, debug and release. Two mutations each turned it red: a blank canvas's PNG handed over, and the texels
    handed over one late. `offersNoFallback` names the browsers that offer no fallback adapter: Edge, an installed
    Chrome, and Firefox on macOS. Six crafted cases hold it on each system, Linux's Firefox case red first, and six
    mutations were caught. On a Linux machine with no Chrome installed the step skips, saying why; with one installed it
    runs on that Chrome. The gate passes here whole, in 12 min 39 s: natively 662 cases, Chrome for Testing 732 with its
    23 SwiftShader goldens, and Firefox 707, each debug and release, and the cube at its record, 190,328 B.
  - **`@kama/gpu`** (`8402e8b`, `e758573`): the four fragment stages draw a green of 128/255, so the 13 cases are exact
    on the 4090 too, and `legDifferences` gives Firefox `--no-fallback-adapter` on macOS alone, the Linux case red first,
    four mutations caught. The tests program passes here natively, 390 cases, and in each browser, 392, debug and
    release, Firefox running the fallback cases on lavapipe. Pushed with the flags (`9b520f5`).
  - **Firefox's `examples/triangle` fails only under Xvfb, and the cause is Firefox's.** A page of plain JS reproduces
    it: under Xvfb, a 600 by 400 WebGPU canvas copied to a buffer never maps, then says "Context lost" and "Invalid
    buffer", where an offscreen texture of that size maps and a 64 by 64 canvas maps. On the desktop's display every
    copy maps, and the triangle reads back as drawn, two runs of two. With no display at all Firefox gives a canvas
    no WebGPU context. CI runs no browser leg on Linux, so only a Linux machine running a package's whole gate under
    `xvfb-run` met it. AGENTS.kyoten.md § Build's "On Linux" now runs the browser legs on the desktop's display and
    the window cases under Xvfb.
- **2026-12-13, the owner: `@kama/graphics`' GFX-2, its first part** (asked in full in the chat, after
  `@kama/graphics` was found to have no textures yet). The owner chose each recommendation.
  - **The loader core first,** with no textures: `.gltf` and `.glb` parsed from bytes; buffers (the GLB's BIN chunk,
    data URIs, and external files through a resolver); accessors of every type, normalized and sparse; meshes in every
    mode; nodes, scenes, metal-roughness factors and alpha modes; cameras and `KHR_lights_punctual`; and
    `extensionsRequired` refused by name. Textures, images and the material maps are the second part ("Option 1 sounds
    fine to me. I assume you may be able to check FFD and The mallow man and obviously other projects for
    references"). **Rejected:** the core with textures as one larger part, and textures before the loader.
  - **three.js's names, on bytes:** `GLTFLoader.parse(bytes:, resolver:)` gives `Result<GLTF, GltfError>`, the result
    holding `scene`, `scenes`, `cameras` and `asset` as three.js's does. The caller hands in the resolver for external
    files, so the loader never fetches, and an error names its JSON pointer. It is written new, test-first, taking
    cosmic-forge's `@generate` schema and GLB reader as provenance, without what that refuses (sparse accessors, data
    URIs, external buffers) and without the-mallow-man's sparse bug. **`load(path:)` sits over it** for one-shot
    programs: it reads the model through `std::asset`, a file packed with the program on the web and a file natively,
    and resolves its files beside it; kyoten calls `parse` with its content layer as the resolver. The owner: "kama-graphics
    is basically our answer to Three.js for kama. It is a general purpose and higher performant graphics library.
    Kyoten obviously will leverage it for a game engine... but other projects may just use it stand alone like
    Three.js has been with one shot LLM prompts." **Rejected:** three.js's asynchronous `load(url)` as the core, which
    puts I/O inside the graphics library; and `parse` alone until the examples.
  - **The corpus is commercial-friendly,** the owner's first question of it. Of Khronos' 152 sample models in
    glTF-Sample-Assets (each model's `metadata.json`, read 2026-12-13), 113 are under CC0-1.0 or CC-BY-4.0 alone: 62
    CC0, 46 CC-BY and 5 both. Both allow commercial use, and CC-BY asks only a credit line. 30 more add a trademark
    notice, Khronos', Cesium's or UX3D's logo, and 9 carry non-commercial or custom terms: Damaged Helmet's
    CC-BY-NC part, the Duck's SCEA, Sponza's CRYENGINE agreement, BrainStem's Poser EULA, Adobe Stock's, Stanford's and
    others. **The tests take models under CC0-1.0 or CC-BY-4.0 alone, vendored in `tests/`,** each listed with its
    source commit and license and each CC-BY model credited in the tests' notices, so the tests run offline and the
    same on every leg. **Rejected:** the same models fetched at a pinned commit, and CC0 alone, which loses Box,
    Orientation Test and Negative Scale Test.
  - **Claimed in `@kama/graphics`' ROADMAP as the Linux box's,** and pushed before the work starts.
- **2026-12-13, the owner: what GFX-2's loader core draws** (asked in full in the chat, after `@kama/graphics`' scene was
  found to have a perspective camera, directional and ambient lights and triangles alone, and no public way to build a
  `BufferGeometry` from data). The owner chose each recommendation.
  - **What the library does not draw yet is read and reported:** point and spot lights (FEATURES puts them in the
    shooter's slice), orthographic cameras (dataviz), and point and line primitives (dataviz, the editor). The loader
    reads each whole, keeps it on the `GLTF` result, and reports it once as not drawn yet, naming its FEATURES row,
    until that row builds it and the loader places it. Nothing is dropped silently and no file is refused for one
    ("it sounds like option 1? we do want to support everything eventually"). **Rejected:** building them all in the
    first part, and refusing a file that has one.
  - **The first part builds three of GFX-2's level rows:** `BufferGeometry` from a program's attributes (positions,
    normals, UVs, colours, an index or none, strips and fans as triangles, flat normals where none are given), which the
    loader cannot do without; double-sided materials; and vertex colours. Alpha modes, which need a sorted transparent
    pass, alpha test and coverage, and bounds, which come with culling, are parts of their own. **Rejected:** geometry
    alone, and all four rows at once.
- **2026-12-13, built: GFX-2's first part, step 1a, `BufferGeometry` from a program's own attributes** (kama-graphics
  83b2bfd), as the entry above decides, three.js's API: `BufferAttribute.of(array:, itemSize:)`, refused with a
  `GeometryError` when an item is not 1 to 4 floats or the array is not whole items; `setAttribute`, `getAttribute`,
  `deleteAttribute` and `attributeNames`; `setIndex` and `clearIndex`; `addGroup` and `clearGroups`;
  `computeVertexNormals`, weighted by area as three.js's; and `toNonIndexed`. A geometry with no index draws through
  an implicit one, and `BoxGeometry` builds through the same geometry. 14 cases, 8 with no GPU and 6 reading back a quad
  made from attributes, were red first: without the API the tests did not compile. Of 17 mutations, 16 turned a case
  red. The 17th, an empty normal buffer for a geometry with none in place of zeros, is equivalent and was dropped: every
  mesh draws through `drawIndexed`, which checks no vertex buffer's range, and WebGPU defines a read past a buffer's
  end, so on the RTX 4090 natively, in Chrome for Testing and in Firefox the quad drew the same. The zeros stay until
  the next step draws every attribute and an absent one becomes a constant in the shader, as three.js's `AttributeNode`
  does. The cube's web code is 689 B more, all of it wasm, recorded with its reason after each function was measured.
  The box builds its attributes through a friend grant, which kept 83 B of JS and a panic path out.
- **2026-12-13, the owner: where `GLTFLoader` lives** (asked in the chat while step 1a's mutations ran): **a module of
  its own, `graphics::loaders`** (`src/loaders/`, listed in the package's manifest), as three.js keeps its loaders in
  its addons, apart from the core. It builds scenes through the library's public API alone, so anything the loader does
  a program can do too, and the KTX2, HDR and EXR loaders join it later. Unused code is dropped from a build either
  way, so a program that never loads glTF pays nothing in web size. **Rejected:** the root module beside `Scene` and
  `Mesh`, where the loader could reach private members through friend grants.
- **2026-12-13, the owner: a `BufferAttribute` keeps its type** (asked in the chat while step 1b's mutations ran,
  after step 1a's attributes were found to hold float32 alone, which loses a glTF index past 2²⁴): "Kama is a typed
  language so obviously I am always for having typed... isn't that the production answer?" **An attribute keeps the
  component type its data came in,** int8, uint8, int16, uint16, uint32 or float32, with its `normalized` flag, as
  three.js's typed `BufferAttribute`s do: a colour of uint8 stays a byte a component, and an index stays exact at any
  size. `getX` to `getW` read through the type, a normalized one scaled to 0 to 1 or -1 to 1 as three.js's, and an index
  is read as an integer. An item is 1 to 16 values, as three.js allows any, so glTF's matrix accessors are read; step
  1a's case holding it to 1 to 4 changes with this decision as its reason. The renderer converts to float32 as it
  uploads until GFX-2's next step binds WebGPU's own vertex formats (`unorm8x4`, `snorm16x2` and the rest), where the
  memory and bandwidth are saved at a level's scale. **Rejected:** float32 alone, with indices kept apart.
- **2026-12-13, the owner: one `BufferAttribute`, its array typed** (the owner's question after the entry above: "do we
  want X number of explicitly named XBufferAttribute types?", and on the recommendation: "If that is the production
  answer I agree"). **One `BufferAttribute` holds a tagged enum of typed arrays,** a variant a component type
  (`DynamicArray<int8>`, `<uint8>`, `<int16>`, `<uint16>`, `<uint32>` or `<float32>`), and has a constructor a type,
  `ofFloat32(array:, itemSize:)`, `ofUint16(array:, itemSize:, normalized:)` and the rest, since kama has no overloading
  and no generic method, so the type goes in the constructor's name. Each array stays its own kama type: the compiler
  refuses a float array handed to `ofUint16`, and code that needs the exact type matches on the enum and holds the
  typed array itself. Step 1a's `of(array:, itemSize:)` becomes `ofFloat32`. **Rejected:** a named type a component, as
  three.js's `Uint16BufferAttribute`: in three.js those are constructors alone, a `BufferAttribute` built from a typed
  array with nothing added, and here a geometry holding a mix of them would need a contract and `Shared`, a dynamic
  call on every read, for the same API written six times.
- **2026-12-13, built: GFX-2's first part, step 1b, the glTF document** (kama-graphics 1af3f90), in
  `graphics::loaders` as the owner decided, its JSON schema in a child module only the loaders may import.
  `GLTFLoader.parse(bytes:, resolver:)` reads a `.gltf`'s JSON or a `.glb`'s chunks, the JSON through kama's derived
  reader into a typed schema; the asset's version, glTF 2 with no `minVersion` past 2.0; `extensionsRequired`, each one
  the loader reads (`KHR_lights_punctual` so far); and the buffers, from the BIN chunk, a data URI or a file through the
  program's `Resolver`, given its URI percent-decoded. A contract parameter borrows in kama, so a program passes its
  own resolver as it is. `GLTF` gives `asset()` and `parser()`, whose `loadBuffer` gives a copy, since kama keeps a
  view from leaving the storage it borrows. A `GLTFError` names its kind and the JSON pointer of the value at fault,
  kama's path to a value made into RFC 6901's. It is spelled `GLTFError` rather than the entry's `GltfError`, so every
  name the loader adds keeps three.js's `GLTF` prefix. 16 cases red first; 36 mutations each turned a case red, one
  only after its case checked its own words. Writing the mutations found refusals no case reached, each now with its
  case. The cube's web code is unchanged.
- **2026-12-13, built: GFX-2's first part, step 1c's first half, the typed `BufferAttribute`** (kama-graphics
  dd8cd9e), as the owner's two entries above decided. One `BufferAttribute` holds an `AttributeArray`, a tagged enum of
  int8, uint8, int16, uint16, uint32 or float32 arrays, made by `ofInt8`, `ofUint8`, `ofInt16` and `ofUint16`, each
  with its `normalized` flag, and by `ofFloat32` and `ofUint32`, never normalized, as glTF forbids it and WebGPU has no
  format for it. An item is 1 to 16 values. `getComponent` reads any value as a float, as three.js's: a normalized one
  over its type's maximum, a signed one never below -1. `setIndex` takes a `BufferAttribute` of one unsigned integer an
  item, uint8, uint16 or uint32, not normalized, kept in its type and read exactly; anything else is refused as
  `NotAnIndex`, and the index held is kept. `toNonIndexed` keeps each attribute's type. The renderer still reads
  positions and normals as floats until step 2 binds WebGPU's own formats. Five cases red first, among them a quad of
  normalized int16 positions with a uint8 index drawn on every leg. 39 mutations each turned a case red, once the
  normalized case compared exactly: within 1e-4 it could not tell 32767 from 32768 as the divisor. The cube's web code is
  727 B more, recorded with its reason: the wasm's 649 B is the typed read in the draw path, which step 2 takes out, and
  the JS changed in one number, the end of its static data.
- **2026-12-13, built: GFX-2's first part, step 1c's second half, glTF's accessors** (kama-graphics 270aca4).
  `GLTFParser.loadAccessor(accessorIndex:)` gives an accessor as a `BufferAttribute` of its own component type and item
  size, normalized as it says, as three.js's `loadAccessor`: its bufferView's values, strided or tightly packed, a byte
  or short matrix's columns read past their padding; zeros with no bufferView, reserved through `tryReserve` so an
  absurd count is refused rather than a trap; and its sparse values written over them. Every value glTF forbids in an
  accessor, its bufferView or its sparse part is refused as `Invalid` at its pointer, and no sum or product of the
  file's numbers is taken before it is known to fit. Settled at the step, for the owner to object to: an accessor is
  checked when it is read, as three.js's are, so a file with a broken accessor no mesh uses still loads; and an
  interleaved view's values are copied out into each attribute, where three.js keeps an `InterleavedBufferAttribute`
  over the shared bytes, since step 2 uploads each attribute in its own format and a level's import re-packs its
  vertices anyway. Ten cases red first; reading each check against them found seven no case reached, each now with its
  case. 69 mutations: 68 caught, one after its case was sharpened, and one shown equivalent and dropped. The cube's web
  code is unchanged.
- **2026-12-13, the owner: a `DirectionalLight` is aimed by a typed `LightAim`, at a point or along its own -Z**
  (asked in the chat before GFX-2's step 1d, after a glTF light was found to shine along its node's -Z where part 3's
  question 3 (A) aims ours at a world point; the owner asked for research rather than recall, then: "Would it be better
  or worse to have an explicit type for each?", and on one type: "yes, one DirectionalLight with the typed LightAim
  enum"). **Reopens part 3's question 3:** (A)'s target alone cannot follow a loaded light. A target the loader
  computed once is wrong as soon as a program places the model anywhere but where it loaded, or turns the light's node.
  - **What the others do, read from each one's docs or source on 2026-12-13:**
    - **three.js aims by a target object alone.** `DirectionalLight.js`: "The directional light points from its
      position to the target's position", "setting the rotation has no effect". Its GLTFLoader makes a loaded light
      follow its node by parenting the target one unit down the light's -Z: `lightNode.target.position.set( 0, 0, - 1 );
      lightNode.add( lightNode.target );`.
    - **The engines and glTF aim by the light's rotation:**
      - Unity's light "can be placed anywhere in the scene", and rotating the default one turns the sky; its `Light` has
        no target;
      - Godot: "Light is emitted in the -Z direction of the node's global basis";
      - Bevy: "The light shines along the forward direction of the entity's transform";
      - PlayCanvas: along the entity's -Y;
      - glTF's `KHR_lights_punctual`: "emit light in the direction of the local -z axis";
      - kyoten's `Light` along its entity's -Z;
      - Unreal's page shows its direction as an arrow, its rotation implied rather than said.
    - **No engine offers both.** Each calls its directional light the sun: Unity "such as sunlight", Godot "as from the
      Sun", Unreal "the ideal choice for simulating sunlight", Bevy "like the sun or the moon", three.js "simulate
      daylight". Ambient light is the sky's fill, Bevy's "lights the entire scene equally".
  - **Decided: one `DirectionalLight` whose `aim()`/`aimMut()` is a `LightAim`,** replacing `target()`/`targetMut()`:
    - `AtPoint(target)`: from its world position towards a world point. It is three.js's target with no object to add,
      the default at the origin with the light at (0, 1, 0), so it shines straight down as three.js's does;
    - `AlongNegZ`: along its own -Z, wherever it is, as glTF and the engines aim theirs. It is the light three.js's
      GLTFLoader builds by parenting the target.

    **The glTF loader writes `AlongNegZ`,** so a loaded light follows its node and the model wherever a program puts
    them. Nothing switches on its own: a program changes form with one assignment, and the type says which form a
    light is in. `AtPoint` carries its target and `AlongNegZ` none, so no light holds a target it ignores. A spot light
    takes the same enum when GFX-4 builds it, since three.js and glTF aim it the same two ways.
  - **Rejected:**
    - **two types, one with a target and one without:** aiming is a setting, not a kind of light. Both shade, shadow
      and fill a lights-table slot alike. Changing form would mean building the other type and moving the colour,
      transform and children across, leaving every `Shared` a program held stale. It would double the light types,
      spot lights included, and no engine splits them;
    - **rotation alone:** code ported from three.js, which aims a light by its position, would aim differently without
      a word;
    - **(A) alone, the target computed at load:** a program would have to write every loaded light's target again
      whenever the model moved.
- **2026-12-13, the owner: scene nodes carry three.js's `name`** (asked with the question above: "We certainly want to
  have compatible API to Three.js where it makes sense. Names make sense to me for nodes"). kyoten names its prefabs
  and their children in its content records, and `@kama/graphics`' nodes had no name, so a program could not find "the
  door" in a loaded model. **Every node gains `name()`/`nameMut()`, `""` by default, and `getObjectByName(name:)`,
  which checks the node itself, then its children depth-first, and gives the first match,** as three.js's
  `Object3D.getObjectByName` does by its source. **The loader names each node as three.js's GLTFLoader does:**
  - through `createUniqueName`, the file's name sanitized as `PropertyBinding.sanitizeNodeName` does, and a repeat
    suffixed `_1`, `_2`;
  - a mesh with no name `mesh_<index>`, a light `light_<index>`, a node with none `""`;
  - `GLTF` keeps which glTF node each object came from, as three.js's parser's `associations` do.
- **2026-12-13, built: a `DirectionalLight` aimed by a `LightAim`** (kama-graphics ef0c73e), as the owner's `LightAim`
  entry above decided, and `@kama/graphics` at 0.2.0 (web-and-native.md § Decided, 2026-12-13, the owner's "0.2.0 now").
  `aim()`/`aimMut()` replace `target()`/`targetMut()`: `LightAim::AtPoint(target:)` is the target as it was, the default
  at the origin; `LightAim::AlongNegZ` shines along the light's own -Z in world space, its world matrix's +Z column
  normalized, so turning it or a parent turns it and moving it does not. A light along its own -Z scaled to 0 along it
  lights nothing and is reported once as `GraphicsErrorKind::Light`, as one at its own target is. 16 cases red first,
  among them, on every leg's GPU, a sun along its own -Z under a parent turned a quarter about Y, the parent then moved
  and the sun scaled unevenly, then the sun turned a quarter about X. 16 mutations each turned a case red, two after
  their cases were sharpened: no light along -Z was scaled, so a direction left unnormalized went unseen, and a
  refusal's hint was checked only in part. The cube's web code is 271 B less, recorded with its reason, the cause not
  traced. kyoten's engine, fps and vr call none of these, and the engine and its tests now name `^0.2.0`. With
  `.siblings` at ef0c73e, kyoten's games build on GFX-2's steps so far: the hello cube's web code is 1,334 B more and
  fps's 1,268 B (fps 1c9f405), each measured against a build of kama-graphics 94a8f43 on the Linux box, which sat at its
  record to the byte, and each recorded with its reason: the draw path reading each value and index through its type,
  which step 2 takes out.
- **2026-12-13, the owner: `getObjectByName` searches a node's children until kama's KR-395 lands** (asked before node
  names were built, once kama's newest `dev`, 7f9c5a4b, was fetched and read: KR-395 in QUEUED, "scheduled, design
  first", nothing landed since it was filed on 2026-11-15; the owner: "kama is working on a fix... I assume option 1 is
  a good way to get started while we wait on that?"). The names entry above has the search check the node itself first,
  as three.js's `getObjectByProperty` does (`if ( this[ name ] === value ) return this;`), which needs the node to hand
  back the `Shared` holding it, and kama cannot (KY-58, its KR-395). **Until it can, `getObjectByName(name:)` searches
  the node's children depth-first and gives the first match, an `Optional<Shared<Object3D>>`, as three.js's does after
  its self check,** and a program holding the node compares its `name()` itself. When KR-395 lands the self check joins,
  so a node named like one of its children then answers itself, as three.js's does; KY-58 gains this as a second
  consumer. **Rejected:** a typed result naming the node itself, which three.js has not and which breaks when KR-395
  lands; and no search until it does.
- **2026-12-13, built: every node named, as three.js's** (kama-graphics 01478bf), as the owner's two entries on names
  decided. `name()`/`nameMut()` on every node kind, through `NodePart`, `""` until a program names it, and nothing drawn
  by it; `getObjectByName(name:)` gives the first node below so named, its children in order, each before its own
  children, as three.js's `getObjectByProperty` walks them, an unnamed node answering `""`. The node itself is left out
  until kama's KR-395, a departure the SPEC states. Nine cases red first; a tenth, each kind answering through its own
  handle, was written after reading the mutations showed no case called the six kinds' forwarders, green on its first
  run and proved by six mutations. 14 mutations, each caught. Its commit message counts that case among the red ones,
  which it was not. The cube's web code is 254 B more, all of it wasm, recorded with its reason; `.siblings` stays at
  ef0c73e, so kyoten's games do not yet carry it.
- **2026-12-14, the owner: what the glTF loader cannot draw yet is kept and printed** (asked before GFX-2's step 1d, the
  scene: "Kept and printed (Recommended)"). The entry on what the loader core draws has it read whole, kept on the
  `GLTF` result and reported once, naming its FEATURES row. **`gltf.notDrawn()` lists each such item:** what was read,
  as typed data, with its JSON pointer and its FEATURES row: point and spot lights, orthographic cameras, point and line
  primitives, skins, morph targets, animations, texture maps and alpha modes other than opaque. **The loader prints each
  once by default** (`@kama/graphics: glTF: <pointer>, <what>, is read but not drawn yet (FEATURES: <row>)`), as
  three.js's `GLTFLoader` warns on the console of what it skips and as the renderer prints a misuse; `GLTFLoader`'s
  `printNoticesMut() = false` stops it for a program that reads the list itself. **Rejected:** the list alone, which
  leaves a one-shot program's scene missing its point lights with no word.
- **2026-12-14, the owner: a glTF camera follows glTF's spec where three.js's loader departs from it** (asked with the
  question above; the owner: "is option 1 the production answer?", which it is). glTF 2.0 (Khronos'
  `Specification.adoc`, `main` at 5fee798): "When the `zfar` property is undefined, the camera defines an infinite
  projection", and "If the `aspectRatio` property is not present, the effective aspect ratio is equal to the aspect
  ratio of the viewport." three.js r187's `GLTFLoader.loadCamera` writes `params.aspectRatio || 1` and `params.zfar ||
  2e6`. **A camera with no `zfar` has a far of +infinity,** exact under the reversed depth every camera here has; **one
  with no `aspectRatio` has no aspect of its own (`aspect()` is `None`), so it follows what it draws into,** as
  `PerspectiveCamera` already does. **Rejected:** three.js's numbers, under which a file's camera stretches in any
  window that is not square and clips what lies past 2,000 km.
- **2026-12-14, built: GFX-2's first part, step 1d's first part, the scenes and their nodes** (kama-graphics aa6f9e1),
  as the owner's entries on GFX-2's first part and on names decided. `GLTF.scene()` and `scenes()` give the file's
  scenes as `Group`s of their root nodes, as three.js's `gltf.scene` and `gltf.scenes`. Each node is a `Group` holding
  its children. It is placed by its translation, rotation and scale, or by its matrix taken apart as three.js r187's
  `Matrix4.decompose` and `Quaternion.setFromRotationMatrix` take it, branch for branch. It is named through three.js's
  `createUniqueName`, in the order its loader names them. A node in two scenes is built in each under one name, as
  three.js clones it. `nodeIndexOf(object:)` gives the glTF node an object came from. Every node and scene is held to
  glTF's rules as glTF-Validator holds them (its `main` at 40a561d, read at source): indices, repeats, a second parent,
  a loop, a scene's node that is not a root, a matrix beside a translation, rotation or scale, counts, a rotation's
  values and its unit length within 0.00769, and a matrix that does not decompose. Each refusal is `Invalid` at its
  pointer, and the checks run without recursion, in time linear in the nodes. **Settled at the step, for the owner to
  object to:**
  - **a matrix is held to the validator's own `isTrsDecomposable`,** whose arithmetic was read in vector_math's source
    (`Matrix4.absoluteError` at `cf3b5db`). It compares the largest column sums of the matrix and of it composed back,
    not their elements. So a shear the sums do not show passes, as it passes the validator, and loses its shear, as
    three.js's decompose loses it. The loader is neither stricter nor looser than the validator, so no file the
    validator passes is refused;
  - **a rotation within the validator's slack is made unit,** where three.js keeps it as written;
  - **a transform value past float32's range is refused at its pointer.** kama's `cast<float32>(1e300)` gives +inf,
    not a trap, so the value would otherwise become infinite;
  - **`nodeIndexOf` answers for every scene's objects, clones included.** three.js's `loadScene` replaces
    `parser.associations` with its own scene's, so three.js keeps the last scene's alone, and none for a clone. It
    searches the objects built, since kama has no key for a handle's identity;
  - **only nodes a scene reaches are built,** as in three.js, **and every node is checked,** as by the validator.

  **Found on the way, KY-85** (KAMA_GAPS.md): a `string` assigned through a `ref`-returning method is copied bit for
  bit. A named local is dropped under it, and the string it replaces is never dropped. The first build named its nodes
  that way and corrupted the heap, which AddressSanitizer traced. The loader now hands `nameMut()` a call's result. A
  program that renames a node twice leaks the first name. Every other type tried is right, a `Shared` among them, so
  `targetMut()` and `materialMut()` are not affected. The first record of this entry said a re-targeted camera would
  leak its first target: the probes since showed it does not. 20 cases: 18 red first, refused by kama check. Two were written after reading the code, the
  decomposition's four branches and the names past ASCII; they were green on their first run and proved by mutation. 93
  mutations, each caught, seven only after their cases were sharpened. The made-unit rotation had x = 0. The branch
  cases' quaternions were all positive, so a branch taken in another's place gave the same sign. And no matrix's
  verdict turned on its second column's sum, on the determinant's m9 term or on the validator's choice of branch; each
  now has a matrix, found by a search over the validator's arithmetic in Python, whose verdict does. The 20 mutations
  that the sharpened cases had caught before were run again, and each was caught. Natively on 0.9.1152, in debug: 753
  cases, none failed, and none under AddressSanitizer. The cube's web code is unchanged: this tree and 01478bf each
  measure 191,515 B on 0.9.1152, 212 B under the record written on 0.9.1136. The record stays, since kama-graphics' CI
  builds its own pin, 0.9.1126. `.siblings` stays at ef0c73e, since kyoten's games load no glTF yet.
- **2026-12-14, the owner: a material's state is one value, `MaterialState`** (asked while a material's side was built;
  the owner: "did you do a survey of what others do? I assume option 1 is the production answer?", which the survey
  below confirms). A material's side is the first state the renderer reads off a material besides its nodes, and
  blending, the depth test and write, the alpha test and flat shading follow. kama's contracts have no default method
  (kama's SPEC), so each method added to `Material` breaks every program's own material. **The contract has one method,
  `state()`, returning a `MaterialState` value:** each state a field holding three.js r187's default,
  `MaterialState.defaults()` three.js's defaults, the side its first field. A library material keeps three.js's property
  pairs, `side()`/`sideMut()`, over the one it holds. What the others do, each read at source or in its docs:
  - three.js r187's `Material` holds each state on every material: its constructor sets `this.blending =
    NormalBlending`, `this.side = FrontSide`, `this.transparent = false`, `this.depthTest = true`, `this.depthWrite =
    true`, `this.stencilWrite = false`, `this.colorWrite = true` and `this.polygonOffset = false`
    (`src/materials/Material.js`), so a program's `NodeMaterial` inherits each with its default;
  - Bevy's `Material` trait gives each as a method with a default body, `fn alpha_mode(&self) -> AlphaMode {
    AlphaMode::Opaque }`, `fn depth_bias(&self) -> f32 { 0.0 }`, `opaque_render_method`, `enable_prepass` and
    `enable_shadows`, and `specialize` edits the pipeline's descriptor (`crates/bevy_pbr/src/material.rs`, `main` at
    477989b). Culling is `StandardMaterial`'s own: `cull_mode: Option<Face>`, "Defaults to `Some(Face::Back)`", beside
    `double_sided`, which flips the normal and "does not automatically configure backface culling";
  - Godot's shader declares its state in its `render_mode`: `cull_back` "Cull back-faces (default)", `cull_front`,
    `cull_disabled` "Culling disabled (double sided)", `blend_mix` "Mix blend mode (alpha is transparency), default",
    `depth_draw_opaque` and the rest (godot-docs `master` at a272665, `spatial_shader.rst`), and `BaseMaterial3D` has
    the property `cull_mode`, `CULL_BACK` the "Default cull mode";
  - Filament's material definition holds `culling`, "Defaults to `back`", `doubleSided`, `depthWrite`, `blending` and
    the rest, and a `MaterialInstance`'s `setCullingMode` "Overrides the default triangle culling state that was set on
    the material", as `setDoubleSided`, `setDepthWrite`, `setColorWrite`, `setDepthCulling`, `setTransparencyMode` and
    the stencil's setters override theirs (`MaterialInstance.h` and `Materials.md.html`, `main` at e0f90eb);
  - Unity's ShaderLab `Cull` "makes a change to the render state. Use it in a Pass block to set the render state for
    that Pass, or use it in a SubShader block to set the render state for all Passes in that SubShader", `Back` "the
    default value" (Manual 6000.7, Cull command);
  - Unreal's material has `Two Sided`, under which "the normal is flipped on back faces", beside its `Blend Mode`, among
    its properties (Material Properties).

  Each holds a material's render state as values with defaults in one place, which a program's own material takes
  without spelling each: three.js by its base class, Bevy by a trait's default methods, Godot, Unity and Filament by the
  shader's or the material definition's state. kama has neither inheritance nor a contract's default method, so one
  value with three.js's defaults, read through one method, is the nearest, and the only one a later state does not
  break. `Side` keeps three.js's one property for the cull and the normal; Bevy and Filament split them (`cull_mode` and
  `double_sided`, `culling` and `doubleSided`), which a later field can add with no break. **Rejected:** a method each,
  three.js's flat list as the contract's methods, which breaks every program's material again at each state.
- **2026-12-14, built: a material's side and its state** (kama-graphics c6f2ade), as the owner's entries on what
  GFX-2's loader core draws and on a material's state decided. `Side::Front`, `Back` or `Double`, three.js's
  `FrontSide`, `BackSide` and `DoubleSide`, on every material through its `MaterialState`, with `side()`/`sideMut()`
  on `MeshBasicMaterial` and `MeshStandardMaterial`. Each pipeline culls as three.js r187's WebGPU backend's
  `_getPrimitiveState` (`WebGPUPipelineUtils.js`): none under `Double`, else the back faces, the front face's winding
  flipped under `Back` and for a mirrored mesh, the two flipping it back. On the face drawn the normal faces the camera:
  `normalWorld()` is negated under `Back` and, under `Double`, by `faceDirection()`, as three.js's `negateOnBackSide`
  (`Normal.js`). `faceDirection()` is a node, as TSL's: 1 on a front face and -1 on a back one, -1 throughout under
  `Back`, and 1 in the vertex stage, as `FrontFacingNode` answers there. It is refused inside a shader function, which
  the fragment stage's builtin does not reach. A material's general form culls by its side, its fragment stage
  discarding the face the side leaves out. **Found on the way, and fixed:** two `lit()` sums handed on by `varying()`
  shared one varying when their terms differed, since a light sum's shape was empty, so a material lighting two models in
  the vertex stage drew the first twice. Its shape now carries its term. 40 cases. 23 were refused by kama check first;
  with the API alone, before the renderer read a side, 8 of them failed and 15 passed, both forms then drawing every side
  as Front. 8 more, `faceDirection()`'s, `normalWorld()`'s in the vertex stage and the refusal, were green on their
  first run. `MaterialState`'s 2 were refused first, and the light sums' case was red first. 6 were written to catch
  mutations that had survived: the general form's mirrored room under `DoubleSide` (5) and `faceDirection()` never a let.
  48 mutations: 47 caught, three only after their cases were sharpened or added, and one on its rerun, by the case that
  reaches it. One is shown equivalent: the side node's own shape. A shape is read only against another varying's source,
  every side node is `normalWorld()`'s with one shape, and once a light sum's shape carries its term the side node was
  the only other kind written with no text. Natively on 0.9.1152, in debug: 793 cases, none failed. The cube's web code
  is 1,113 B more on 0.9.1136, against aa6f9e1 measured there at the record's 191,727 B, and 931 B more on 0.9.1152,
  recorded with its reason and traced by function: the WGSL builder's side handling and the normal's side node, most of
  it. Nothing in kyoten or its games implements `Material`, so the contract's change breaks none of them. `.siblings`
  stays at ef0c73e, since kyoten's games draw nothing double-sided yet.
- **2026-12-14, the owner: a geometry with no normals is shaded flat while it is drawn, as three.js r187's** (asked
  before step 1d's vertex colours and flat normals; the owner first: "I'm not sure I understand the problem and
  tradeoffs... it sounds like you did a survey of the others? is three.js solution better than bevy and what do the
  others do?", and, once the two ways were explained with the peers in a table, "While drawing (Recommended)"). glTF 2.0
  (Khronos' `Specification.adoc`, `main` at 5fee798): "When normals are not specified, the mesh primitive has implicit
  flat normals", and "Flat normals mean that there is only one normal vector value per rendered triangle. Depending on
  the mesh primitive connectivity, precomputing flat normals could require increasing the number of vertices and
  reassembling the mesh primitive." The entry on what the loader core draws lists "flat normals where none are given"
  and does not say where they are made. **`flatShading` joins `MaterialState`, false by default as three.js's, and a
  geometry with no `normal` attribute is flat whatever the flag says. The fragment stage takes the normal from the
  derivatives of the surface's position, so no vertex is added and an index is kept.** What the others do, each read at
  source on 2026-12-14:
  - three.js r187 works it out while drawing:
    - `isFlatShading() { return this.material.flatShading === true || this.geometry.hasAttribute( 'normal' ) === false;
      }` (`src/nodes/core/NodeBuilder.js`);
    - `normalFlat = positionView.dFdx().cross( positionView.dFdy() ).normalize()`, and in `normalView`,
      `if ( builder.isFlatShading() !== true ) { node = negateOnBackSide( node ); }` (`src/nodes/accessors/Normal.js`);
    - its WGSL writes `dFdy` as `- dpdy` (`src/renderers/webgpu/nodes/WGSLNodeBuilder.js`);
    - `this.flatShading = false`, "Whether the material is rendered with flat shading or not", is
      `MeshStandardMaterial`'s, `MeshPhongMaterial`'s, `MeshLambertMaterial`'s and `MeshNormalMaterial`'s, and not
      `MeshBasicMaterial`'s;
    - its `GLTFLoader` sets it on a clone as well: `const useFlatShading = geometry.attributes.normal === undefined;`.
  - Bevy rewrites the mesh at load (`main` at 477989b, `crates/bevy_gltf/src/loader/mod.rs`):
    `mesh.duplicate_vertices(); mesh.compute_flat_normals();`, logging "Missing vertex normals in indexed geometry,
    computing them as flat. Vertex count increased from {} to {}".
  - Filament's gltfio generates them into the vertex buffer at load (`main` at be3e59c,
    `libs/gltfio/src/AssetLoader.cpp`): "If the model is lit but does not have normals, we'll need to generate flat
    normals."
  - Unity's glTFast smooths (`main` at fdb5805, `Runtime/Scripts/MeshGenerator.cs`): `msh.RecalculateNormals()`, of
    which Unity's reference says "Normals are calculated from all shared vertices", where glTF says flat.
  - Godot's `modules/gltf/gltf_document.cpp` generates none (`master` at 1c0ed85).
  - Unreal's was not read.

  **Why three.js's way:** both draw the same picture. This one adds no vertex at a level's scale. It lights a geometry a
  program builds with no normals, which the other leaves black. Code that sets three.js's `flatShading` ports as
  written. It costs a few instructions a fragment, and one more compiled form of a material that draws both kinds of
  geometry. A level's import can still bake normals if a measurement asks. **Rejected:** the mesh rewritten at load,
  Bevy's and Filament's way, a vertex for each corner of each triangle.
- **2026-12-14, the owner: vertex colours take a material's `vertexColors`, off by default, as three.js's** (asked with
  the question above; the owner first: "same question here... how does it compare to the rest?", then "A switch, off by
  default (Recommended)"). glTF 2.0 (5fee798): "If a mesh primitive specifies a vertex color using the `COLOR_0`
  attribute semantic name, its per-vertex values are interpolated across topology primitives and used as an extra
  multiplier for the base color value. Vertex colors that use the `COLOR_0` attribute semantic name are encoded with
  the linear transfer function, i.e., their values are used as is", and "When a `COLOR_n` attribute uses an accessor of
  the `"VEC3"` type, its alpha component is assumed to have a value of 1.0." **`vertexColors` joins `MaterialState`,
  false by default, with `vertexColors()`/`vertexColorsMut()` on the library's materials. With it on, a material's
  colour is multiplied by its geometry's `color`, where it has one. `vertexColor()` is the node, TSL's, white where a
  geometry has none. The glTF loader turns it on for a primitive with `COLOR_0`, on a variant of the file's material
  kept per flags.** What the others do, each read at source on 2026-12-14:
  - three.js r187 has the switch, and its loader sets it:
    - `this.vertexColors = false;`, "If set to `true`, vertex colors should be used. The engine supports RGB and RGBA
      vertex colors depending on whether a three (RGB) or four (RGBA) component color buffer attribute is used"
      (`src/materials/Material.js`);
    - `if ( this.vertexColors === true && geometry.hasAttribute( 'color' ) ) { vertexColorNode = vertexColor(); }`, then
      `colorNode = colorNode.mul( vertexColorNode );` (`src/materials/nodes/NodeMaterial.js`);
    - `VertexColorNode` answers a constant where the geometry has none: "Vertex color fallback should be white";
    - `GLTFLoader.assignFinalMaterial`: `const useVertexColors = geometry.attributes.color !== undefined;`, a clone
      cached under `'ClonedMaterial:' + material.uuid + ':'` and its flags, and `if ( useVertexColors )
      cachedMaterial.vertexColors = true;`.
  - Godot has the switch, and its importer sets it (1c0ed85): `BaseMaterial3D`'s `vertex_color_use_as_albedo`, default
    false, "If true, the vertex color is used as albedo color" (`doc/classes/BaseMaterial3D.xml`), and in
    `gltf_document.cpp`, under `if (has_vertex_color && base_material.is_valid())`,
    `base_material->set_flag(BaseMaterial3D::FLAG_ALBEDO_FROM_VERTEX_COLOR, true);`.
  - Filament's gltfio keys the material on it (be3e59c): `MaterialKey`'s `bool hasVertexColors : 1;`
    (`libs/gltfio/include/gltfio/MaterialProvider.h`), a material instance cached per file material and that flag,
    `mMaterialInstanceCache.getEntry(&inputMat, vertexColor)`.
  - Bevy has none and always applies them (477989b, `crates/bevy_pbr/src/render/mesh.rs`): `if
    layout.0.contains(Mesh::ATTRIBUTE_COLOR) { shader_defs.push("VERTEX_COLORS".into()); … }`, its pipeline specialized
    by each mesh's vertex layout.
  - Unity's glTFast lists vertex colours as supported, and how was not read. Unreal's was not read.

  **Why the switch:** a loaded file looks the same either way, since each loader applies them. The switch matters for a
  geometry a program builds: code ported from three.js draws the same, and a geometry may carry other data in its
  `color` for its own nodes without being tinted. It is also area 2's rule, that a setting has three.js's default.
  **Rejected:** always applied, Bevy's way.
- **2026-12-14, built: vertex colours, and a material compiled for each vertex layout it draws** (kama-graphics
  705fbd7, its cases sharpened in 06522d5 and c7b91be), as the owner's entry on vertex colours decided, and area 3's
  item 3. `MaterialState.vertexColors`, off by default, with `vertexColors()`/`vertexColorsMut()` on
  `MeshBasicMaterial` and `MeshStandardMaterial`, a change moving `graphVersion()`. On, a library material multiplies
  its colour, the setting or the program's `colorNode`, by its geometry's `color` where it has one, as r187's
  `NodeMaterial.setupDiffuseColor`, and a geometry with none is drawn as with it off. `vertexColor()` is the node,
  TSL's, a vec4, white over a geometry with no colour. `BufferGeometry.vertexLayout()` says which attributes the
  renderer binds beside the positions, a `VertexLayout`: its normal when that is three values a vertex, its colour when
  three or four. A material is compiled once for each graph and each layout it draws, `MaterialGpu` keeping a form for
  each. The vertex stage takes the normal (location 1) and the colour (location 2) only where a node reads one and the
  geometry has it, as r187 takes an attribute where a node uses it; a pipeline's vertex buffers are those, and each
  draw binds its own. `NodeBuilder.hasGeometryAttribute(name:)` answers for the geometry compiled for, as TSL's. A kept
  draw is found again when its geometry's layout changes, so a colour set or deleted after a render is drawn by the
  next. The general form and the stand-in are compiled for a layout the same way, and two layouts a material compiles
  to the same WGSL for share one pair of pipelines. **Settled at the step, for the owner to object to:**
  - the colour is uploaded as four floats a vertex, a colour of three values taking an alpha of 1, until step 2 binds
    WebGPU's own formats;
  - a geometry with no normal binds none, where step 1a bound zeros;
  - an attribute read that the geometry does not have is a constant, as r187's: `vec4f(1.0)` for the colour, and
    `vec3f(0.0, 1.0, 0.0)` for the normal, which the builder's `warnings()` say and the renderer reports once as
    `GraphicsErrorKind::Material`, the mesh drawn all the same, where r187 warns. One the renderer binds of no geometry
    is zeros of its type, warned of too, which was invalid WGSL before;
  - a shader function named `color` is refused, since the vertex stage's colour input would hide it;
  - a material's WGSL no longer takes a normal where it reads none, so five held texts drop the input.

  60 cases: 52 with the code, of which the file was refused by kama check first, 50 then passing on their first run and
  two failing for their own fault; six more written from reading the code before the mutations ran; and two for a
  survivor. 76 mutations run on 06522d5: 72 caught. One kama refused to compile, was written again and is caught. Two
  survived for want of a case, neither an equivalent, and each is caught by the cases since written for it: a kept
  draw that does not keep its layout (c7b91be), and a stand-in found for one layout and handed every layout
  (d686865). Each drew a mesh with a pipeline of another layout, a buffer of the draw before still bound. One is shown
  equivalent: the stand-in's entry not kept through a render, which costs a search a draw and finds the same entry,
  since the stand-in's general form is found by its WGSL. Natively on 0.9.1152, in debug: 851 cases at 06522d5, none
  failed (793 before), and CI green there on its three legs. The cube's web code is 3,032 B more on 0.9.1136 and on
  0.9.1126, CI's, against c6f2ade at the record's 192,840 B, recorded with its reason and traced by function: the
  colours' upload and each buffer but the positions' optional, the renderer's draws by layout, and the builder's
  inputs written by what is read.
- **2026-12-14, built: flat shading** (kama-graphics d686865), as the owner's entry on a geometry with no normals
  decided. `MaterialState.flatShading`, off by default, with `flatShading()`/`flatShadingMut()` on
  `MeshStandardMaterial`, a change moving `graphVersion()`; `MeshBasicMaterial`, which reads no normal, has none, as
  three.js's. A surface is shaded flat when the flag is on or its geometry has no normal, as r187's
  `isFlatShading()`. The mesh's vertices and its index stay as they are, and no normal is read of it or bound. The
  nodes: `normalFlat()`, TSL's, `normalize(cross(dFdx(positionWorld()), dFdy(positionWorld())))`; `cross(a:, b:)`;
  and `dFdx(v:)` and `dFdy(v:)` on any float type, written `dpdx(v)` and `(-dpdy(v))`, as r187's WGSL builder writes
  `dFdy`. `normalWorld()` is a node the builder resolves: in the fragment stage of a surface shaded flat it is
  `normalFlat()`, not negated on a back face, as r187's `normalView` reads `builder.isFlatShading()`, and elsewhere
  the vertices' normal as before. So `Side::Back` and `Side::Double` light a face seen from behind as one seen from
  the front. A lit material writes the face's normal once, a `let` before its loop over the lights, so the
  derivatives stay in uniform control flow. `NodeBuilder.drawing(settings:, state:, layout:)` makes a builder for a
  material's state over a geometry's layout, in place of the renderer's friend grant, and `isFlatShading()` answers as
  TSL's. A derivative taken in the vertex stage is refused, and so is a shader function that takes one, itself or by a
  function it calls, called there. **Settled at the step, for the owner to object to:**
  - the face's normal is taken in world space, where TSL takes it in view space and turns it to world space: the same
    vector, since a rotation keeps a cross product;
  - a lit material over a geometry with no normals no longer reads `(0, 1, 0)` and reports nothing, since it reads no
    normal. Only a program's own `normalLocal()`, or `normalWorld()` in its vertex stage, still does;
  - a program's own material lit by `normalWorld()` is shaded flat by its `state()` and its geometry, as the
    library's are, and the stand-in over a geometry with no normals is flat too;
  - the builder's ctor is public, so a case, or a program, can ask what a material compiles to for a state and a
    layout.

  46 cases, lit by one sun and read back: a quad with no normals held to the same quad with its normals; a roof of two
  faces whose ridge's normals are averaged, each face lit by its own normal under the flag and smooth without it, still
  drawn through its index; wound away under `Double` and `Back`, and mirrored; the flag changed after a render; and the
  general form. The file was refused by kama check first; 36 of the first 37 then passed on their first run and one
  failed for its own arithmetic, `info()`'s triangles counting both passes. Nine were written after their code, six of
  them from reading it for the mutations to run, which also took two cases out of the builder that nothing could
  reach. 35 mutations run on d686865, each caught. One more is shown equivalent and was not run: the stage a surface
  normal is resolved for read from the scope it is written in, the same stage since a surface normal under a light sum
  is hoisted to its stage's scope. Natively on 0.9.1152, in debug: 897 cases, none failed. The cube's web code is
  733 B more on 0.9.1136 and on 0.9.1126, against 06522d5 at the record's 195,872 B, recorded with its reason and
  traced by function: the WGSL builder's two new kinds of node, most of it.
- **2026-12-14, built: strips and fans made triangles** (kama-graphics 28ef7de, a case for a mutation in 4e65dac),
  FIRST-SLICE's "strips and fans drawn as triangles". `toTrianglesDrawMode(geometry:, drawMode:)` and
  `TrianglesDrawMode { Triangles, TriangleStrip, TriangleFan }`, as three.js r187's
  `BufferGeometryUtils.toTrianglesDrawMode`, read at source ("The conversion only rewrites the index, so the geometry is
  modified in place and returned"), and its three draw modes, glTF's primitive modes 4, 5 and 6: the renderer draws
  triangles alone, as WebGPU has no fan. With no index one is made of the vertices in order. A fan's triangles are
  (0, i, i + 1); a strip's are (i, i + 1, i + 2), and (i + 2, i + 1, i) for an odd i, so each keeps the winding of the
  first. The groups are cleared, as r187's `clearGroups()`, fewer than three vertices leave an empty index, and
  `Triangles` leaves the geometry as it is. `BufferGeometry.getIndex()` is the index in its type, three.js's, and panics
  with none, as `getAttribute(name:)` does with no such attribute. **Settled at the step, for the owner to object to:**
  - an index keeps the type it came in, where r187's `setIndex` of an array makes a uint16 or a uint32 one by its
    largest value (`arrayNeedsUint32`, `if ( array[ i ] >= 65535 ) return true;`). An index made of vertices in order
    follows r187: uint16, and uint32 from 65,536 vertices;
  - it is a free function taking the geometry by `ref` and returning nothing, where three.js's returns the geometry it
    changed;
  - `Triangles`, and a geometry with no position and no index, are left as they are silently, where three.js warns of
    the first and logs an error for the second.

  17 cases, 15 with no GPU and two on it, a strip and a fan of four triangles each drawn under `Side::Front`, so a
  flipped odd triangle would be culled: `getIndex()`; the index of a strip of five and of six and a fan of five, with
  no index and through one; uint8, uint16 and uint32 indices kept, the last read exactly past 2^24; 65,535 vertices in
  order making a uint16 index and 65,536 a uint32 one; triangles left as they are; groups cleared and `version()`
  moved; three vertices and fewer; a geometry with no position and no index left as it is, and one with an index and
  no position made triangles through its index. 34 mutations run on 28ef7de: 28 caught by a case;
  four by a trap that ends the run before its tally, an index read past its end or a value that does not fit uint16,
  which the gate fails; one survived for want of a case and is caught by the case since written for it (4e65dac); and
  one survives, said plainly: `getIndex()`'s panic with no index taken out, since a panic ends the program and no case
  in it can hold one, as for `getAttribute(name:)`. Natively on 0.9.1152, in debug: 916 cases, none failed (899
  before). **Found on the way: a web-size record
  moves with a file's line numbers** (KAMA_GAPS' KY-87). The cube's web code is 377 B more on 0.9.1136 and on
  0.9.1126 and 13 B less on 0.9.1152, with no code added to the cube, which calls none of this: before brotli its wasm
  is the same 580,801 B, every function and data segment the size it was, and 166 bytes differ, 67 line constants and
  one `file:line` string, since a release build carries each trap's source line and `geometry.kama` gained 75 lines.
  It is recorded with that reason. So a raise of some hundreds of bytes is read against the two builds compared
  function by function before it is taken as growth, as this one was. Nothing in kyoten or its games calls any of the
  three pieces yet: the engine checks on the checkout, and `.siblings` stays at ef0c73e.
- **2026-12-14, fixed: the WGSL compiler's walk of a graph** (kama-graphics a00c446 and e76871b, two cases for mutations
  in 81179f3), found when CI on d686865, flat shading, was red on macOS: the tests' debug web build in Firefox and in
  Chrome for Testing ended before its GPU cases, its release build passing. This machine's gate on 28ef7de gave the
  cause, in the pinned Firefox: "Stack overflow detected. You can try increasing -sSTACK_SIZE (currently set to
  262144)", inside `Renderer.compile`. The builder writes a graph a call a nested node, and a debug build gives every
  temporary of a function its own place in its frame: its one function writing every kind of node took about 3.9 KB,
  about 4.4 KB a level with its caller, and the pipeline-cache cases' own material, 40 to 52 values summed, goes about
  50 levels deep, which flat shading's two new kinds of node pushed past what the tests leave of the web's 256 KiB; the
  library's own materials go 15 levels deep at most, measured since on every compile the tests make. Now each kind is
  written by a function of its own, and the walk has one call that goes deeper, 384 B a level as read from the debug
  wasm's frames (a00c446). CI on a00c446 is green on its three legs, and on 81179f3, after the second fix. On the way a
  second fault was found, older: four of the builder's walks looked into a node once for each way it was reached, so a
  graph whose every node is read twice by the next took 2^n steps at n levels, and one of 16 such rounds did not compile
  in 20 seconds: a value's shape, taken for a varying; whether a shader function the vertex stage calls samples or takes
  a derivative; the parts of a light's term; and a shader function reached through a call its own body also reads. Each
  now looks into a node once, by its identity (e76871b), each walk taking no more of the stack a level than the main
  one. Every message and every WGSL text the cases held is as it was.

  **A stopgap, said plainly, and a question for the owner.** The walk still goes a level deeper a node, so a graph
  nested past what the stack takes overflows it in place of a refusal in words: 256 operations deep is held by a case on
  the web's 256 KiB stack in a debug build, and a probe compiled 512 there and overflowed at 768. What replaces it is
  the owner's to decide: a compile that refuses a graph past a stated depth, measured without recursion, or a walk with
  no recursion, which takes any depth the heap does. three.js r187 walks as this builder does, read at source
  (`src/nodes/core/Node.js`): each child is built by a call, `childNode.build( builder, this )`, descending once a node
  (`if ( usageCount === 1 )`) and keeping a node's text (`nodeData.snippet`), and it guards a loop, "Node: Recursion
  detected.", but no depth: neither `Node.js` nor `NodeBuilder.js` checks one.

  Ten cases: a graph nested 256 operations deep, each of its 128 rounds a `let`, seen to overflow the stack on the debug
  web build before a00c446; the same graph handed on by `varying()`, through a shader function as deep called in the
  vertex stage, and in a lighting model's term, and 32 shader functions each reading in its body the call it is also
  handed, each seen to hang natively before e76871b; and three passing on their first run, from reading the code for its
  mutations: one derivative and one sample, each read by the bodies of two shader functions the vertex stage calls, each
  function refused by its name, and a light sum read by both stages, each stage's parts before its loop its own; and two
  for mutations that survived, two varyings of one value told apart by the member they read and by the built-in they
  call (81179f3). Six of their modules are compiled by each leg's GPU too, 16 lines of the tally. 56 mutations run on
  e76871b, across both commits' code: 38 caught by a case; 11 by a hang, a walk made to look into a node again, a let
  left unnamed or a varying walked in its stage; two by a trap that ends the run before its tally; and five survived.
  Two survived for want of a case, a member's name and a call's dropped from a varying's shape, which no case had held
  since 0.1.0's `shapeOf`, and each is caught by its case. Three are shown equivalent: a surface normal's node walked a
  second time into a part nothing reads, every effect of a walk taken once; a unary's shape without its operator, `-`
  being the one a node can carry; and nothing written between two arguments' shapes, each already written `#` and its
  number. Natively on 0.9.1152, in debug: 932 cases, none failed (916 before); on the web in the pinned Firefox, debug,
  975 at e76871b. The cube's web code is 980 B more at a00c446 and 316 B less at e76871b, 664 B more in all, on 0.9.1136
  and on 0.9.1126, recorded with each reason.

  **Found on the way, not fixed:** a program's own `Expr`, made with `Expr.make`, of a kind that takes arguments, a
  binary among them, panics the compile with an index out of bounds, as it did in 0.1.0, where a sample with no
  coordinate is refused in words (a probe on the web build, this session's scratchpad).

  **Fixed on 2026-12-16** (kama-graphics fea8287, its SPEC § The compiler's refusals): each such node is refused in
  words, the kind's label with the arguments it takes and has, and a program's own call names no shader function.
  `shapedWell(e:)` is one comparison a node, asked where the compile first meets one and reads an argument by its place,
  and the words are built only for a node refused. 12 cases, seen red first; 944 cases natively in debug on 0.9.1126,
  none failed. 17 mutations: 15 caught, and two shown equivalent, a node taking more arguments than its kind, which
  nothing outside the package can make since only the library gives a node its arguments, and a node refused written as
  nothing, since a refused module is never handed on. The cube's web code 1,041 B more, recorded with its reason.
- **2026-12-16, the owner: no graph is refused for its depth; the WGSL compiler writes what every browser parses, frees
  and walks a graph of any depth, and refuses only what a browser would refuse** (kama-graphics, GFX-2's first part;
  the question its entry of 2026-12-14 on the compiler's walk left). Asked whether the compiler should refuse a graph
  past a stated depth, the owner answered: "I'm doubting any refuse past a certain depth? can we check the peers? what
  is the practical depth? ... I don't want to arbitrarily refuse things without research", then "I don't mind having
  sane limits assuming we understand worst case real world usage. not just our test materials", and "I do like the idea
  of kama being safer than alternatives and catching things at compile time if possible". On the five parts below: "If
  this is the production grade answer and it is reproducible, clean and safe it sounds like yes".

  **The problem, in two limits.** The browsers' WGSL parsers recurse, and each refuses text nested past a depth of its
  own; the compiler writes a value read once inside the expression that reads it, one more level of parentheses a
  node, so a long chain of such values is refused there. And the compiler itself, and the freeing of a graph, recurse a
  level a node, so a deep enough graph overflows the stack: a crash, where a refusal would say why.

  **What was measured** (2026-12-14 and 15, this machine; a chain of `x + 0.25` written n times, each one more level,
  compiled by each leg's GPU through an instrumented build of kama-graphics e76871b): the pinned Chrome for Testing
  157, through Tint, compiles 126 parentheses inside a function's braces and refuses 127, "maximum parser recursive
  depth reached"; the pinned Firefox 160, through naga, compiles 192 and refuses 198, "internal WGSL front end error",
  193 to 197 untried; native wgpu-native v29 compiled 402, the longest tried. **Read at source:** Tint
  (`src/tint/lang/wgsl/reader/parser/parser.cc`, `constexpr uint32_t kMaxParseDepth = 128;`, counted at every block
  `sync()` opens, braces, parentheses and calls alike, and at a unary operator; its resolver refuses an expression tree
  past `kMaxExpressionDepth = 512U`, "reached max expression depth of 512"); naga (`front/wgsl/parse/mod.rs`,
  `track_recursion`: `if self.recursion_depth >= 200`, "Parser recursion limit exceeded"); and WebKit, Safari's, at
  `3a4560452f` (`Source/WebGPU/WGSL/Parser.cpp`, `CHECK_RECURSION()`, `if (m_parseDepth > 128) FAIL("maximum parser
  recursive depth reached")`, counted at each statement, each unary expression and each argument list, so a call
  costs two levels: its argument list and the argument in it). The WGSL spec's § Limits promises no expression depth at
  all, only "Maximum nesting depth of brace-enclosed statements in a function", 127, and "A WGSL implementation should
  issue an error if it does not support a shader that goes beyond the specified limits." **The compiler's own
  capacity**, on kama 0.9.1126: its walk about 620 levels on the debug web build, about 990 on the release one, where
  past it the run ends in "memory access out of bounds", 8,192 to 16,384 natively in debug and 16,384 to 32,768 in
  release; freeing a chain about 3,250 nodes deep on the debug web build ("Stack overflow! Stack cookie has been
  overwritten"), about 7,800 on the release one ("Maximum call stack size exceeded"), 16,000 to 64,000 natively in debug
  and 64,000 to 256,000 in release; and a compile's time grows with the square of the graph's nodes, every lookup of a
  node met scanning a list: 2,000 rounds of `x * x + 0.25` 0.02 s and 4,000 0.10 s natively in release, 1,000 0.04 s and
  2,000 0.15 s in debug.

  **The practical depth.** The library's materials walk 15 levels deep at most and nest 13 as Tint counts and 16 as
  WebKit counts; the tests' own go 19, and the pipeline-cache cases' sums of 40 to 52 values 43 to 54. Written by hand,
  shaders stay shallow: the Go port of naga found the deepest expression in 23,000 test shaders, naga's, Tint's and two
  engines', at 72 (gogpu/naga#166). Built by code in a loop, a graph is as deep as the loop, and three programs have
  shipped one a browser refused: a three.js app's depth of field over 13 × 13 tiles built `max()` nested 169 deep,
  which Chrome refused on every desktop WebGPU start until the value was put in a variable, 171 levels down to 2
  (mdugue/bridge#283); Midway's ocean shader on ThreeNative's engine was refused by Safari, "maximum parser recursive
  depth reached", and its WGSL emitter now binds a value read once to a `let` once it nests past 32, counted as WebKit
  counts, its test holding each module to 64, "half of WebKit's 128, room for the statements around it"
  (ThreeNativeHQ/threenative-engine#915); and a WebGPU game port's packs held modules 179 and 180 deep, which naga
  accepted and Tint refused (PlayGreg6Web/playGreg6web#2591). So the worst case has no ceiling: a 25 × 25 kernel
  unrolled is 625 levels, and kyoten's graphs will often be written by code, an agent's among it.

  **The peers,** read at source, refuse none by depth: three.js r187 recurses (`childNode.build( builder, this )`),
  checking a loop and no depth; Godot's visual shaders (`shader_graph.cpp` `write_node`, at 2940f795), Unity's Shader
  Graph (`DepthFirstCollectNodesFromNode`, at 09e812d2) and Babylon.js' node material (`build`, at c867f4df) recurse;
  Blender (at a6a89852) walks an explicit stack in a topological order; and the last four each write every node's
  output to a local of its own, so their WGSL, HLSL or GLSL stays flat.

  **Decided, in five parts, built in this order, each test-first in kama-graphics:**
  1. **Freeing a node frees the graph below it from a to-do list,** not by recursion. Before a handle an `Expr` held is
     let go, the node's own arguments, and a call's shader function, whose body and values it takes the same way, are
     taken into the list; a `Weak` taken first says, by not upgrading after, whether the node went, and the arguments
     of one still held elsewhere are put back. kama's `Shared` says nowhere whether a handle is the last, as Rust's
     `Rc::into_inner` does, which would make it one step: a gap for KAMA_GAPS with its repro.
  2. **The compiler finds a node it has met by its identity in a hash map,** so a compile's time grows with the graph's
     size, not its square.
  3. **The compiler's walks keep their own stack,** so a graph is as deep as the heap takes: counting a scope's uses,
     a value's shape, whether it depends on a light, takes a derivative or samples, and writing the WGSL, a shader
     function reached inside a call compiled the same way. The WGSL is byte for byte what it was.
  4. **A value read once whose WGSL would nest past 32 levels, counted as WebKit counts** (a call two, a parenthesis,
     an index and a unary operator one each), **is written as a `let`,** as a value read twice is. ThreeNative's rule
     and number: 32 is half the 64 a statement keeps under WebKit's 128 with the statements around it, and Tint counts
     no construct higher, so every browser parses what the compiler writes. The library's materials nest 16 at most,
     so their WGSL does not change.
  5. **Each module the compiler writes is counted as Tint and WebKit count before it is handed on,** and one a browser
     would refuse, past Tint's 127 as measured or WebKit's 128 as read, is refused by the compile, its line named, on
     every platform: natively too, where wgpu took 402, so a shader that only a Safari player would see refused is
     seen on the developer's own machine. It refuses what a browser would refuse, never a graph's depth.

  **Rejected:** a stated depth, refused in words: on the debug web build a game's own frame, up to the 64 KiB kyoten's
  frame guard allows, leaves the walk about 450 levels by arithmetic, so a safe limit would sit at 256 to 384, 1.5 to
  2 times what shipped programs reached; and a local for every node, as Godot, Unity, Babylon.js and Blender write,
  flat always, but every material's WGSL rewritten and longer, where part 4 changes none written today.

  **Not yet verified:** WebKit's count is read, not run, since Safari has no headless mode. A page on the Mac whose
  modules sit one level either side of WebKit's limit, a chain of operators and a chain of calls, confirms it, in a
  short numbered block of the owner's time at a session's start.
  - **Part 1 built the same day** (kama-graphics 93aacf0, and b02810f's two cases for its mutations; its SPEC § Typed
    nodes): a node's destructor frees all below it from a to-do list. For each handle taken off the list a `Weak` is
    taken, the node's arguments and function swapped out into locals, the handle let go and the `Weak` asked to upgrade:
    `None` says the node went, and what it held joins the list; `Some` says another holder keeps it, and its handles are
    swapped back. A shader function's values and body go the same way, with no list and no destructor of its own.
    kama's `Shared` cannot say whether a handle is the last, as Rust's `Rc::into_inner` does, whose own documentation
    frees a linked list in this loop: KY-88, its repro dying of the stack at 100,000 links natively in debug. Five
    cases: a chain 300,000 deep; 50,000 shader functions, each called only in the body of the next; a function whose
    body is 300,000 deep, held at the last by the program alone; 50,000 functions, each holding the call of the one
    before as a value handed to it after its own call, so only it holds the value; and a function its two calls alone
    hold, which keeps its values and body when one call goes and is written as before. The first three were seen red
    first natively in debug, each a segfault. 21 mutations, each caught: 17 by the first three cases, and four that
    had survived them by the last two, among them a node's own function let go at the end of its destructor rather
    than from the list, first taken for equivalent, which a chain through values frees a node at a time. The tests' web
    build grows its memory, as the cube's and every game's on kyoten do. Natively in debug on 0.9.1126: 949 cases, none
    failed (944 before); on the debug web build in the pinned Firefox, 992 at 93aacf0. The cube's web code 2,000 B
    more, recorded with its reason: the destructor and its helpers, and the JS's end of static data moved.
  - **Part 2 built the same day** (kama-graphics a2f5a9c, and 4554b61's two cases for its mutations; its SPEC § The
    compiler and § Tests): a compile's time grows
    with its graph's size. Every shape of graph compiled in its square before: natively in debug, 8,000 parts took
    1.7 s summed once, 4.3 s read twice, a let each, 3.8 s through a varying, 3.2 s as the body of a function the vertex
    stage calls, 2.0 s as 8,000 functions and 3.9 s as a lighting model's term, four times as long for each doubling;
    now 25 to 50 ms. The compiler looked through all it had met for each node it met: a scope's uses, a node's shape and
    a shape's text, whether a node takes a derivative, samples or depends on a light, the parts looked into, the
    varyings, the functions reached and their names, the built-ins called and the problems said. Each is now found in a
    hash map, `Map<usize, isize>` by a node's or a function's identity and `Map<string, isize>` by a text, two types so
    the web build carries two. And each let and each function copied all the WGSL written before it, as kama's `string`
    is immutable and `a = a + b` copies `a` (40,000 appends took 3.7 s, doubling them 4.7 times as long): the lets, the
    loops' and the module's head are written into one `Formatter`, the prelude's text that grows in place, and the
    functions' texts, already kept one by one, are written once when the module is put together. The WGSL is byte for
    byte what it was, every case that holds a module's text unchanged. **Settled at the step, for the owner to object
    to:** the six cases hold a compile's growth by timing it, as nothing else can see it. Each compiles a graph of
    32,000 parts and 32 graphs of 1,000, the same parts in all, each side timed as one interval and the fastest of
    three runs taken in turn, and holds the large to under 6 times the small: the ratio is the machine's own, so a slow
    leg and a fast one are held alike, a browser's millisecond clock reads both sides alike, and 6 sits far from both
    what was measured, 0.99 to 1.33 natively and in both pinned browsers, debug and release, and the 29 to 33 the old
    code took (its large graph 29 to 67 s; a first form, 16,000 parts against 16 of 1,000, bound 3, measured 14 to 19
    on the old code and 2.0 once in Firefox's release build while another session's build ran, so the cases were
    widened). Each balanced, log2 of its parts deep,
    so part 3's walk depth is no part of it: parts read once, read twice, through a varying, as a vertex-stage
    function's body, a function a part, and a lighting model's term. Each seen red first on the old code; they add
    about 5 s to the native debug run. Natively in debug on 0.9.1126: 955 cases, none failed; on the debug web build
    in the pinned Firefox, 1,000; CI green on Linux, Windows and macOS. 26 mutations: 22 caught as written, 2 by ending
    the run and 3 by never ending among them, and 2 caught by 4554b61's cases, each green on a2f5a9c and red under its
    mutation. One brought back each let copying all the lets before it: a memcpy, it took only 4 times as long over
    lets of 30 bytes, so the parts read twice read a setting of a 119-letter name, each let long beside the compile's
    work on its node, and it takes 20 times. The other kept whether a node samples one place early, which no case's
    graph could show, since each read a sample after a node that samples too: a program's own sample read by two
    functions' bodies, each after a parameter, has each function refused. 2 were shown equivalent: a node's varying not
    kept by the node, which its source's shape finds again, and every shape numbered one more, which keeps each apart.
    The cube's web code 648 B more, recorded with its reason.
  - **Part 3 built the same day** (kama-graphics 7a44954, and 4f506ca's two cases for its mutations; its SPEC § The
    compiler and § Tests): the compiler's walks keep their own stack, so a graph is as deep as the heap takes. Each went
    a level of the program's stack for each nested node, the measurements above. Each now keeps the nodes still to do on
    a list of its own: counting a scope's uses and the parts of a loop's term that depend on no light, one loop, each
    node beside what is done with it; numbering a node's shape once its arguments' are; asking whether a node reads a
    light, takes a derivative or samples, one walk over an `Answers` for each question; and writing the WGSL, a step
    entering a node, leaving it, reaching a shader function or ending one, a function's body written in a scope of its
    own, swapped in with `std::memory::swap` and back at its end, so functions are still written once, callees first,
    before the call's arguments. Five cases, seen red first natively in debug, each a segfault: 100,000 rounds of `x * x
    + 0.25`, each a `let`, in the fragment stage, through `varying()`, as a vertex-stage function's body and in a
    lighting model's term; and 30,000 shader functions, each calling the next. **The WGSL byte for byte:** every compile
    the suite makes, 1,068 modules and 49 MB of WGSL, dumped on part 2's builder and on this one, each module's and its
    general form's length and hash, its problems and warnings, its lets and the vertex stage's inputs, identical. kama
    0.9.1165's KR-531 refused a first draft that handed one walk its node by `const ref`, the node's handles copied out
    of it. 50 mutations: 45 caught as written, 12 of them by ending the run or never ending it, and one, a caller's
    indent left the function's after a function is written, by 4f506ca's case, a function's result read twice inside the
    loop over the lights, so a let follows it there. 4 were shown equivalent: a sum over the lights not counted as a
    light's, which moves a sum inside a term before the loop, where it is refused in the same words (4f506ca's other
    case holds that refusal for a sum of a model reading no light, which none did); a light looked for in a function's
    body, which changes only a module refused for that light, its problems the same; a part reading no light kept before
    it is counted; and a node's arguments numbered last first, which keeps shapes alike exactly as they were. Natively
    in debug on 0.9.1126: 960 cases, none failed (955 before); on the web in the pinned Firefox, debug and release,
    1,005 each; CI green on Linux, Windows and macOS (4554b61, with part 2's two cases). The cube's web code 2,839 B
    more, recorded with its reason: each walk's loop and its typed lists. **Settled at the step, for the owner to object
    to:** the cases' sizes, 200,000 operations and 30,000 functions, past what any leg's stack held (natively in release
    a walk reached 16,384 to 32,768 levels), so a walk turned back to recursion fails on every leg; and the WGSL's
    sameness proved by the dump, run once beside the suite, which needs the old builder beside the new, where the
    suite's cases hold each module's text it names.
  - **Part 4 built the same day** (kama-graphics ffb13df, and 7b7915e's three cases for its mutations; its SPEC § The
    compiler and § Tests): a value read once whose WGSL would nest past 32 levels, counted as WebKit counts, is a `let`.
    Each part the writing walk keeps carries beside it how deep it nests: `over` returns the depth of what it writes, a
    binary operator one level over its deepest argument, a unary operator two with its parenthesis, a call two, `dpdy`
    four as `(-dpdy(…))`, the normal turned to the face drawn two on a back side and one on both, and a member, a
    varying and a surface's normal none; a leaf's depth is counted from its own text (`objectWorld(object)` two,
    `objects[object].normal` one, `-1.0` one); and a name's none. A node read once past 32 is named as a node read twice
    is. Seventeen cases (`tests/src/nesting.kama`), each module held to 64 levels as WebKit counts and compiled on the
    leg's GPU: 300 rounds of `x + 0.25`, a `let` each 33; 99 nested `sqrt`s and 99 negations, one each 17; at the bound,
    28 rounds inside the stage's `vec3f` and `vec4f` as they are and 29 making the `vec4f` a `let`; a shader function's
    body of 32 rounds returned as it is and one of 33 a `let`; the rounds through `varying()`, and as a lighting model's
    term inside the loop over the lights; and each kind of node at the bound, rounds over it nesting 33 levels, so a
    level more or less for the kind moves the `let`: a negative number, an absent colour's `vec4f(1.0)` and its member,
    the normal on each side, `dFdx` and `dFdy`, and a varying inside a varying's source. The first eight were written
    first and seven seen red, each with no `let`, the eighth, 28 rounds, as written; the nine at the bound came after
    the code, each red on the old compiler. Part 2's case of 32 shader functions, each over the one before, nests 64
    levels, and now takes a `let` in each of `f16` to `f31` and one in the stage: its want is the WGSL the rule writes,
    `f15`'s body held as it is. **Every other module the same:** the suite's 1,107 compiles dumped on part 3's builder
    and on this one over the same tests, 1,060 identical; the 47 that differ are the cases above, each compiled twice,
    and `Overflowing`'s 40 varyings summed, 40 parentheses deep, whose sum at 33 is now a `let`, 15 compiles. 42
    mutations: 37 caught as written, 2 of them by ending the run, and 4 by 7b7915e's cases: a leaf past the bound made a
    `let` too, which a program's own name nesting 40 levels in its text shows, written where it is read as every leaf
    is; a name already written nesting a level where it is read again, which a `let` read twice under 32 rounds shows;
    and, in the count of a leaf's text, a close taking one level whatever it opened and a minus after a name counted as
    a unary operator, which a program's own name closing a call and then nesting 31 parentheses over a subtraction
    shows, none of the library's texts having either. One was shown equivalent: a sample's count, which no graph puts
    near the bound. Natively in debug on 0.9.1126: 993 cases, none failed; on the debug web build in the pinned Firefox
    160 and in Chrome for Testing 157 on the RTX 4090, through Tint, 1,038 each; CI green on Linux, Windows and macOS
    (4f506ca). The cube's web code 354 B more, recorded with its reason: its wasm 1,783 B more before brotli, and some
    of the 354 KY-87's, the same compiler measuring 184,081 to 184,259 B of wasm after brotli as its lines were wrapped,
    its code unchanged. **Settled at the step, for the owner to object to:** the depth kept beside each part and a
    leaf's counted from its text, where ThreeNative's emitter counts each value's whole text (`tooDeep(text)`), so text
    is never read twice; no case for a sample at the bound, since the library samples only inside DFGLUT's body over its
    two parameters, four levels; and a function's body, a varying's source and a stage's colour bound as any value is,
    as ThreeNative's rule binds them, though a `let` for the outermost value gains nothing where nothing is written
    around it (`let n0 = …; return n0;`).
  - **Part 5 built the same day** (kama-graphics c2073ef, and 91f5709's cases for its mutations; its SPEC § The compiler
    and § Tests): each module the compiler writes is counted as Tint and WebKit count it, and one a browser would refuse
    is refused by the compile, its first line past either bound named in `problems()`: "line 13 of the WGSL nests 129
    levels as Chrome's parser counts them (Tint) and 129 as Safari's (WebKit), where each takes 128: return ((((…", the
    line's first 48 characters past its indent. The material draws nothing, on every platform. **The module is read as
    both parsers read it,** in one pass over its text, each open group on a list: its tokens as their lexers take them,
    the longest operator first; its comments, a block comment holding any nested in it, and its blank space, WGSL's past
    ASCII too, counting nothing; and its template lists found by the WGSL spec's template list discovery (§ Template
    Lists, read at gpuweb a2614fdd7c), which Tint's lexer (`lexer.cc`, at Dawn 6072b70) and WebKit's parser run as
    written: a `<` after a name is a candidate, closed by the first `>` at its depth of parentheses and brackets, and a
    `;`, `{`, `:` or an assignment's `=` drops every candidate, a `)`, `]`, `&&` or `||` those at its depth. **The
    counts, as read:** Tint counts a level at each block its `sync()` opens, a brace, a statement, a parenthesis, a
    call's arguments, an index and a template list (`expect_template_arg_block`), and at each unary operator, `--` before
    an operand two, as it splits it; WebKit a level at each statement, unary expression and argument list
    (`CHECK_RECURSION`), so a parenthesis, an index and a unary operator one each and a call two, and its template lists'
    arguments it reads as types, which no level counts, but for an `array`'s count, an expression, one level in
    (`parseArrayType`), a type's own nesting counted apart, to 15 (`CHECK_COMPOSITE_TYPE_NESTING`). Each refuses past 128
    levels: a function's braces and its statement take two, so 126 parentheses returned by a shader function compile and
    127 are refused. **Measured** in the cases' runs in Chrome for Testing 157 on the RTX 4090, through Tint: 127
    parentheses refused, "maximum parser recursive depth reached", as are 127 unary operators and, inside the loop over
    the lights, a term over 125 parentheses where 124 compile; 63 and 64 calls compile, 65 and 66 levels to Tint; and
    modules nesting 128 as Tint counts compile with two and with four template lists open, an array's count inside
    arrays' types, and with a call of no argument innermost, so Tint counts each as read. Thirty-six cases
    (`tests/src/nesting.kama`), each at the bound, a module the compile accepts compiled on each leg's GPU and one
    refused held to its counts: 126 and 127 parentheses; 63 and 64 calls, the 64 refused past WebKit's count alone,
    130; 126 and 127 unary operators; 124 and 125 parentheses in the loop; and the module read token by token: `&&` one
    operator; a block comment holding another, a line comment and WGSL's blank space past ASCII counting nothing; a `<`
    after a number a comparison and one after a name a template list, spaced or not; an array's count a level in as
    WebKit counts, an array's type inside an array's template list none, and a count inside a count one more; calls of
    `f32(`, of a program's own `for_2X(` and of `bitcast<f32>(`, each a call; a refused line's start cut at a character's
    start; and, written for the mutations, each rule of the reading at the bound: a candidate `<` dropped after a number,
    by `<<`, by `||` and by its parentheses' `)`, and kept at a `>` of another depth; `<=`, `>=`, `!=` and `==` each one
    operator; four arrays deep, Tint's count past WebKit's, refused at 129 and 127 after a line WebKit counts 128; a call
    with no argument; an index no call; a unary operator's level lasting past a comment and through a member and ending
    with its operand; `--` two negations; `*` and `&` unary operators; and an array's count's level ending with its
    template list. The first eight were written first, their four refusals seen red, each module accepted. A first
    counter, which read characters, then failed seven of the next eight, each as predicted: it took a number's `<` for a
    template list and a spaced name's not, `&&`'s second `&` for a unary operator and a comment's parentheses for its
    own, and counted no level at an array's count, which a second reading of WebKit's parser found, its template list
    costing no level but its count parsed as an expression. Each later case's counts were worked out from the parsers'
    rules before it ran, and each held. **Every other compile the same:** the suite's 1,153 compiles dumped on part 4's
    builder and on c2073ef's over the same tests, 22 differ, the eleven then refused, each compiled twice, in their
    problems alone; each module's text, general form and lets identical. **94 mutations:** 49 caught as written, one of
    them by kama's own trap on a line's start cut inside a character, and 29 by 91f5709's seventeen cases, each green on
    91f5709 and red under its mutation. Two measured a unary operator at its own token, which its operand's measure
    always equals, and went with their code (91f5709), so a third, an operand not measured by Tint, is caught since.
    Fourteen were shown equivalent: a name's byte past ASCII, which no valid module the compiler writes holds outside a
    comment; `case`, which begins a switch's clause, which neither the compiler nor a program's own name, an
    expression, writes; a number split at its point, its exponent's sign or a hexadecimal's `p`, each part an operand
    or a binary operator at the same level; `->` and `--` read as two operators, the first after a parameter list's `)`,
    the second the two negations it is; a number or a `)` taken as a callee, which WGSL never calls; a `;` and an
    assignment's `=` dropping no candidate, and a drop keeping the depth, where every candidate the compiler's text opens
    is dropped by its parentheses or by its loop's third clause, and a depth kept shifts every candidate alike; a third
    comma in an array's template list, which holds two arguments; and the module's last line, empty after its last line
    feed. Natively in debug on 0.9.1126: 1,049 cases, none failed (1,028 at c2073ef); on the debug web build in the
    pinned Chrome for Testing 157 and Firefox 160, 1,094 each (1,073 at c2073ef); CI green on Linux, Windows and macOS
    (c2073ef). The cube's web code 3,231 B more, then 296 B less, each recorded with its reason: its wasm 9,041 B more
    before brotli, the counter's lexer, its template list discovery and its count. **Settled at the step, for the owner
    to object to:** the module counted and not its general form, whose deep lines are the module's own at the same
    braces and whose others are shallow lines the compiler writes; the problem's words, one problem a module, its first
    line past either bound, counted to its line feed, its start cut at 48 bytes back to a character's start; lines
    numbered at each line feed alone, as an editor shows the module, WGSL's other line breaks, which the compiler never
    writes, read as blank space; `return`, `if`, `for`, `while`, `switch`, `case` and `const_assert` taken as the
    keywords an expression follows, so a `(` after them groups and a `-` negates, and any other name before a `(` a
    call, an attribute's too, a level more to WebKit than it counts on a line the compiler writes shallow; any name
    before a `<` a candidate, as the spec has it, where Tint and WebKit take an identifier or `var`, which differ only on
    text WGSL refuses; and a compound assignment's `=` dropping no candidate, as both lexers have it, where the spec's
    algorithm reads it as an assignment's. **Not yet verified:** WebKit's count, read and not run, which the Mac's Safari
    block confirms, the suite's own modules at WebKit's bound among them.
- **2026-12-16, the owner: the glTF loader refuses a mesh only where it cannot be drawn as the file means it, and draws
  the rest, naming each rule it breaks** (asked before step 1d's second part's last piece, each mesh's primitives; the
  owner first: "what do others do? is option 1 the production answer?", then "Refuse what can't be drawn as meant
  (Recommended)"). glTF-Validator (40a561d, `lib/src/base/mesh.dart`, each issue's severity in `lib/src/errors.dart`)
  reports two kinds of error on a mesh. **Refused, each `Invalid` at its JSON pointer, as the file cannot be drawn as it
  means:** an attribute, an index or a material naming what the file does not have; a primitive's attributes of
  different counts; an index past the last vertex, an index that is not one unsigned integer an item, and an index
  holding its type's largest value, which glTF reserves for primitive restart and WebGL 2 always takes as one; and a mode
  glTF does not have. **Drawn as three.js r187 draws it, and named once:** a normal off unit length, a float colour
  outside 0 to 1, a POSITION without its `min` and `max`, data not aligned to 4 bytes, an attribute name glTF does not
  define (kept lowercased, as three.js's `ATTRIBUTES[ gltfAttributeName ] || gltfAttributeName.toLowerCase()`), an
  accessor of a format glTF does not allow for its attribute, and the validator's warnings. Each is printed once with
  its pointer and the rule, through the fourth part's printing of what the loader does not draw, and kept on the `GLTF`
  result beside that list. **The nodes' refusals stay,** each guarding a node that cannot be drawn as meant: a loop, two
  parents, a rotation off unit length, a matrix beside a translation, rotation or scale. What the others do, each read
  at source on 2026-12-16:
  - three.js r187 refuses nothing on a mesh. `addPrimitiveAttributes` sets each accessor as it is, and `computeBounds`
    warns, `console.warn( 'THREE.GLTFLoader: Missing min/max properties for accessor POSITION.' )`, under "glTF requires
    'min' and 'max', but VRM (which extends glTF) currently ignores that requirement."
  - Unity's glTFast (fdb5805, `GltfImport.cs`) logs a problem with a code and carries on: in a debug build,
    `Logger?.Error(LogCode.AccessorInconsistentUsage, …)`, then `m_AccessorUsage[index] = newUsage;`.
  - Godot (1c0ed85, `modules/gltf/gltf_document.cpp`) refuses the import for a primitive with no POSITION,
    `ERR_FAIL_COND_V(!a.has("POSITION"), ERR_PARSE_ERROR);`, and for an indexed triangle list, "Indexed triangle meshes
    MUST have an index array with a size that is a multiple of 3", which the validator calls a warning.
  - Filament's gltfio (be3e59c, `AssetLoader.cpp`) refuses "Unrecognized vertex semantic", "Invalid vertex attribute
    stride" (a stride not a multiple of 4) and a "Malformed index accessor … indices must be scalar, tightly packed and
    non-sparse", and runs `cgltf_validate` only after decoding Draco or meshopt (`ResourceLoader.cpp`).
  - Bevy (477989b) runs the `gltf` crate's validation by default (`validate: true`), which reads the JSON alone
    (gltf-json 1.4.1, its `main` at 50d6522947, `src/mesh.rs`): a primitive with no POSITION refused, a POSITION with
    no `min` or `max` ("spec: POSITION accessor **must** have `min` and `max` properties defined"), and an attribute
    name it does not know (`_ => Invalid`). `validate: false` turns it off.
  - Unreal's importer was not read.

  **Why:** no peer refuses all that the validator calls an error, each refuses some, and the strictest gives a switch
  that turns it off. A file every peer draws, a VRM avatar among them, loads, and its author still hears what to fix.
  **Rejected:** refusing every error the validator reports, as the nodes do, which refuses files every peer draws; and
  drawing the rest with no word.
- **2026-12-16, the owner: what the glTF loader built is reached by its type, through lists on the `GLTF` result, and
  any object in a scene once kama narrows a contract** (asked with the question above; the owner first: "again what do
  others do that you survey? and what is the production grade general purpose engine solution?", then "Both halves:
  typed lists now, KY-14 for the scene (Recommended)"). A scene's objects are `Shared<Object3D>` and a mesh's material
  a `Shared<Material>`, and kama narrows neither to its type (KY-14, kama's KR-314), so a program could not recolour
  what it loaded. **`GLTF.materials()` gives each of the file's materials as a `Shared<MeshStandardMaterial>`, the
  file's i at i, and `GLTF.meshes()` each of its meshes, each primitive with its `BufferGeometry` and its material,
  shared by every object drawing them, so a change reaches every node that uses it. `meshIndexOf(object:)` and
  `primitiveIndexOf(object:)` say which a scene's object came from, beside `nodeIndexOf`, as three.js's
  `parser.associations` do. A glTF material is one material:** its `vertexColors` is on when a primitive drawing it
  has `COLOR_0`, where three.js draws a copy, since here a geometry with no colour draws as with the flag off. This
  replaces the variant kept per flags in the entry of 2026-12-14 on vertex colours. **The scene's half is kama's:**
  KY-14 gains `@kama/graphics` as a consumer, so any object found in a scene narrows to its type once KR-314 lands.
  What the others do, each read at source on 2026-12-16:
  - Bevy (477989b, `crates/bevy_gltf/src/assets.rs`): `pub struct Gltf` holds `meshes: Vec<Handle<GltfMesh>>`,
    `named_meshes`, `materials: Vec<Handle<GltfMaterial>>`, `named_materials`, `nodes` and `named_nodes` ("All meshes
    loaded from the glTF file"), and its loader spawns each mesh with its typed components,
    `Mesh3d(mesh_handle.clone())`.
  - Godot (1c0ed85, `modules/gltf/gltf_state.h`): `get_meshes()`, `get_materials()`, `get_nodes()`, and
    `get_scene_node(GLTFNodeIndex)`, a `Node *` a script casts.
  - Unity's glTFast (fdb5805, `GltfImport.cs`): `GetMaterial(int index = 0)`, `GetMeshes()` ("Returns all imported
    meshes") and `GetSourceMesh(int meshIndex)`.
  - three.js r187: `parser.getDependency( 'material', index )`, and `parser.associations`, set for each mesh it builds
    as `{ meshes: meshIndex, primitives: i }`; a program narrows an object by `isMesh`, JavaScript having no static type.
  - Unreal was not read.

  **Rejected:** the lists alone, leaving kama unasked; and waiting for KY-14, until which a loaded material cannot be
  changed.
- **2026-12-16, built: each glTF mesh's primitives and each material, step 1d's second part's last piece, its first
  half** (kama-graphics 70c3bdf, its cases sharpened and an index's type checked once in 31dc5a3), as the owner's two
  entries above. `GLTF.materials()` gives each material at the file's index, a `MeshStandardMaterial` of glTF's
  factors, linear through the new `Color.fromLinear(r:, g:, b:)`, as three.js r187's `loadMaterial` makes it;
  `defaultMaterial()` gives glTF's default, r187's `createDefaultMaterial`, one for the file, where a primitive names
  none; and `meshes()` gives each `GLTFMesh`, its name and its `GLTFPrimitive`s, each its `geometry()` of its accessors
  under r187's names (`ATTRIBUTES`, else lowercased), its index, a strip or a fan made triangles through
  `toTrianglesDrawMode`, its `material()` and its `mode()`, a `GLTFMode` of glTF's seven. Primitives of the same
  attributes, index and mode share one geometry, as r187's `primitiveCache`, and a material a primitive with `COLOR_0`
  draws has `vertexColors` on. A mesh is refused only where it cannot be drawn as the file means it, each refusal
  `Invalid` at its JSON pointer, an attribute's name escaped as RFC 6901 escapes it, and the rest is read as three.js
  reads it. **Settled at the step, for the owner to object to:**
  - **a material is refused where a factor has the wrong count of numbers or one is past float32's range, and where
    its `alphaMode` is not one of glTF's three,** as a node's transform of the wrong count or past float32's range is
    refused, and a primitive's mode glTF does not have. The owner's entry named a mesh's refusals and not a material's.
    three.js draws each: r187's `loadMaterial` sets `opacity = array[ 3 ]`, which a factor of three numbers does not
    have, and makes a material whose `alphaMode` is neither `BLEND` nor `MASK` opaque, `transparent = false` and no
    `alphaTest`;
  - **a primitive with no `mode` shares a geometry with one whose mode is 4,** which r187's `createPrimitiveKey`
    tells apart, writing the mode as the file gives it, so it builds the same geometry twice;
  - **an accessor two geometries use is copied into each,** where three.js shares one `BufferAttribute`, until step 2
    binds a buffer of the file's own;
  - **two names three.js names alike are both set, and the later in the file is kept,** as r187 sets each once its
    accessor loads; and **a name is lowered in ASCII alone,** where JavaScript lowers every letter: glTF's own names
    are ASCII;
  - **a point or line primitive is read and kept with its mode, and not yet drawn,** and **a material's alpha,
    `alphaMode` and `alphaCutoff` are read and not drawn,** every material opaque until the renderer draws
    transparency (FEATURES' "Alpha: opaque, mask and blend", planned). The fourth part names both.

  41 cases at 70c3bdf, 40 written first and red as the API they call was missing, and one, a node's mesh naming what the
  file does not have, written after the code and seen red with its check off; four more in 31dc5a3. 52 mutations of
  70c3bdf, each run alone, the code restored byte for byte: 40 caught, 37 by a case and three by a panic that ends the
  run, which the gate fails. 11 missed. Six for want of a case, each given one in 31dc5a3: a geometry's key holding its
  attributes sorted and their accessors; an attribute, `indices` and a `material` naming -1; a `roughnessFactor` past
  float32's range. Four because `setIndex` already refused every index the loader's own check of its type refused, so
  the loader now checks it once, through `setIndex`, in its own words. And a uint8 restart of 254, whose case's words
  the refusal of an index past the last vertex said too: each restart case is now held to the whole message. One did not
  run, its text mistyped. The attributes case reads an attribute only once `hasAttribute` says it is there, so a dropped
  one fails a case rather than ending the run in `getAttribute`'s panic. A second pass on 31dc5a3, 12 mutations, each
  caught, two by a panic. Natively on 0.9.1126 in debug, on the 4090: 1,094 cases, none failed (1,049 before). CI on
  70c3bdf and 31dc5a3 is green on Linux, Windows and macOS. The cube's web code is unchanged to the byte, 187,079 B of
  wasm and 20,354 B of JS after brotli. The new code passes `kama check` on kyoten's 0.9.1165 pin as well as on
  0.9.1126, which kama-graphics' CI runs: 0.9.1165 refuses a writable `Shared` copied out of a `const` place, so its
  cases hold a loaded geometry or material through a `const` handle. The package's older test files, and the `@kama/gpu`
  its tests install, do not yet pass on 0.9.1165: that is kama-graphics' bump.

- **2026-12-16, built: a glTF node's mesh drawn in its scene, step 1d's second part's last piece, its second half**
  (kama-graphics 8025f5e, its cases sharpened in ab589dc), as the owner's entry above on reaching what the loader built,
  each rule three.js r187's, read at source. A node with a mesh is its mesh's object, as `_loadNodeShallow` makes a node
  of one object that object: a `Mesh` for one primitive, drawing its `geometry()` and `material()`, and an unnamed
  `Group` of the primitives' `Mesh`es for several, as `loadMesh` makes them; the node's children go under it. A node
  with nothing to draw stays a `Group`, where three.js makes an `Object3D`. A mesh more than one of the file's nodes
  uses, reached or not, as `_markDefs` counts them, is a copy at each, as `_getNodeRef` makes it, sharing its geometries
  and materials, its top object named with `_instance_` and its use in the walk's order. A mesh's objects are named once
  every scene's and node's name is taken, as `loadMesh` names them once the mesh loads: by the mesh's name, or `mesh_`
  and its index, made unique; and a node the file names keeps its name over its mesh's. `GLTF.meshIndexOf(object:)` and
  `primitiveIndexOf(object:)` say which mesh and primitive a scene's object came from, as `parser.associations` give
  `meshes` and `primitives`, so a program reaches a scene object's geometry and material through `meshes()` until KY-14.
  **Settled at the step, for the owner to object to:**
  - **a point or line primitive is a `Group` standing in for three.js's `Points`, `LineSegments`, `LineLoop` or
    `Line`,** placed and named as it is, so a node that is one keeps its place, its name and its children, until the
    renderer draws points and lines. The first half's entry had them read and not placed;
  - **the meshes' names are taken in the order the walk first meets each mesh.** r187 takes each once its mesh loads,
    which is that order for a file whose meshes take the same steps to load, and can differ where one waits on more,
    such as a texture;
  - **the three lookups answer for every scene's objects, copies included,** as `nodeIndexOf` already does, where r187
    keeps the last scene's alone;
  - **`nodeIndexOf`, `meshIndexOf` and `primitiveIndexOf` take a `const` handle,** which a lookup by identity needs and
    which kama 0.9.1165 asks of a handle read from a `const` place.

  12 cases at 8025f5e, eight with no GPU, each node's objects, names and associations read as a tree, and four drawn on
  the GPU, each written first: on 70c3bdf's scenes, the two lookups answering `None`, seven of the eight and the first
  draw were red. The eighth, `None` for an object the file did not make, is green there by construction, and a mutation
  answering such an object with the first one turns it red. 33 mutations of 8025f5e, each run alone, the code restored
  byte for byte: 28 caught, 5 missed, each for want of a case, each given one in ab589dc. A fan made a stand-in, and a
  line, a line loop or a line strip made a `Mesh`, drew what no case read: a fifth draw case draws a fan, read at a
  texel in each of its two triangles, beside the three over a centre that stays black. A use counted only once names a
  second copy as the count kept on does: the copies case gains three nodes of one mesh, named `_instance_0` to
  `_instance_2`. The five, run again on those cases, are each caught. Natively on 0.9.1126 in debug, on the 4090: 1,107
  cases, none failed (1,094 before). CI on ab589dc, which carries 8025f5e, is green on Linux, Windows and macOS. The
  cube's web code is unchanged to the byte.
- **2026-12-16, the owner: a glTF file's cameras and lights are placed by default, a switch on the loader skips them,
  and the placed ones are reached by their type** (asked before step 1d's third part, the cameras and
  `KHR_lights_punctual`; the owner first: "Not all models will have a camera will they? or do we just ignore camera and
  sun on models that are just being placed in a scene? What is the production grade solution here?", then, of the
  peers: "is that from memory or probed?", then "Switch + option 1 (Recommended)"). A file has a camera or a light only
  where its author put one, a whole scene exported from Blender rather than a prop, and a file with none gains nothing.
  Where one has them, a program needs the camera by its type to draw through it, `render(scene:, camera:)` taking a
  `Shared<PerspectiveCamera>`, and a sun by its type to dim it, and kama narrows neither from the scene's
  `Shared<Object3D>` (KY-14). A camera keeps its fov, near and far on itself, so the copies of a camera two nodes use,
  unlike a mesh's, share nothing. **Decided:**
  - **placed by default, as every peer places them, and skipped by a switch:** `GLTFLoader`'s `loadCameras()` and
    `loadLights()`, true by default, Bevy's names. A program loading a prop turns them off, and the file's cameras or
    lights are then not built; kyoten's import of a model into a prefab takes the same switch;
  - **the placed ones listed by their type, one for each node that uses one,** as glTFast's and Filament's lists give
    them: `GLTF.cameras()` and `directionalLights()` in the walk's order, every entry in a scene, so each can be drawn
    through or dimmed, and `cameraIndexOf(object:)` and `lightIndexOf(object:)` naming the file's camera or light an
    object came from, beside `nodeIndexOf` and `meshIndexOf`. An orthographic camera and a point or spot light, which
    the library does not draw yet, are kept for the fourth part's `notDrawn()`, as decided on 2026-12-14, and join
    the lists by their types when GFX-7 and GFX-4 build them.

  What the others do, each read at source on 2026-12-16, at the head of its branch:
  - Unity's glTFast (`fdb580527a`): `GameObjectSceneInstance.cs` holds "List of instantiated cameras",
    `public IReadOnlyList<Camera> Cameras`, and `Lights` the same, each `AddCamera(Camera camera)` from
    `GameObjectInstantiator.AddCamera(uint nodeIndex, uint cameraIndex)`, a `Camera` component a node. It skips them
    by `if ((m_Settings.Mask & ComponentType.Camera) == 0)`, `ComponentType mask = ComponentType.All;` by default, and
    gives the file's own data by `GetSourceCamera(uint index)` and `GetSourceLightPunctual(uint index)`.
  - Filament's gltfio (`470a58acdf`): `FilamentAsset.h`'s `getCameraEntities()` and `getLightEntities()`, "Gets the
    list of entities in the scene representing lights. All of these have a Light component", filled a node at a time
    by `AssetLoader.cpp`'s `createCamera(currentNode->camera, entity, fAsset)` and `createLight(...)`.
  - Bevy (`79896718fc`): no list. `crates/bevy_gltf/src/assets.rs`' `Gltf` holds scenes, meshes, materials, nodes,
    skins and animations. `loader/mod.rs` puts a `Camera3d` on each camera node's own entity,
    `Camera { is_active: !*active_camera_found, .. }`, and spawns `DirectionalLight { illuminance: light.intensity(),
    .. }` as its child, each under `if settings.load_cameras` and `if settings.load_lights` ("If true, the loader will
    spawn cameras for gltf camera nodes"), `load_cameras: true, load_lights: true` by default; a program queries the
    world by type.
  - Godot (`4e91a806c8`): `gltf_state.h`'s `get_cameras()` and `get_lights()`, the file's data at its index;
    `gltf_document.cpp`'s `_generate_camera` makes a `Camera3D` a node, `return c->to_node();`, which
    `get_scene_node(GLTFNodeIndex)` gives as a `Node *` a script casts.
  - three.js r187 (`GLTFLoader.js`): `cameras: dependencies[ 2 ]`, one object a file camera, and `_getNodeRef`'s
    `if ( cache.refs[ index ] <= 1 ) return object;`, else `object.clone()` named `'_instance_' + ( cache.uses[ index
    ] ++ )`, so the entry of a camera two nodes use is in no scene. No list of lights, and no switch.
  - Unreal was not read.

  **Rejected:** three.js's list of one object a file camera, whose shared camera draws from the origin; both nested, at
  the file's index each with the objects placed for it, which repeats each object's own fields; always placed with no
  switch, as three.js; and the switch off by default, unlike every peer read.
- **2026-12-16, built: a glTF file's cameras and lights placed in its scenes, step 1d's third part** (kama-graphics
  5e1a75a, its cases sharpened in c228f48), as the owner's entry above, each rule three.js r187's, read at source. A node's objects are
  `_loadNodeShallow`'s, in its order: its mesh's object, its camera and its `KHR_lights_punctual` light. A node of one
  object is that object, of several a `Group` of them, each at the `Group`'s origin and keeping its own name, and of
  none a `Group`. A perspective camera is a `PerspectiveCamera` of glTF's numbers, its far plane at infinity with no
  `zfar` and its `aspect()` `None` with no `aspectRatio` (2026-12-14). A directional light is a `DirectionalLight` along
  its own -Z (2026-12-13), of the file's linear colour and its intensity, at its node's origin, as r187's
  `lightNode.position.set( 0, 0, 0 )`. An orthographic camera and a point or spot light are a `Group` standing in,
  placed and named as r187's `OrthographicCamera`, `PointLight` and `SpotLight`, until the renderer draws them
  (2026-12-13 and 2026-12-14). Names are taken as r187 takes them: the node's, then its camera's where the file names
  it, at the first node that uses it, as `loadCamera`, then its light's, or `light_` and its index, as `_loadLight`;
  and each camera no scene reaches once the walk ends, as `getDependencies( 'camera' )`, before the meshes'. A camera
  or light two nodes use is a copy at each, named `_instance_` and its use, as `_markDefs` and `_getNodeRef` count
  them. `GLTF.cameras()` and `directionalLights()`, `cameraIndexOf(object:)` and `lightIndexOf(object:)`, and
  `GLTFLoader.loadCameras()` and `loadLights()` are as the owner decided.
  **Settled at the step, for the owner to object to:**
  - **what is refused,** the owner's rule of 2026-12-16 applied to cameras and lights, each `Invalid` at its pointer: a
    camera or light the file does not have; a type glTF or the extension does not have, or a camera without the
    projection its type names; a `yfov`, `znear` or `aspectRatio` of 0 or less, an `xmag` or `ymag` of 0, an
    orthographic `znear` below 0, and a `zfar` not past its `znear`; a colour not of three numbers, a `range` of 0 or
    less, and a spot's cone out of order; and a number past float32's range. What only breaks glTF-Validator's rules
    (40a561d, `camera.dart` and `khr_lights_punctual.dart`) is read as r187 reads it: a `yfov` of π or more, a negative
    `xmag` or `ymag`, a camera with both projections, a colour past 0 to 1, a negative intensity, a directional
    light's `range`, and a spot light with no `spot`;
  - **a file's cameras and lights are checked with their switches off too,** so a file loads alike as a prop and as a
    level;
  - **a sun's intensity is the file's number,** as r187 copies `lightDef.intensity` into three.js's;
  - **`cameras()` and `directionalLights()` give a new list each call,** of handles to the scene's objects. kama
    0.9.1165 hands no writable `Shared` out of a `const` place, so a list read through `const ref` gives read-only
    handles; a list given by value gives a program holding its `GLTF` writable ones on both pins. Probed on 0.9.1165,
    `scenes()`, `materials()` and a primitive's `material()` reached through `meshes()` give read-only handles, so there
    a loaded material cannot be recoloured: kama-graphics' bump to 0.9.1165 gives them by value as well;
  - **both halves in one commit,** where the plan had one each, since they share the walk that places them.

  24 cases at 5e1a75a, 20 with no GPU, each node's objects, names, lists and associations read as a tree, and 4 drawn
  on the GPU, each written first: the tests' check was red on the missing API, the switches and the four lookups, and
  each case was green on its first run, so each is proved by mutation. 99 mutations of 5e1a75a, each run alone, the
  code restored byte for byte: 82 caught, 17 missed, each for want of a case, each given one in c228f48. The copies
  cases placed two of their three uses, so a use counted only once named as the count kept on does: each places three,
  and a light two nodes use is read beside them. A light named "" was left unnamed where r187 names it `light_` and its
  index; a node of a mesh and a light, and a one-primitive mesh in a node's `Group`, were built and not read; and seven
  members past float32's range, a node's camera at the file's count, a colour of two numbers and a spot's cone out to
  π/2 went untried. The 17, run again on those cases, are each caught, two by the trap of an index past its list.
  Natively on 0.9.1126 in debug, on the 4090: 1,131 cases, none failed (1,107 before). On 0.9.1165 the new code
  checks, the older test files' 12 errors and `@kama/gpu` 0.1.0's left as before. CI on 5e1a75a is green on Linux,
  Windows and macOS. The cube's web code is unchanged to the byte, 207,433 B on emcc 7.0.4.
- **2026-12-16, built: what a glTF file holds and the library does not draw yet, `GLTF.notDrawn()`, and its printing,
  step 1d's fourth part's first piece** (kama-graphics 392a619, after 87e97f2), as the owner's entry of 2026-12-14.
  `GLTF.notDrawn()` lists each orthographic camera, `POINTS`, `LINES`, `LINE_LOOP` and `LINE_STRIP` primitive, `MASK`
  and `BLEND` material, and point and spot light, each a `GLTFNotDrawn`: `item()`, typed, a `GLTFUndrawn` with the
  file's index of it and its numbers as the file gives them (`OrthographicCamera` and its `GLTFOrthographic`;
  `PointLight` and `SpotLight` and their `GLTFPunctual`, colour, intensity and `range`, a spot's cone, the extension's
  defaults where the file gives none; `Points`; `Lines` and its `GLTFMode`; `AlphaMask` and its `alphaCutoff`, 0.5 where
  the file gives none; `AlphaBlend`); `pointer()`; `feature()`, the FEATURES row's test name that will draw it; and
  `what()` and `message()`, `glTF: <pointer>, <what>, is read but not drawn yet (FEATURES: <row>)`. `parse` prints each
  as one line to stderr through `GLTFLoader.printNotices()`, on by default, as r187's `GLTFLoader` warns of what it
  skips, `printNoticesMut() = false` for a program that reads the list itself. The library's stderr line is written in
  one place first (87e97f2), an internal module, `graphics::report`, where the renderer and the scene each had a copy.
  **Settled at the step, for the owner to object to:**
  - **one item for each of the file's elements of a kind not drawn,** whether or not a scene reaches it, so nothing
    the file holds is dropped silently;
  - **the order:** the file's cameras, then its meshes' primitives, its materials and its lights, each pointer the
    element's own, `/cameras/i`, `/meshes/m/primitives/p`, `/materials/i` or `/extensions/KHR_lights_punctual/lights/i`;
  - **a kind `loadCameras()` or `loadLights()` turned off is not listed,** since the program asked for none;
  - **`AlphaMask` and `AlphaBlend` are two items,** where the plan had one with its mode and cutoff, so a cutoff is
    carried only where it means something;
  - **a material's `alphaCutoff` past float32's range is refused,** as its factors are, since the list carries it as
    a float32;
  - **a file refused prints nothing,** and the tests' other loaders are told not to print, so the gate counts the lines
    of the one that prints.

  13 cases at 392a619, with no GPU, each written first, the tests' check red on the missing API; and the gate's count of
  what the run prints, `refusalsPrinted()` in `tools/test.sh`, which holds the loader that prints to its file's four
  lines once each and every other loader to none, run on the real log and on one missing a line and one with a line
  twice, each failing. Each case was green on its first run, so each is proved by mutation: 66 mutations of 392a619,
  each run alone, the code restored byte for byte, all caught, 62 by a case and 4 by the gate's count alone, a loader
  that prints with its switch off, one that prints nothing or only its first line, and the line's prefix. Natively on
  0.9.1126 in debug, on the 4090: 1,144 cases, none failed (1,131 before). On 0.9.1165 the new code checks, the older
  test files' 12 errors and `@kama/gpu` 0.1.0's left as before. The cube's web code is 207,841 B, 408 B more for
  87e97f2's eight lines, not its code: its raw wasm is the same 610,135 B, its C differs in `#line` alone, and the eight
  lines put back as comments measure 207,433 B to the byte (KY-87). Its record was moved with that reason by
  `tools/update-web-size.sh`.
- **2026-12-16, the owner: the rules a drawn glTF file breaks are kept as `GLTF.issues()`, each typed and carrying
  glTF-Validator's own code** (asked at the start of step 1d's fourth part's second piece, "Typed + validator code
  (Recommended)"). The loader draws a file that breaks some of glTF's rules, as three.js does, and the owner's entry of
  2026-12-16 on refusing a mesh has each named once and kept beside `notDrawn()`. An author fixing a file usually runs
  glTF-Validator next, so the validator's code finds the same issue in its report; a typed rule lets a program, an
  editor or kyoten's import, act on one without reading words. **Decided:** `GLTF.issues()`, each a `GLTFIssue`:
  `rule()`, a typed enum of one value a rule; `code()`, glTF-Validator's own code, such as `ACCESSOR_VECTOR3_NON_UNIT`;
  `pointer()`; and `message()`. Each is printed through `GLTFLoader.printNotices()`, as `notDrawn()`'s items are, the
  line naming the validator's code. What the others do, each read at source on 2026-12-16:
  - glTF-Validator (`40a561d`, `lib/src/errors.dart`): each issue's `toMap` gives `'code': type.code`, `'message'`,
    `'severity'` and, where it has one, `'pointer'`; its report counts `numErrors` and `numWarnings` and lists them as
    `messages`.
  - Unity's glTFast (`fdb5805`, `Runtime/Scripts/Logging/CollectingLogger.cs`): `public IEnumerable<LogItem> Items`,
    each `LogItem` a `Type`, a `Code` of its own `LogCode` enum, about 60 codes and not the validator's, and its
    `Messages`.
  - three.js r187 (`GLTFLoader.js`): prose alone, kept nowhere, nine `console.warn` calls in all, such as
    `console.warn( 'THREE.GLTFLoader: Missing min/max properties for accessor POSITION.' )`.

  **Rejected:** the typed rule without the validator's code, which leaves an author mapping words to the validator's
  report; and the validator's code alone as a string, which a program matches by its spelling.
- **2026-12-17, the owner: each glTF issue carries its severity, glTF-Validator's four levels, and the notes are
  checked only when a loader switch asks for them, off by default** (asked as step 1d's fourth part's second piece
  reached its third group). The validator files what it finds at four levels: an Error breaks a rule a glTF file must
  follow, a Warning one it should, and Information and Hint are notes on a file that breaks none, such as "This object
  may be unused.", "Empty node encountered.", a triangle of no area or an image whose sides are not powers of two. The
  entry of 2026-12-16 names the rules a drawn file breaks, and two items its second group had listed, a directional
  light's `range` and a `spot` on a light of another type, are notes, `EXTRA_PROPERTY`: "This property should not be
  defined as it will not be used." The owner: "for general purpose we want to be able to have reporting levels and
  report anything that is errors, warning, etc.... so "untidy" is something we can "opt-in" or maybe "opt-out" to read
  [...] severity is fine but untidy shouldn't break the build it would be good to know that maybe an asset needs special
  cleanup or processing to optimize it", then "Off: opt in (Recommended)". **Decided:**
  - each `GLTFIssue` has its severity, Error, Warning, Information or Hint, each rule's the validator's own, so a code
    reads alike in both reports;
  - errors and warnings are checked, listed and printed on every load, as before;
  - the notes, Information and Hint, are checked and listed only when a switch on `GLTFLoader` asks for them, off by
    default, and printed as the others are when it does. A note never counts against a file;
  - nothing in the library fails a load over an issue of any level. A build that fails over one is a tool's to decide,
    such as a later `kyoten check` of a game's content, and never over a note;
  - the two `EXTRA_PROPERTY` items are Information, behind the switch, and the validator's other notes are a group of
    the list's own, after its errors and warnings.

  Off by default because the notes cost passes over the whole file on every load, following every reference for an
  unused object, walking every index for a triangle of no area, reading every image's size, which a game would pay on a
  player's machine for what only an author acts on; an author's tool turns them on. What the others do, each read at
  source:
  - glTF-Validator (`40a561d`): `enum Severity { Error, Warning, Information, Hint }` (`lib/src/errors.dart`), each
    issue type one, 16 Information and 1 Hint among `errors.dart`'s; its report counts `numErrors`, `numWarnings`,
    `numInfos` and `numHints` (`lib/src/validation_result.dart`), and its options take `severityOverrides`,
    `ignoredIssues` and `onlyIssues` (`lib/src/context.dart`).
  - Unity's glTFast (`fdb5805`, `Runtime/Scripts/Logging/CollectingLogger.cs`): `Error`, `Warning` and `Info`, each a
    `LogItem` of `LogType.Error`, `LogType.Warning` or `LogType.Log`. Its runtime calls them with its own codes, 42
    errors, 13 warnings and 2 infos, `NamingOverride` and `OperationCanceled`, and none of the validator's notes.
  - three.js r187 (`GLTFLoader.js`): nine `console.warn` calls, no level.

  **Rejected:** errors and warnings alone, the notes dropped, where the owner would know an asset needs cleanup; and the
  notes on by default, which a player's every load pays for.
- **2026-12-17, built: the rules a drawn glTF file breaks, `GLTF.issues()`, step 1d's fourth part's second piece**
  (kama-graphics b48a2fe to 5386672), as the owner's entries of 2026-12-16 and 2026-12-17. `GLTF.issues()` lists each
  rule of glTF's a file breaks and the loader reads past, once, as glTF-Validator (its `main` at 40a561d) finds it, read
  at source, so an author finds the same issue in the validator's report. Each is a `GLTFIssue`: `rule()`, a
  `GLTFRule`; `code()`, the validator's; `severity()`, a `GLTFSeverity`, the validator's for its rule; `pointer()`;
  `offset()`, the byte of a .glb's framing, where the validator's report gives an `offset` in place of a pointer; and
  `what()` and `message()`, `glTF: <pointer>, <what> (glTF-Validator: <code>, <severity>)`, printed after `notDrawn()`'s
  under `printNotices()`. The notes, Information and Hint, are checked only when `GLTFLoader.checkNotes()` asks for
  them, false by default (889c1b8), and no issue fails a load. 57 of the validator's 168 codes are named, in its order:
  - a .glb's framing, each at the byte of its chunk header (c5898db);
  - the file's own, its extension lists and its version (20551fb);
  - a buffer's uri, a data uri's media type among them, and a uri that is not a relative reference (c5898db);
  - each view's and accessor's, used or not (6b1ab22);
  - the uses of a view or an accessor for two kinds of data, and indices on a view with a `byteStride` (311df35);
  - a camera's (eac2e4c);
  - a mesh's: a primitive's own, each attribute's, its indices' and its mode's (b48a2fe, da70f91);
  - a material's (da70f91);
  - a node's matrix that is the identity, a note (5386672);
  - a light's (eac2e4c);
  - a .glb's BIN chunk longer than its buffer (c5898db);
  - the data of each accessor a primitive reads, then each `TRIANGLES` primitive's degenerate triangles, a note
    (c0a7114, 5386672).

  **Settled at the step, for the owner to object to:**
  - **the order, the validator's:** a .glb's framing, the file's own, the buffers', the views', the accessors', the
    cameras', the meshes', the materials', the nodes', the lights', the BIN chunk's, then the data, as it reads the
    GLB, parses the JSON, links it, loads the resources and checks the data last;
  - **a rule many elements of one accessor break is named once, at the first, with the count,** a NaN or a normal off
    unit length among them, where the validator names each element: a file with a million bad normals is one line;
  - **a primitive that shares another's accessors has its own issues, at its own pointer,** and an accessor's data is
    checked once however many primitives read it, its degenerate triangles counted for each `TRIANGLES` primitive;
  - **the data is checked only of the accessors a primitive reads, as they are read,** so nothing is read twice, and
    an accessor no primitive reads is not read or checked; the degenerate triangles are counted only where the notes
    are checked, so a game's load pays nothing for them;
  - **the printed line names the severity,** and the switch is `checkNotes()`, beside `printNotices()`;
  - **`UNSUPPORTED_EXTENSION`, what the validator cannot check of an extension it does not know, is not listed:** it
    is not a rule the file breaks; *(superseded 2026-12-18 by the owner's entry on what counts as used, a note for each
    extension neither glTF-Validator nor glTF-Transform reads, built 2026-12-19)*
  - **the schema keeps whether each extension list is given,** so an absent list and an empty one are told apart, as
    the validator tells them;
  - **a .glb's framing has `offset()` and an empty `pointer()`;**
  - **a data uri's media type is read as Dart's `UriData` reads it** (Dart's sdk at f7c4c6d7fa,
    `sdk/lib/core/uri.dart`): its text before `;` or `,` as written holds one `/`, its escapes decoded after, and
    `text/plain` where it gives none. Dart's refusals of an authority's port or IP literal are not checked.

  **Found on the way, for the owner:** the loader refuses three kinds of uri that three.js r187 loads, each refused
  where it can be drawn as the file means it, against the owner's rule of 2026-12-16. A uri is read through std's
  percent decoder, which takes only RFC 3986's unreserved bytes, sub-delims and gen-delims, so:
  - **a uri written in UTF-8 is refused,** where glTF's schema types it "IRI (or URI)", `"format": "iri-reference"`
    (glTF `main` at 5fee79829e, `specification/2.0/schema/buffer.schema.json`), and Khronos' own sample
    `Unicode❤♻Test` (glTF-Sample-Assets at 6927e3f720) names its buffer `"uri": "Unicode❤♻Binary.bin"`;
  - **a uri with an unescaped space, `a b.bin`, is refused** as "a byte no URL may hold", where r187 joins it to the
    file's path as it is (`LoaderUtils.resolveURL`, `return path + url;`) and the URL Standard's parser escapes a space
    in a path rather than refusing it (its path percent-encode set, Living Standard of 8 December 2026);
  - **a data uri whose scheme is in capitals, `DATA:…`, is not read as one,** where r187's test is
    `/^data:.*,.*$/i` (`src/loaders/LoaderUtils.js:47`) and RFC 3986 § 3.1 has "Although schemes are
    case-insensitive [...] An implementation should accept uppercase letters as equivalent to lowercase".

  79 cases in `tests/src/gltf_issues.kama`, each written first, red on the missing API or rule. The gate's
  `refusalsPrinted()` holds the printing file's lines, the notices and one issue, once each. Each case green on its
  first run is proved by mutation: 651 mutations of ten commits, each run alone, the code restored byte for byte, 590
  caught at first. Each one missed was given a case and caught on its re-run (bd3f9dd, 0f46211, 14bf957, c859eee,
  d33b2f2, 368514d), shown equivalent, or its code dropped as dead, and the two that did not build were rebuilt and
  caught. Equivalent: a normalized `COLOR_0` held to 0 to 1, which its data already is; checks of what the loader
  refuses first, a normalized FLOAT, attributes of different counts, a version whose minor it cannot read and a file
  requiring `KHR_mesh_quantization`; an accessor's data checked again on each read, or its check not kept, which gives
  the same issues; and an integer bound printed as a float64, which kama prints as the integer it is. Dead, and dropped:
  a name's second `_` checked again, guards on an accessor the file does not have or with no data, a data uri with no
  comma and a .gltf's buffer 0 with no uri, each refused first.

  Natively on 0.9.1126 in debug, on the 4090: 1,223 cases, none failed (1,144 before). On 0.9.1165 the new code checks,
  the older test files' 12 errors and `@kama/gpu` 0.1.0's left as before. The cube's web code is unchanged to the byte,
  207,841 B on emcc 7.0.4, at 368514d too. CI runs once the commits are pushed.
- **2026-12-17, the owner: a buffer's uri is read as glTF's IRI, as three.js r187 reads it** (asked as step 1d's fourth
  part's second piece closed, "Read all three (Recommended)"). The loader read a uri through std's percent decoder,
  which takes RFC 3986's ASCII bytes alone, so it refused three kinds of uri glTF allows and r187 loads, each where the
  file can be drawn as it means it, against the owner's rule of 2026-12-16 (the built entry above has the evidence): a
  name in UTF-8, as Khronos' own `Unicode❤♻Test` names its buffer; a name with a space; and a data uri written `DATA:`.
  **Decided:** each `%XX` is decoded and every other byte stands for itself, so a name in UTF-8 or with a space reaches
  the resolver as it is written, as the URL Standard's parser escapes such a byte rather than refusing it; and a data
  uri's scheme is read in any case, as RFC 3986 § 3.1 holds a scheme and r187 tests it, `/^data:.*,.*$/i`. **Rejected:**
  an IRI as RFC 3987 holds it, a name in UTF-8 read and a space still refused, which r187 reads; and the three left
  refused, Khronos' own sample among them. **Left as it was, for the owner to object to:** a `%` without two hex digits
  after it, `a%zz.bin`, is still refused, a fourth kind the answer did not name. Dart's `Uri.parse`, the validator's,
  reads it as a `%` standing for itself (Dart's sdk at f7c4c6d7fa, `sdk/lib/core/uri.dart`'s `_normalizeEscape`,
  `return "%"; // Marks the escape as invalid.`, which its caller escapes as `%25`), and the URL Standard's
  percent-decode keeps such a `%` as it is.
- **2026-12-17, the owner: a glTF file's skins, morph targets, animations and texture maps are named now, and each is
  read whole with the step that draws it** (asked at step 1d's fourth part's third piece's start, "Name now, read later
  (Recommended)"). The loader skips each today, where the owner's entry of 2026-12-14 has what a file holds and the
  library does not draw listed as typed data. three.js r187 reads each into a type of its own, which kama-graphics does
  not have yet: a skin into `new Skeleton( bones, boneInverses )` (`GLTFLoader.js:4192`), morph targets into
  `geometry.morphAttributes.position` (`:2510`), an animation into `new AnimationClip( animationName, undefined,
  tracks )` (`:4286`), and a texture through `loadTexture( textureIndex )` (`:3326`). **Decided:** `notDrawn()` lists
  each by its pointer and kind now, reading only what it references, so glTF-Validator's notes that follow every
  reference in a file, `UNUSED_OBJECT` and `NODE_EMPTY`, can be named; each is read whole, typed, with the step that
  draws it, which designs its type once. **Rejected:** each read whole now, typed and checked as the rest is, its
  validator rules named now, its type designed before the renderer that draws it.
- **2026-12-17, built: a buffer's uri read as glTF's IRI** (kama-graphics acfab13, its cases sharpened in 288e216), as
  the owner's entry above. The loader's own `iriDecode` takes the place of std's percent decoder for a buffer's path
  and a data uri's text and media type: each `%XX` is decoded, its hex digits in either case, a `%` without two hex
  digits after it is refused, and every other byte stands for itself, a byte past ASCII and a space among them. A data
  uri is told by its first five bytes in any case, `isDataUri`, in the loader and in `GLTF.issues()`' buffer rules
  alike, so `DATA:` is decoded, and one in capitals of a media type glTF does not name is
  `BUFFER_DATA_URI_MIME_TYPE_INVALID` as one in lower case is. This replaces what the second piece's built entry
  settled on `DATA:`. Its cases, each red first: Khronos' name in UTF-8, written raw and escaped, and `a b.bin`, each
  read through the resolver, which is asked for the name as written; `DATA:` and `Data:` decoded under either media
  type glTF names, and a data uri's text with a space in it, the resolver asked for nothing; in `GLTF.issues()`, a name
  in UTF-8 or with a space no `NON_RELATIVE_URI`, and a data uri in capitals of another media type named. Its 17
  mutations, each run alone, the code restored byte for byte: 13 caught at first, and the four missed each given a
  case in 288e216 and caught on its re-run, `data:` alone read as a path, an escape in lower case and an escape whose
  first or second digit alone is not hex each kept. Natively on 0.9.1126 in debug, on the 4090: 1,224 cases, none
  failed. On 0.9.1165 the new code checks, the older test files' 12 errors left as before; the cube's web code is
  unchanged to the byte, 207,841 B on emcc 7.0.4.
- **2026-12-17, the owner: a member glTF does not define is named by default, glTF-Validator's `UNEXPECTED_PROPERTY`,
  through a setting kama's JSON reader is asked for** (asked as the second piece's rest, "Ask kama, warn by default
  (Recommended)", once the owner had asked what kama's part in it is, whether it reads anything not read now, and
  whether the peers name one). A file may hold a key glTF does not define, a typo such as `baseColorFactr` or an
  exporter's own outside `extras`, and the loader drops it without a word, a misspelt factor falling back to its default
  unseen: kama's derived reader, lenient as a glTF reader must be, since a file may carry an extension's members and a
  newer minor version's, skips any key a record does not hold (std's `json.kama:639`). Naming one reads nothing new to
  draw. glTF-Validator names each, a Warning (`checkMembers`, `lib/src/utils.dart:614-620` at 40a561d); no peer loader
  does, three.js r187, Godot, glTFast, gltf-rs and cgltf each skipping it unread. **Decided:** kama is asked for a third
  setting of its reader, opt-in, each key it skips handed back with its path, every reader that does not ask unchanged
  (KAMA_GAPS KY-90), as Rust's `serde_ignored` is to serde (dtolnay/serde-ignored at `4c888acd5b`: "invokes a callback
  on every ignored field. You can use this to warn users about extraneous keys in a config file"); and the loader turns
  it on and names each on every load, a Warning, as the owner's entry of the day names every Warning and asks for the
  notes alone. Nothing is named until kama has the setting. **Rejected:** the loader reading the file a second time as
  a `JsonValue` tree until then, on request, measured at 21 µs to 1.8 ms beside a 1.3 to 5.3 ms load, or on every
  load; and the members left unnamed, as every peer loader leaves them.
- **2026-12-18, the owner: a reference out of range in a skin, a morph target, an animation or a texture map refuses
  the file at its pointer, as every other reference the loader reads does** (asked at step 1d's fourth part's third
  piece's start, "Refuse, as the rest are (Recommended)"). Naming each of them now reads its references, a skin's
  joints, an animation's target nodes, a material's texture index, and an index past the end of its list is a broken
  file, glTF-Validator's `UNRESOLVED_REFERENCE`, an Error. The loader refuses every reference it reads that way, at its
  pointer, *"there is no mesh 7: the file has 3"*, a part nothing draws among them. The peers, read at source: cgltf
  `85cd62382dfe` refuses the file for any, `CGLTF_PTRFIXUP` returning `CGLTF_ERROR_JSON` (`cgltf.h:2755`), a node's skin
  (`:6830`) and a texture's image (`:6748`) among them; Godot `49759c5e33b0` refuses it for a skin's joint and an
  animation channel's node, `ERR_FAIL_INDEX_V(node, p_state->nodes.size(), ERR_PARSE_ERROR)`
  (`modules/gltf/gltf_document.cpp:3382`, `:3913`), and for a texture prints an error and makes the material without
  it, `ERR_FAIL_INDEX_V(p_texture, p_state->textures.size(), Ref<Texture2D>())` (`:2530`); glTFast `fdb5805` logs
  *"Texture #{0} not found"* and makes the material without it (`Material/MaterialGenerator.cs:376`); and three.js r187
  follows an index unchecked, `const textureDef = json.textures[ textureIndex ]` then `textureDef.source`
  (`GLTFLoader.js:3330`), so a bad one throws and fails the load wherever it is followed. **Decided:** refused, so the
  loader holds each reference it reads alike, and nothing changes when the step that draws each comes. **Rejected:**
  each named as an issue and the file loaded, since nothing draws them yet; and a bad texture index alone named, the
  material drawn without it, as Godot and glTFast do.
- **2026-12-18, built: a glTF file's skins, morph targets, animations and texture maps named, step 1d's fourth part's
  third piece** (kama-graphics 7f550d6, 14d585b, 11edf86 and 1caddbb, their cases sharpened in 9e3f867, 412ff62 and
  3cbd453), as the owner's entries of 2026-12-17 and 2026-12-18 above. `notDrawn()` lists four kinds more, each a
  `GLTFUndrawn` carrying the file's indices: `MorphTargets`, a primitive's mesh and primitive and how many targets it
  has, at `/meshes/m/primitives/p/targets` (FEATURES: morph-targets); `TextureMap`, a material, its slot, a new
  `GLTFTextureSlot` (`BaseColor`, `MetallicRoughness`, `Normal`, `Occlusion` or `Emissive`), and the texture it names,
  at the texture info's own pointer, `/materials/i/pbrMetallicRoughness/baseColorTexture` and so on (FEATURES:
  normal-maps for a normal map, texture-maps for the rest); `Skin`, at `/skins/i` (FEATURES: skinning); and `Animation`,
  at `/animations/i` (FEATURES: clips). The records read of each only what it references, and each reference out of
  range is refused at its pointer, as the owner's entry of 2026-12-18 has it: a node's `skin`; a skin's `joints`,
  `skeleton` and `inverseBindMatrices`; each of a primitive's targets' accessors, as its attributes' are; an animation's
  channels' `sampler` and `target.node`, and its samplers' `input` and `output`; a material's five texture infos'
  `index`; a texture's `source` and `sampler`; and an image's `bufferView`. A member glTF requires and the file leaves
  out is refused as the rest are, at its pointer by kama's reader: a skin's `joints`, an animation's `channels` and
  `samplers`, a channel's `sampler` and `target`, a sampler's `input` and `output`, and a texture info's `index`.
  **Settled at the step, for the owner to object to:**
  - **the order:** a primitive's morph targets just after its own item, where it has one, a material's maps just after
    its own in glTF's order of the five, and the skins and the animations last, after the lights;
  - **one item for a primitive's targets,** carrying their count, not one a target, as r187 holds a primitive's targets
    together, one array a geometry's `morphAttributes` (`geometry.morphAttributes.position = morphPositions`,
    `GLTFLoader.js:2510`);
  - **a map, not a texture, is listed,** so a texture, image or sampler no material names is not, which is the
    validator's `UNUSED_OBJECT`, a note, the next piece;
  - **a new FEATURES row, `texture-maps`,** for the base color, metallic-roughness, occlusion and emissive maps, beside
    `normal-maps`, which a normal map takes;
  - **a skin without its `joints` is refused,** as glTF requires the member, and an empty list is read, which the
    validator names `EMPTY_ENTITY`, an Error (`getIndicesList` in `lib/src/utils.dart`), a skin's rule named with the
    step that draws it; and a channel with no `node`, KHR_animation_pointer's, is held to nothing;
  - **the refusals' order:** a primitive's targets after its attributes, then after the lights the skins, the animations
    and the texture maps, material by material, then each texture and each image;
  - **nothing else of each is read:** a skin's joint count against its matrices, a sampler's `interpolation`, a
    texture's sampler's filters and an image's `uri` and `mimeType` among them, each read whole with the step that draws
    it, its validator rules with it.

  Six cases, each written first, the tests' check red on the missing API: a skin listed, used by a node or by none; the
  skins after the lights; a primitive's morph targets; a material's texture maps, in their order, each with its texture;
  an animation, with a KHR_animation_pointer channel; and one refusal case holding each reference above. The words case
  holds each new kind, the five maps among them. Each case was green on its first run, so each is proved by mutation,
  each mutation run alone and the code restored byte for byte: the skins' 29, 23 caught at first; the morph targets' 17,
  all caught; the animations' 32, 23 caught at first and one kama refused to build, written again; and the texture maps'
  42, 35 caught at first and one kama refused to build, written again. Each one missed was given a case and caught on
  its re-run: a reference held to a list of another kind of the same length in every case, a joint or a skeleton held to
  the skins, inverse bind matrices to the nodes, a map's texture or a texture's sampler to the images, an image's buffer
  view to the accessors, each given lists of two lengths; an index past the end or below 0 kept, inverse bind matrices'
  and a sampler's input; only the first node's skin or the first skin held; a channel's or a sampler's pointer written
  with its animation's index, the case's faults all at index 0 until they moved to the second animation's third channel
  and sampler; a member glTF requires read as optional, an animation's samplers, a channel's sampler and a sampler's
  output; and the words of three of the five maps, which the words case had not held. Natively on 0.9.1126 in debug, on
  the 4090: 1,230 cases, none failed (1,224 before). On 0.9.1165 the new code checks, the older test files' 12 errors
  and `@kama/gpu` 0.1.0's left as before; the cube's web code is unchanged to the byte, 207,841 B on emcc 7.0.4.
- **2026-12-18, the owner: what counts as used for glTF-Validator's `UNUSED_OBJECT` is read from every extension the
  validator or glTF-Transform reads that names another object, for its references alone, and an extension neither reads
  is named the validator's way** (asked at step 1d's fourth part's fourth piece's start, "Option 1, both lists
  (Recommended)", once the owner had asked whether it is the production answer and what the peers do). `UNUSED_OBJECT`
  is a note, *"This object may be unused."* (glTF-Validator `40a561d`, `lib/src/errors.dart:811`), named only when
  `GLTFLoader.checkNotes()` asks, and saying an object is unused takes every reference to it. The loader reads one
  extension, `KHR_lights_punctual`, and a material's extensions name textures of their own, `KHR_materials_variants`
  names materials. Measured on glTF-Sample-Assets `6927e3f`'s 157 `.gltf` files: 87 use an extension the loader does not
  read, 49 hold an object only such an extension names, the loader refuses 10 of them as requiring one, and on the 39 it
  loads the validator's rule over the loader's references alone would name 71 objects unused that the validator calls
  used, a clearcoat texture among them (`.scratch/unused/unused_count.py`). No loader names an unused object: three.js
  r187, Godot `49759c5e33b0`, glTFast `fdb5805`, cgltf `85cd62382dfe` and gltf-rs `50d65229477f` each have no such
  report. The two tools that do read each extension they know for its references: the validator, 22 extensions, its
  clearcoat's `link` linking each texture info (`lib/src/ext/KHR_materials_clearcoat/khr_materials_clearcoat.dart:84`),
  which marks its texture used, `_texture.markAsUsed()` (`lib/src/base/material.dart:300`), and for an extension it does
  not know, `UNSUPPORTED_EXTENSION`, *"Cannot validate an extension as it is not supported by the validator"*
  (`lib/src/context.dart:186`), every object only it names left *"may be unused"*; and glTF-Transform `c5cfdeb`, 30
  extensions in its command line's `ALL_EXTENSIONS` (`packages/extensions/src/index.ts:60`), whose `prune` counts *"a
  property unused if it has no references from another property"* (`packages/functions/src/prune.ts:286`), a clearcoat
  texture an edge of the extension's own property (`packages/extensions/src/khr-materials-clearcoat/clearcoat.ts:14`),
  and which drops an extension it does not know when it writes, *"Some extensions were not registered for I/O, and will
  not be written."* (`packages/core/src/io/writer.ts:71`). **Decided:** the loader reads, for its references alone,
  every extension of the 34 the two read that names another object, a texture, image, material, accessor, buffer view,
  buffer or node, a reference out of range among them refused as the owner's entry of 2026-12-18 above has it; an object
  only an extension neither reads names is *"may be unused"*, as the validator words it, and each such extension the
  file uses is named once, `UNSUPPORTED_EXTENSION`, a note. Keeping the list current as Khronos ratifies an extension is
  the cost, as it is each tool's, and the records are the start of each extension's read when the step that draws it
  comes. **Rejected:** the validator's 22 alone, which names *"may be unused"* a texture of
  `KHR_materials_diffuse_transmission`'s or an accessor of `EXT_mesh_gpu_instancing`'s that glTF-Transform reads; no
  `UNUSED_OBJECT` in a file using an extension the loader does not read, never wrong, but most files of today's
  materials named nothing; and the validator's rule over the loader's references alone, wrong for 71 objects in 39 of
  the samples.
- **2026-12-18, the owner: every buffer view and every accessor of a glTF file is held up front, read or not, with the
  checks the loader makes when it reads one** (asked at step 1d's fourth part's fourth piece, "Check all up front
  (Recommended)"). The loader held a view only where an accessor it read named it, and an accessor only where a mesh it
  draws read it (`GLTFParser.runOf` and `loadAccessor`), so a view naming buffer 9 of a file of one, or an accessor
  naming view 99, loaded without a word where nothing drawn read it (two probe cases at kama-graphics `cd59aa8`,
  removed), though every other reference is held up front, as the owner's entries of 2026-12-18 above have it.
  glTF-Validator `40a561d` names each, *"Unresolved reference"*, `UNRESOLVED_REFERENCE`, an Error
  (`lib/src/errors.dart:802`, a `LinkError` an Error by default, `:829`), a view's buffer
  (`lib/src/base/buffer_view.dart:114`) and an accessor's view (`lib/src/base/accessor.dart:283`), whether or not
  anything uses it; glTF-Transform `c5cfdeb` reads every view and accessor as it reads the file
  (`packages/core/src/io/reader.ts:117-150`), so one it cannot place fails the read; and three.js r187 reads only what a
  scene, an animation or a camera reaches (`GLTFLoader.js:2775-2777`), each view as it is asked for (`loadBufferView`,
  `:3164`). **Decided:** every view, then every accessor, in the file's order, is held before the meshes are built, an
  accessor placed in its view as reading it places it, its values unread, so whether a file loads does not depend on
  what the library draws yet. **Rejected:** each view's buffer and each accessor's view held up front and the rest when
  read, where an animation's accessor running past its view loads today and is refused once animations are drawn; and
  the reading three.js does, where the validator names an Error the loader does not.
- **2026-12-18, the owner: each texture map's `texCoord`, and `KHR_texture_transform`'s, is read now, for
  glTF-Validator's unused `TEXCOORD_n` and its `MESH_PRIMITIVE_TOO_FEW_TEXCOORDS`** (asked at step 1d's fourth part's
  fourth piece, "Read texCoord now (Recommended)"), amending the owner's entry of 2026-12-17 above, which left a texture
  map's `texCoord`, `scale` and `strength` to the step that draws it. The validator records each texture map's
  `texCoord` (`lib/src/base/material.dart:308`), and `KHR_texture_transform`'s beside it under the transform's own
  pointer (`lib/src/ext/KHR_texture_transform/khr_texture_transform.dart:65`), and names one past the primitive's sets
  at the primitive's material, *"Material is incompatible with mesh primitive: Texture binding '…' needs 'TEXCOORD_n'
  attribute."*, an Error (`lib/src/base/mesh.dart:537-541`, `lib/src/errors.dart:723`), and each set no map reads,
  `UNUSED_OBJECT` at `/meshes/m/primitives/p/attributes/TEXCOORD_n` (`mesh.dart:557-562`). three.js r187 reads it as the
  texture's channel (`GLTFLoader.js:3529`), the transform's in its stead (`:2105`), and so does glTF-Transform `c5cfdeb`
  (`packages/core/src/io/reader-context.ts:44`). **Decided:** each map's `texCoord`, 0 where the file gives none, the
  core's five and the 17 of the material extensions, and `KHR_texture_transform`'s, are read for these two rules now; a
  map's `scale` and `strength` and the transform's offset, rotation and scale wait for the step that draws texture maps,
  which reads `texCoord` as this does. **Rejected:** waiting for that step, which leaves the unused sets and the Error
  unnamed until then.
- **2026-12-18, built: a glTF file's empty nodes and unused objects named, its views and accessors held up front, and
  its texture maps' sets held to its primitives, step 1d's fourth part's fourth piece, but for two extensions and
  `UNSUPPORTED_EXTENSION`** (kama-graphics 70fc55a, 81649c7, ff4dbb3, dc997b5, 530a102, 567e7b2, cd59aa8, 06768fc and
  738f229, their cases sharpened in f47eb91, 144062f, 1f56b21 and e19da35, two fixes found on the way, 6f72dbc and
  24e05a5, and 24e05a5's two lists made one, 123ebe8), as the owner's entries of 2026-12-18 above. `issues()` names two
  of glTF-Validator's notes, Information, each only when `checkNotes()` asks:
  - **`NODE_EMPTY`** at a node that is no skin's joint and has no children, mesh, camera, member of its `extensions`, or
    `extras` but null, a name or a transform holding nothing, as the validator finds it once the file is linked
    (`lib/src/base/gltf.dart:284-290`). A node's `extensions` are read by hand to count every member, since kama's
    derived reader counts none it skips (KY-90);
  - **`UNUSED_OBJECT`**, after the empty nodes, at each object nothing the loader reads names (`gltf.dart:337`), in the
    validator's order, the accessors, buffers, views, cameras, images, materials, meshes, nodes, samplers, skins and
    textures, then the lights and `KHR_materials_variants`' variants in the order the file's `extensions` gives the two;
    before them, as the validator links the animations, an animation's sampler no channel of that animation names
    (`lib/src/base/animation.dart:286`); and, as it links each primitive, each `TEXCOORD_n` no texture map of its
    material reads, at the attribute (`lib/src/base/mesh.dart:557-562`).

  What names an object is what the loader reads: the core's references and those of the 34 extensions that name one,
  each read for its references alone, a reference out of range refused at its pointer: the image `EXT_texture_avif`,
  `EXT_texture_webp` or `KHR_texture_basisu` gives a texture; the 17 texture maps of the ten material extensions that
  name textures, each extension a typed record of its maps in its spec's order; a primitive's `KHR_materials_variants`
  mappings, their variants and materials, and the file's variants, read for their count; and a primitive's
  `KHR_draco_mesh_compression` view, a node's `EXT_mesh_gpu_instancing` accessors and a view's
  `EXT_meshopt_compression` buffer. Every view and then every accessor is held before the meshes are built, as the
  owner's entry above has it. Each texture map's `texCoord`, 0 where it gives none, and its `KHR_texture_transform`'s
  are read: one past its primitive's sets is `MESH_PRIMITIVE_TOO_FEW_TEXCOORDS`, an Error, at the primitive's
  `material`, and one below 0 is `VALUE_NOT_IN_RANGE` where its material is read.

  **Settled at the step, for the owner to object to:**
  - **marking is the validator's one step:** an object named by one that is itself unused is named all the same, so an
    unused mesh's accessors are used; and a skin's `skeleton` names no node, as the validator reads it;
  - **the cameras or the lights are not listed unused where `loadCameras()` or `loadLights()` turns them off,** as
    `notDrawn()` does not list them, the program having asked for none;
  - **any member of a node's `extensions` keeps it from `NODE_EMPTY`,** one the loader reads or not, as the validator's
    `node.extensions.isEmpty`;
  - **a node's `EXT_mesh_gpu_instancing` accessors are refused after its mesh,** where its own references are;
  - **a variant one primitive's mappings repeat, `KHR_MATERIALS_VARIANTS_NON_UNIQUE_VARIANT`, an Error, is not named:**
    a rule of an extension the library does not draw, named with the step that draws variants;
  - **a negative `texCoord` is named `VALUE_NOT_IN_RANGE` and reads no set,** as the validator holds it to -1;
  - **a texture map of an extension the file does not declare, or of one the validator does not read, is read all the
    same,** where the validator parses only an extension the file declares in `extensionsUsed` and knows, so the loader
    names `MESH_PRIMITIVE_TOO_FEW_TEXCOORDS` for such a map where the validator names none, the departure the owner's
    "both lists" makes.

  **Found on the way and fixed,** each by diffing the loader's list against the validator's, the npm build
  2.0.0-dev.3.10 that every case's document was checked on:
  - **the list's order was not the validator's,** though the built entry of 2026-12-17 settled it as the validator's:
    the loader listed each kind whole, the buffers and views before the accessors, the meshes before the materials, a
    primitive's own issues beside its links, an attribute name glTF does not define after the sets' numbering, and what
    an attribute's data breaks among its links. The validator reads every object of the file, its kinds in the order
    `accessors`, `animations`, `buffers`, `bufferViews`, `cameras`, `images`, `materials`, `meshes`, `nodes`,
    `samplers`, `scenes`, `skins`, `textures` and the root extensions (`gltf.dart:161-195`), before it links any, in a
    fixed order of its own (`:249-264`); then it checks the linked file, and last the data, each accessor in the order
    it was given its first checker (`lib/src/data_access/validate_accessors.dart`), every FLOAT accessor and every one
    with bounds as it is read (`lib/src/base/accessor.dart:208-262`), the rest as the meshes link them
    (`mesh.dart:388-413`), each checker of a value reporting as it reaches it. The list now follows it (24e05a5), a rule
    many elements of one accessor break still named once, at the first, as settled on 2026-12-17: a correction of that
    entry's order, carrying out what it meant, for the owner to object to;
  - **the data of an accessor of neither a bufferView nor sparse values was checked:** zeros, so every NORMAL and
    TANGENT of one was off unit length and every triangle of its indices degenerate, where the validator skips it,
    *"Skip empty accessors"* (`validate_accessors.dart:33`). It is not checked now (6f72dbc).

  The diff since: on the 23 of glTF-Sample-Assets' models held here whole, 15 alike line for line and 8 differing only
  in what the loader does not read yet; and on each of the 106 documents the issue cases read, every one alike in order,
  4 differing only in the maps of extensions the validator does not read. What the loader does not name yet, each found
  so: `NODE_SKINNED_MESH_NON_ROOT` (4 of the models); a morph target's link rules, its accessors' and views' uses,
  `MESH_PRIMITIVE_MORPH_TARGET_NO_BASE_ACCESSOR`, `…_INVALID_ATTRIBUTE_COUNT`, its POSITION's bounds, its formats and
  its alignment (2); an image's `IMAGE_NPOT_DIMENSIONS`, its data unread (1); `UNUSED_MESH_TANGENT` and the
  tangent-space notes; and `UNDECLARED_EXTENSION`.

  Each commit's cases were written first, and every commit's code is proved by mutation as well, each mutation run alone
  and the code restored byte for byte: `NODE_EMPTY`'s 28, 22 caught at first, 4 more once sharpened (f47eb91), and 2
  shown equivalent, a failed read of a node's `extensions` kept, which the derived reader beneath names at the member
  all the same, and a key that is no name kept, which the check after `endObject` refuses with the same failure;
  `UNUSED_OBJECT`'s 66, all caught, 20 of them run again once a fault in the mutations' own file was fixed; the unused
  samplers' 11; the image extensions' 13; the material extensions' maps' 16; the variants' 30, one written again that
  kama refused to build; Draco's, instancing's and meshopt's 34, two written again, and 3 more at each reference's
  boundary, caught once sharpened (144062f); the up-front holding's 18, 17 caught at first, the one missed, a view
  nothing reads held only after the meshes are built, given a case (1f56b21); texCoord's 46, all caught; the empty
  accessors' 8, 6 caught at first, the two missed, an accessor of sparse values alone and an empty index accessor's
  bounds, given cases (e19da35); the order's 32, 23 caught at first, 5 more once given cases (e19da35), and 4 shown
  equivalent: the accessors' link issues added to the list of those found as the file is read, which nothing read
  follows, so that 123ebe8 makes the two lists one; an accessor placed twice, its issues moved at its first place; the
  placing of a NORMAL's, a TANGENT's or a float COLOR_0's accessor as the meshes link it dropped, each format the loader
  allows them FLOAT and placed as it is read, until `KHR_mesh_quantization`'s integer formats are read; and an integer
  COLOR_0's accessor placed there too, which has no data checked but its bounds, and is placed as it is read where it
  has them; and 123ebe8's 2, each call moved, both caught. Natively on 0.9.1126 in debug, on the 4090: 1,265 cases, none
  failed (1,230 before). On 0.9.1165 the new code checks, the older test files' 12 errors and `@kama/gpu` 0.1.0's left
  as before; the cube's web code is unchanged to the byte, 207,841 B on emcc 7.0.4.
- **2026-12-19, the owner: a `Mesh` may name one mesh of a model, and the glTF loader's node tree is `@kama/graphics`'**
  (the eighty-ninth session, step 13's questions 1 and 5, asked in full in the chat; [components.md](components.md)
  § Decided, 2026-12-19, holds question 1, a model placed by a record, its parts that entity's children).
  1. **`Mesh` names a model's mesh beside its built-in shapes** (question 1's (C)): `"Mesh": { "model":
     "models/kit.glb", "mesh": "crate" }`, the mesh as the file names it, so a kit of parts in one file places one part
     at a time, which is Unreal's everyday case, a `StaticMeshComponent` naming one mesh. Its own questions come when its
     part is laid out: the material it draws with, and a mesh name the file does not hold. *(Decided 2026-12-22,
     [content-delivery-tool.md](content-delivery-tool.md) § Decided, questions 33 to 37: the file's own materials, a
     record's `Material` over them all, and a `Mesh` with none the missing magenta; a mesh name the file does not hold,
     or holds twice, refused at build; the model read once, outside the simulation's fence, into plain data.)*
  2. **The glTF loader, its node tree and its checks are `@kama/graphics`'** (GFX-2, the Linux box's claim), and
     kyoten builds its prefabs, zones and layers on them. The owner: "ya the gltf file load and tree is basic building
     block belonging to kama graphics. Kyoten builds on that with prefabs and the zone and layer system and such."
     Asked whether reading the node tree is the Linux box's to build: "Yes, the Linux box's (Recommended)".
     - **Found after the answer, at kama-graphics `123ebe8`:** the loader already gives the tree, as three.js's does.
       `GLTF.scene()` and `scenes()` hold each object's `name()`, `position()`, `quaternion()`, `scale()`,
       `childCount()` and `child(index:)`, and `GLTF.nodeIndexOf` and `meshIndexOf` lead back to the file's node and
       mesh. So kyoten asks the Linux box for nothing now. A gap found when the model's part is built is written as a
       request in [FIRST-SLICE.md](../FIRST-SLICE.md) § The Linux box. `child(index:)` is an `unsafe` reader today.
- **2026-12-19, the owner: the TEXCOORD set an `EXT_mesh_features` feature ID texture or an `EXT_structural_metadata`
  property texture reads is held to its primitive as a material's map is, used, and one the primitive lacks an Error**
  (asked at step 1d's fourth part's fourth piece's rest, "Used; missing is Error (Recommended)", once the owner had
  asked whether it is the production answer and what others do). Each such texture is glTF's `textureInfo`, its
  `texCoord` a set of the primitive that names it: both extensions' specs say *"The `texCoord` specifies a texture
  coordinate set in the referring primitive"* (CesiumGS/glTF `d823f17`, `EXT_structural_metadata/README.md:460`, and
  `EXT_mesh_features`' alike). glTF-Validator `40a561d` reads neither extension, so it calls a set only they read *"may
  be unused"* and names none missing. glTF-Transform `c5cfdeb`'s `prune` counts only a material's maps as reading a set
  (`packages/functions/src/prune.ts:343-379`), so under its default `keepAttributes: false` it deletes one, and the
  texture reads nothing. The runtimes read through the set: CesiumJS `b982cf7` samples `v_texCoord_${texCoord}` with no
  check (`FeatureIdPipelineStage.js:386-410`) and a property texture through `attributes.texCoord_${texCoord}`
  (`MetadataPipelineStage.js:656-701`), and cesium-native `c7d37db` returns an empty view where the set is missing,
  silently (`AccessorUtility.cpp:180-189`). The extensions' own validator, Cesium's 3d-tiles-validator `5216152`, names
  a missing set `IDENTIFIER_NOT_FOUND`, an Error, at the texture's `texCoord`: a feature ID texture's only where it
  gives one (`TextureValidator.ts:74-110`), a property texture's with 0 where it gives none
  (`PropertyTextureValuesValidator.ts:91-130`). **Decided:** each such texture's `texCoord`, 0 where it gives none, and
  its `KHR_texture_transform`'s are held to the primitive's sets after its material's maps: the set it reads is used,
  never *"may be unused"*, and one the primitive does not have is `MESH_PRIMITIVE_TOO_FEW_TEXCOORDS`, the validator's
  Error for a material's map, at the texture's own `texCoord`, where Cesium's validator names it. **Rejected:** the set
  used and a missing one named nothing, as the runtimes check nothing at load, which loads a broken feature texture
  without a word; and the set left to the two tools, *"may be unused"*, wrong by both specs and by every runtime that
  reads it.
- **2026-12-19, built: step 1d's fourth part's fourth piece's rest, the last two of the 34 extensions read for what
  they name, and `UNSUPPORTED_EXTENSION`** (kama-graphics d79308c, b347d4e and b41574a, their cases sharpened in
  1343902), as the owner's entries of 2026-12-18 on what counts as used and of 2026-12-19 above on the sets have it:
  - **`EXT_mesh_features`,** on a primitive: each feature ID's `texture`, glTF's `textureInfo`, read for its texture and
    its sets alone (glTF-Transform `c5cfdeb`, `ext-mesh-features/mesh-features.ts:97-206`). A texture the file does not
    have is refused as `Invalid` at its `index`, after the primitive's `KHR_materials_variants` mappings; the texture it
    names is used;
  - **`EXT_structural_metadata`,** at the root, read by hand beside `KHR_lights_punctual` and `KHR_materials_variants`
    (`ext-structural-metadata/structural-metadata.ts:459-723`): each property table's properties' `values`,
    `arrayOffsets` and `stringOffsets` name buffer views, and each property texture's properties' `index` a texture,
    one the file does not have refused as `Invalid` at that member after every texture map, texture and image, the
    tables first, each table, texture and property in the file's order; each it names is used;
  - **their sets,** held to the primitive after its material's maps, its feature ID textures in the file's order, then
    the properties of each property texture its `propertyTextures` names, in that list's order: each `texCoord`, 0 where
    it gives none, then its `KHR_texture_transform`'s. The set read is used, and one the primitive lacks is
    `MESH_PRIMITIVE_TOO_FEW_TEXCOORDS` at the texture's `texCoord`, or at the texture where it gives none, a property's
    naming the primitive. One below 0 is `VALUE_NOT_IN_RANGE` and reads none: a feature ID texture's at the end of its
    primitive's read, a property's after the lights' issues, as the root extensions are read;
  - **`UNSUPPORTED_EXTENSION`,** a note, at `/extensionsUsed/i` for each used extension that neither glTF-Validator's 22
    (`40a561d`, `lib/src/ext/extensions.dart`'s `kDefaultExtensions`) nor glTF-Transform's 30 (`c5cfdeb`,
    `packages/extensions/src/index.ts`'s `ALL_EXTENSIONS`) names, each list read at source: after its name's
    `INVALID_EXTENSION_NAME_FORMAT`, each time the list gives it, and with no `NON_REQUIRED_EXTENSION` after it, as the
    validator names one it does not read (`lib/src/context.dart:162-190`). The 12 of the 34 that glTF-Transform alone
    reads, which the validator names, are not. `issues()` names 61 of the validator's codes.

  **Settled at the step, for the owner to object to,** each following a precedent of the loader's:
  - **a required member of these left out is `Json` at it,** the `featureIds`, a feature ID texture's or a property
    texture property's `index`, and a table property's `values`, as a texture map's `index` is;
  - **each is read where the file does not declare it in `extensionsUsed`,** as a material extension's maps are;
  - **an index into the extension's own lists names no object and is held to none:** a feature ID's `propertyTable`,
    and a primitive's `propertyTextures` and `propertyAttributes`, one past the file's reading nothing; a feature ID's
    `attribute`, a `_FEATURE_ID_n` the primitive's `attributes` already name, a node's metadata and the schema name
    nothing either;
  - **`notDrawn()` names neither extension,** as it names none of Draco, meshopt or instancing;
  - **a missing set is named at the texture's or the property's own `texCoord`,** at its texture where it gives none,
    and a property's under the root's `extensions`, its words naming the primitive that lacks it;
  - **an extension the list gives twice is named twice,** as the validator names it.

  The diff against glTF-Validator's npm build 2.0.0-dev.3.10, on each new case's document: alike but where the
  validator does not read the two extensions, where it names them `UNSUPPORTED_EXTENSION`, calls the sets, views and
  textures only they name *"may be unused"*, and names no set missing. On the 34, it names the 12 glTF-Transform alone
  reads, and four more, `KHR_materials_retroreflection` and `KHR_node_hoverability`, `_selectability` and `_visibility`,
  which its `main` at `40a561d` reads and that build, older, does not.

  Each commit's cases were written first, and its code proved by mutation, each mutation run alone and the code restored
  byte for byte: `EXT_mesh_features`' 35, all caught, one by a trap; `EXT_structural_metadata`'s 48, 40 caught at first,
  the 8 missed each given a case (1343902) and caught on their re-run; and `UNSUPPORTED_EXTENSION`'s 44, 43 caught, and
  one shown equivalent, `NON_REQUIRED_EXTENSION` checked after a name the rule names too, since `KHR_mesh_quantization`
  is one of the 34. Natively on 0.9.1126 in debug, on the 4090: 1,277 cases, none failed (1,265 before). On 0.9.1165 the
  new code checks, the older test files' 12 errors and `@kama/gpu` 0.1.0's left as before; the cube's web code is
  unchanged to the byte, 207,841 B on emcc 7.0.4.
- **2026-12-19, the owner: every glTF-Validator rule of a skin or a morph target whose inputs the loader reads now is
  named now, the weights' with the step that reads them** (asked as the Linux box took up the rules the diff of
  2026-12-18 found unnamed, "All readable now (Recommended)"). The owner's entry of 2026-12-17 has a skin and a morph
  target read whole with the step that draws them, GFX-3's, so each type is designed once, and the built entry of
  2026-12-18 settled that their rules come with it. That diff found the validator naming two of them on
  glTF-Sample-Assets' models: `NODE_SKINNED_MESH_NON_ROOT`, a note, in 4, and a morph target's link rules in 2. Every
  input of these and of their siblings is read now: the node tree and each node's transform, a node's skin, a skin's
  joints and skeleton, its inverse bind matrices' accessor, held up front with its data, a primitive's JOINTS sets, and
  each target's accessors. A mesh's and a node's weights alone are not. Naming them reads nothing new and designs no
  type, the two reasons of 2026-12-17. glTF-Validator (`40a561d`) names each: a skinned node's own transform, its
  parents', its not being a root, and a scene holding it without its joints' root (`lib/src/base/gltf.dart:309-334`); a
  skin on a node whose mesh has no JOINTS, and a mesh with them on a node with no skin
  (`lib/src/base/node.dart:205-215`); a skin's joints with no common root, its skeleton not one of their roots, and its
  inverse bind matrices' byteStride, format and count (`lib/src/base/skin.dart:80-136`), and their values (`:154`); a
  primitive's targets' attribute names (`lib/src/base/mesh.dart:285-302`), the primitives of one mesh with unequal
  counts of targets (`:51-62`), and each target's accessor linked as an attribute's is, its base attribute, its count,
  its POSITION's bounds, its format and its alignment (`:575-640`). three.js r187 names none, and binds each skin with
  the identity matrix (`GLTFLoader.js:4378`); no other loader was read for them. **Decided:** each is named now, as the
  validator names it; `MESH_INVALID_WEIGHTS_COUNT`, `NODE_WEIGHTS_INVALID` and `UNUSED_MESH_WEIGHTS`, which read the
  weights, come with the step that reads them, and the animations' rules with the animations'. **Rejected:**
  `NODE_SKINNED_MESH_NON_ROOT` and the morph targets' link rules alone, the two the diff found, which leaves a skinned
  node's Warnings unnamed beside its note; and every one with GFX-3.
- **2026-12-19, the owner: every object's `extensions` is read for its names, so an extension the file does not declare
  is named, glTF-Validator's `UNDECLARED_EXTENSION`** (asked with the entry above, "Hand-read names now (Recommended)").
  The validator names each extension of any object that `extensionsUsed` does not list, *"Extension is not declared in
  extensionsUsed."*, an Error (`lib/src/errors.dart:794`, a `LinkError`), as it reads the object's `extensions`: an
  extension is loaded only where the list names it (`lib/src/context.dart:206`), and one not loaded is named where the
  list does not (`lib/src/utils.dart:545-549`). It reads `extensions` on 29 kinds of the core's objects, and within the
  extensions it loads. The loader sees the names in a node's, a material's and the root's alone, each read by hand; the
  rest are derived, and kama's reader skips a key no field claims without a word (KAMA_GAPS KY-90). glTF-Transform
  `c5cfdeb` reads an extension only where `extensionsUsed` lists it (`packages/core/src/io/reader.ts:73`), so one
  undeclared is dropped unread; three.js r187 makes its four built-in handlers only for an extension the list names
  (`GLTFLoader.js:520-546`), while its plugins read a material's extension whether it is listed or not
  (`getMaterialExtension`, `:913`); neither names one. **Decided:** each kind of object the validator reads `extensions`
  on has its `extensions` read by a reader that keeps each member's name, the extensions the loader reads still read
  inside it, and each name `extensionsUsed` does not list is `UNDECLARED_EXTENSION` at it. **Rejected:** naming it among
  the 34 extensions the loader reads alone, which misses an unknown one; and waiting for KY-90, after which each kind
  still needs an `extensions` member for its names to be handed back.
- **2026-12-19, built: the rules the diff of 2026-12-18 found unnamed, but the image rules, so a primitive's tangent
  space, its morph targets, a skin, its node and its influences, and `UNDECLARED_EXTENSION`** (kama-graphics bac8ecf to
  ec82912), as the owner's two entries above have it, each named as glTF-Validator's source (`40a561d`) names it, at its
  place in the validator's order:
  - **a primitive's tangent space** (bac8ecf): a normal map that needs one, the material's `normalTexture`, an
    anisotropy's or a clearcoat's, on a primitive without both `NORMAL` and `TANGENT`,
    `MESH_PRIMITIVE_GENERATED_TANGENT_SPACE`, a Warning, where the `normalTexture` gives one to generate it from, else
    `MESH_PRIMITIVE_NO_TANGENT_SPACE`; and a `TANGENT` no map of its material needs, or of a primitive with no material,
    `UNUSED_MESH_TANGENT`, a note;
  - **a primitive's morph targets** (57284c9): read, an empty list or target and a name a target cannot have, and a
    count other than its mesh's first primitive's, `MESH_PRIMITIVES_UNEQUAL_TARGETS_COUNT`; linked, each target's
    attributes, their uses, `MESH_PRIMITIVE_MORPH_TARGET_NO_BASE_ACCESSOR` and `_INVALID_ATTRIBUTE_COUNT`, a POSITION's
    bounds, the format by a target's own list, and the alignment and byteStride, shared with the attributes'. A list
    holding an empty target is read as none;
  - **a skin and its node** (a7c93bf, 2656def and 14801b7): a skin on a node with no mesh, `UNSATISFIED_DEPENDENCY`, and
    `NODE_SKIN_WITH_NON_SKINNED_MESH` and `NODE_SKINNED_MESH_WITHOUT_SKIN`, its sets counted as the validator counts
    them; a skin's joints empty or listed twice, `SKIN_NO_COMMON_ROOT`, its inverse bind matrices' uses,
    `SKIN_IBM_ACCESSOR_WITH_BYTESTRIDE`, `SKIN_IBM_INVALID_FORMAT` and `INVALID_IBM_ACCESSOR_COUNT`, and
    `SKIN_SKELETON_INVALID`; and once the file is linked, a skinned node's own transform, an ancestor's,
    `NODE_SKINNED_MESH_LOCAL_TRANSFORMS` and `_PARENT_TRANSFORMS`, its parent, `NODE_SKINNED_MESH_NON_ROOT`, a note, and
    a scene holding it without its joints' root, `NODE_SKIN_NO_SCENE`;
  - **a skin's inverse bind matrices' values** (d5c517a): their data read and checked as an attribute's, and a FLOAT
    MAT4's bottom row other than 0, 0, 0, 1, `ACCESSOR_INVALID_IBM`, as `IbmMatrixFloatChecker`;
  - **a skinned primitive's influences** (1c627f1), after every accessor's data, as `InfluencesChecker` walks them, held
    to the skin with the fewest joints: `ACCESSOR_JOINTS_INDEX_OOB`, `_DUPLICATE`, `ACCESSOR_WEIGHTS_NEGATIVE`,
    `_NON_NORMALIZED`, its sum of each nonzero weight whose joint the vertex names first, rounded to float32 at each,
    held within 2e-7 a weight summed (`validate_accessors.dart:300-330`), and `ACCESSOR_JOINTS_USED_ZERO_WEIGHT`, each
    once at its attribute, counted;
  - **`UNDECLARED_EXTENSION`** (8a71a74, 60e9c29, 19fb7e0, b6c4829 and ec82912), as the owner's "Hand-read names now":
    each of the 29 kinds' `extensions` read for its names, a hand reader keeping them where a derived one read it, the
    records read as `type value` becoming resources that keep theirs; each name `extensionsUsed` does not list named at
    its object's place; and inside each extension the validator loads, one of its 22 the list names, the names within
    it, after the extension's own members, as each `fromMap` reads them last: the 13 material extensions', a texture
    map's `KHR_texture_transform`'s, a texture's `EXT_texture_webp`'s, a channel target's `KHR_animation_pointer`'s, a
    primitive's `KHR_materials_variants`' and its mappings', a node's `KHR_lights_punctual`'s and three `KHR_node_*`'s,
    and the file's `KHR_lights_punctual`'s, each light's and each spot's, and its `KHR_materials_variants`' and each
    variant's. Each `extensions` read, and each extension read for it, is refused where it is not an object or its JSON
    is broken. `issues()` names 85 of the validator's codes.

  **Settled at the step, for the owner to object to,** each following a precedent of the loader's or the validator's:
  - **where the validator's npm build 2.0.0-dev.3.10 and its source differ, the loader follows the source,** as the
    entry above found for four extensions: `NODE_SKINNED_MESH_PARENT_TRANSFORMS`, which the build predates, and
    `NODE_SKINNED_MESH_NON_ROOT` a note (its 2be17ea, #247); a UINT weight read over 4294967295, where dart2js reads the
    validator's `(1 << 32) - 1` as -1 and the build negates each; and the names inside `KHR_materials_retroreflection`
    and the three `KHR_node_*`, which the build does not load;
  - **a primitive whose JOINTS are FLOAT is held to no influence rule:** glTF names that format an error, which the
    loader names (`MESH_PRIMITIVE_ATTRIBUTES_ACCESSOR_INVALID_FORMAT`), and the npm build stops on it with a TypeError;
  - **nothing inside an extension `extensionsUsed` does not list is read for any rule,** an issue, a TEXCOORD set, a
    tangent space or a use, as the validator loads none (`lib/src/utils.dart:545-549`) and glTF-Transform `c5cfdeb`
    reads none (`packages/core/src/io/reader.ts:73`): this reverses the entry above's "each is read where the file does
    not declare it", for `EXT_mesh_features` and `EXT_structural_metadata`, and the precedent it followed, a material
    extension's maps; an object only such an extension names is `UNUSED_OBJECT`. A declared
    `KHR_materials_diffuse_transmission`'s maps are read as the owner's 17 (2026-12-18);
  - **a refusal inside such an extension is kept:** its `extensions`, or a member the loader reads, of the wrong type is
    refused, as the document is read before it is held to the list;
  - **with `loadLights()` off, nothing inside `KHR_lights_punctual`, the root's or a node's, is named,** as a light's
    other issues are not, and a camera's own names are not with `loadCameras()` off;
  - **a variant that is not an object is refused,** where the validator names `ARRAY_TYPE_MISMATCH`, as each is now read
    for its names.

  Each commit's cases were written first, each document listed by glTF-Validator's npm build as the cases want but where
  it differs from the source as above, and its code proved by mutation, each run alone and the code restored byte for
  byte, two or three worktrees side by side: the tangent space's 39, all caught; the morph targets' 79, 72 caught at
  first, the 5 missed each given a case (7cf17ba) and caught on their re-run, and 2 shown equivalent, a normalized FLOAT
  held, which is refused before it is read, and an empty list read whole, which each of its four readers reads alike;
  the skin's 21, 44 and 45, 106 caught at first, the 3 missed given cases (7cf17ba and d5c517a) and caught, and one
  shown equivalent, a normalized FLOAT again; the inverse bind matrices' 17 and the influences' 86, 90 caught at first,
  the 13 missed given cases (4f66ec4) and caught; and `UNDECLARED_EXTENSION`'s 52, 64, 30, 36 and 45, all 227 caught,
  three of them written again where kama refused to build their first form, as a mutation it refuses is not caught.
  Natively on 0.9.1126 in debug, on the 4090: 1,322 cases, none failed (1,277 before). On 0.9.1165 the new code checks,
  the older test files' 12 errors and `@kama/gpu` 0.1.0's left as before; the cube's web code is unchanged to the byte,
  207,841 B on emcc 7.0.4.
- **2026-12-19, the owner: the three rules glTF-Validator names beside `UNDECLARED_EXTENSION`, as it reads an object's
  `extensions`, are named too** (asked once that rule was built, the entry above; the owner: "sounds like they should be
  reported?"). The validator reads each extension of an object in `getExtensions` (`40a561d`,
  `lib/src/utils.dart:528-590`), in the object's order, and names three things there that the loader sees now, since
  each object's `extensions` is read for its names: a value that is not an object, `TYPE_MISMATCH`, an Error, for any
  extension, loaded or not, after which a loaded one is read as an empty object (`getMap`, `:185-205`); an extension it
  loads, one `extensionsUsed` lists among those it reads, on a kind of object it has no reader of it for,
  `UNEXPECTED_EXTENSION_OBJECT`, an Error (`lib/src/errors.dart:798`, a `LinkError`), such as a material's
  `KHR_lights_punctual`, nothing inside it read; and a listed `KHR_materials_unlit` or
  `KHR_materials_pbrSpecularGlossiness`, the two it marks `standalone`, on a material with any other extension, listed
  or not, `MULTIPLE_EXTENSIONS`, a Warning (`:477`), the extension read all the same. **Decided:** each is named as the
  validator names it, at its extension, in its order. **Rejected:** leaving them unnamed, so that the loader lists fewer
  of the validator's issues than the validator on a file that breaks one. **Settled with it, for the owner to object
  to:** an extension the loader reads, listed or not, whose value is not an object stays refused, as every member it
  reads of the wrong type is, and `TYPE_MISMATCH` is named at each other one.
- **2026-12-20, built: the three rules beside `UNDECLARED_EXTENSION`, and CI's red run on the image part's claim made
  green** (kama-graphics 6fffaa0 to 88cccee), as the owner's entry above has them, each named as glTF-Validator's
  source (`40a561d`) names it in `getExtensions`, at its extension, in its order:
  - **CI's run 50558724143 on 5577b6c, red on every leg** (6fffaa0): the gate counts the loader's printed glTF lines and
    found 7, not 5, as the file a printing loader reads used `KHR_lights_punctual` without listing it, so
    `UNDECLARED_EXTENSION` printed twice; that file now lists it, and a case holds it to its one rule. On macOS the
    debug browser legs overflowed the debug wasm stack, 262,144 B, under `GLTFLoader.parse`: a debug build gives each
    local its own slot, and the document cases' one function held a 164,736 B frame, 269,936 B down the chain, read
    with `wasm-dis`. Split in four, the largest is 57,616 B and the chain 162,816 B. Its run, 50567539659, was green on
    all three legs;
  - **`TYPE_MISMATCH`** (dbdad37), an Error, at an extension whose value is not an object, before
    `UNDECLARED_EXTENSION`, listed or not, its words naming the value's kind: each `extensions` reader keeps each name
    with its value's kind (`GltfExtensionName`, `peekKind` before a skip), a name given twice keeping its first place
    and its last value, as the validator's map does and its npm build confirms;
  - **`UNEXPECTED_EXTENSION_OBJECT`** (8b807ce), an Error, at an extension the validator loads on a kind of object it
    has no reader of it for, `describedAt` mirroring the descriptors under `lib/src/ext/`: the file's
    `KHR_lights_punctual` and `KHR_materials_variants`, a node's `KHR_lights_punctual` and three `KHR_node_*`, a
    material's 13, a primitive's `KHR_materials_variants`, a texture's `EXT_texture_webp`, a texture map's
    `KHR_texture_transform` and a channel target's `KHR_animation_pointer`; `KHR_mesh_quantization` has none, and an
    extension inside another none. Nothing inside it is read;
  - **`MULTIPLE_EXTENSIONS`** (7eb2032), a Warning, at a listed `KHR_materials_unlit` or
    `KHR_materials_pbrSpecularGlossiness`, the two descriptors marked `standalone`, on a material with another
    extension, before what is inside it, which is still read;
  - **a node whose every extension is `UNEXPECTED_EXTENSION_OBJECT` is `NODE_EMPTY`** (88cccee), found comparing the
    third rule's document with the npm build: `getExtensions` keeps no such extension (`lib/src/utils.dart:556-559`),
    so its `NODE_EMPTY` (`lib/src/base/gltf.dart:288`) finds the node empty where the loader counted every member.

  `issues()` names 88 of the validator's codes. **Settled at the step, for the owner to object to:** an `extensions`
  member that is itself null or not an object is left as before, refused where a hand reader reads it, and a null
  read as absent where a derived one does, which kama cannot tell apart until its KY-90; and a
  `KHR_materials_diffuse_transmission`'s maps are a texture map's place, as the owner's 17 of 2026-12-18 read them.
  **Found on the way, outside the three rules, not named yet:** `MESH_PRIMITIVE_TOO_FEW_TEXCOORDS` at a
  `KHR_materials_variants` mapping's material, which the validator names as it links the mapping
  (`lib/src/ext/KHR_materials_variants/KHR_materials_variants.dart:224-232`); and `INCOMPLETE_EXTENSION_SUPPORT`, a
  note at each `KHR_animation_pointer` it loads (`khr_animation_pointer.dart:46`). Each case was written first, its
  document listed alike by the npm build, and each rule's code proved by mutation after the push, each alone and
  restored byte for byte: `TYPE_MISMATCH`'s 45, `UNEXPECTED_EXTENSION_OBJECT`'s 41 and `NODE_EMPTY`'s 9, all caught;
  `MULTIPLE_EXTENSIONS`' 16, 15 caught and one shown equivalent, `standsAlone` asked at any object, since only a
  material reaches it past `UNEXPECTED_EXTENSION_OBJECT`. Natively on 0.9.1126 in debug, on the 4090: 1,330 cases, none
  failed (1,322 before); the debug web leg in headless Chrome for Testing, 1,400 cases and 23 goldens; over the 18
  samples, the 12 alike and 6 differing as on ec82912; the cube's web code 207,841 B. CI's run 50574773819 on 88cccee
  was green on all three legs.
- **2026-12-20, the owner: the facts glTF-Validator's image rules read come from a header read in `@kama/image`**
  (asked as the Linux box reached GFX-2's second part, "@kama/image header read (Recommended)"). Of the validator's nine
  image rules three read no image: a buffer view of an image with a stride, `IMAGE_BUFFER_VIEW_WITH_BYTESTRIDE`
  (`lib/src/base/image.dart:111`); a texture's source of another type than JPEG or PNG, or WebP under
  `EXT_texture_webp`, `TEXTURE_INVALID_IMAGE_MIME_TYPE` (`texture.dart:80`, `ext_texture_webp.dart:79`); and an
  image's `mimeType` outside the list, `VALUE_NOT_IN_LIST`, which the loader does not read yet. Six read the image:
  `IMAGE_UNRECOGNIZED_FORMAT`, a Warning, `_DATA_INVALID` and `_UNEXPECTED_EOS`, `_MIME_TYPE_INVALID`,
  `_NON_ENABLED_MIME_TYPE`, `IMAGE_NPOT_DIMENSIONS`, a note, and `IMAGE_FEATURES_UNSUPPORTED`, a Warning
  (`lib/src/data_access/resources_loader.dart:159-260`), each from the image's header alone
  (`image_decoder.dart`): its format by signature, a JPEG to its frame header, a PNG to its first IDAT, its colour
  chunks and pixel aspect, a WebP its first chunk with its animation and ICC flags; an image is fetched only where the
  validator keeps none of its extensions (`:175`). glTF-Transform reads headers too, in its own `ImageUtils`
  (`packages/core/src/utils/image-utils.ts`: `getSize`, a PNG's size from bytes 16 to 23); three.js hands an image to
  the browser (`ImageBitmapLoader`); Godot decodes it whole, PNG then JPEG by trial, "lenient with bogus glb files which
  do exist in production" (`gltf_document.cpp`, `_parse_image_bytes_into_image`); Bevy decodes it whole
  (`Image::from_buffer`); glTFast sniffs its signature (`ImageFormatDetection.cs`); none of the four names an image
  rule. **Decided:** `@kama/image` reads each format's header, no pixels decoded, and the loader names the six from it
  (`@kama/image`'s IMG-14). **Rejected:** header readers of the loader's own, a second reader of each format beside
  `@kama/image`'s decoders; and a whole decode at parse, PNG alone today, and on the web JPEG and WebP through the
  browser's decoder, which a parse cannot wait for (`@kama/image`'s decision 5). The three that read no image come
  first.
- **2026-12-20, the owner: a KTX2 image is recognized where the file lists `KHR_texture_basisu`, as the validator
  treats its own `EXT_texture_webp`** ("Recognize KTX2 (Recommended)", asked again after the owner's "is option 1 the
  production answer? what do others do?" on following the validator). The validator detects KTX2's signature and has no
  reader of it (`image_decoder.dart:149-153`, its `parseStreamAsync` none), and does not know `KHR_texture_basisu`: its
  npm build names `IMAGE_UNRECOGNIZED_FORMAT` at a KTX2 image and `VALUE_NOT_IN_LIST` at its `image/ktx2`, as tried
  here, so a level of KTX2 textures, GFX-2's, would carry a Warning on every texture. That is a gap the validator
  owns: its issue #177, "Add support for KTX textures and KHR_texture_basisu?", open since 2022-02-07, where its
  maintainer answered the next day "This feature is going to be included in the upcoming validator release", which
  `40a561d` does not hold. The extension's specification allows `image/ktx2` for an image its `source` names
  (`KHR_texture_basisu/README.md:32`). three.js loads one through its `GLTFTextureBasisUExtension` and KTX2Loader
  (`GLTFLoader.js:1503-1547`); Godot's `GLTFDocumentExtensionTextureKTX` decodes an `image/ktx2` with
  `load_ktx_from_buffer`; glTFast through KTX for Unity; glTF-Transform reads its size from its header
  (`KTX2ImageUtils.getSize`, `khr-texture-basisu/texture-basisu.ts:43-63`); Bevy decodes KTX2 but marks the extension
  unsupported (its #19104). The validator adds `image/webp` to the types it allows where `EXT_texture_webp` is loaded
  (`ext_texture_webp.dart:32`) and names `TEXTURE_INVALID_IMAGE_MIME_TYPE` at its source of another type (`:79`).
  **Decided:** where `extensionsUsed` lists `KHR_texture_basisu`, `image/ktx2` is a type an image may declare, a KTX2
  image's header is read through `@kama/image` for its size, so `IMAGE_NPOT_DIMENSIONS`, and a `KHR_texture_basisu`
  source of another type is `TEXTURE_INVALID_IMAGE_MIME_TYPE`, a departure from the validator written down with its
  #177. Where the file does not list the extension, a KTX2 image is unrecognized, as the validator has it.
  **Rejected:** following the validator there, a Warning on every texture of a correct file that the specification
  allows.
- **2026-12-20, the owner: an image's four other rules that read no image are named with the three** ("Name them now
  (Recommended)", asked as the Linux box laid the three out from glTF-Validator's source, `40a561d`). Beside its
  `mimeType`, the validator's `Image.fromMap` (`lib/src/base/image.dart:39-95`) names a `bufferView` with no `mimeType`,
  `UNSATISFIED_DEPENDENCY`, an Error (`:51`); both a `bufferView` and a `uri`, or neither, `ONE_OF_MISMATCH`, an Error
  (`:57`); and its `uri` as `Buffer.fromMap` names a buffer's (`buffer.dart:48-80`): `URI_GLB`, a note, and a parsed
  data uri's `DATA_URI_GLB` in a .glb (`:66`, `:78`), and any other through `getUri` (`lib/src/utils.dart:171-183`),
  `NON_RELATIVE_URI` or `INVALID_URI`. Its `link` (`image.dart:101-115`) marks its view's use, an image's,
  `BUFFER_VIEW_TARGET_OVERRIDE` where the view's target or an earlier use says vertex data or indices
  (`buffer_view.dart:51-63`, `:108-112`), just before `IMAGE_BUFFER_VIEW_WITH_BYTESTRIDE`. None of them reads an image,
  and the entry of 2026-12-18 left an image's `uri` and `mimeType` "with the step that draws it, its validator rules
  with it", which GFX-2's second part is. **Decided:** each named in this step, in the validator's order, an image's uri
  through the checks a buffer's takes. A data uri whose declared media type is not its content's, `INVALID_URI`
  (`image.dart:83-90`), reads the image's signature, so it comes with `@kama/image`'s IMG-14. **Rejected:** the three
  alone, the issue list differing from the validator's at those images until the step that draws them.
- **2026-12-20, the owner: an AVIF image follows glTF-Validator** ("Follow the validator (Recommended)", asked with the
  KTX2 entry above in view). The validator does not read `EXT_texture_avif` (`lib/src/ext/`, 22 extensions), so an
  image of `image/avif` is `VALUE_NOT_IN_LIST`, a Warning, where the file lists the extension too. Unlike
  `KHR_texture_basisu`, the extension is not ratified: Khronos' registry has no `extensions/2.0/Vendor/EXT_texture_avif`
  on `main`, and its specification is the open KhronosGroup/glTF#2235, "EXT_texture_avif", since 2022-12-22, beside the
  open #1866, "Enhancement: AVIF support", since 2020-09-19 (read through GitHub's API on 2026-12-20). three.js r187
  reads it (`GLTFTextureAVIFExtension`, `GLTFLoader.js:1603`), and so does glTF-Transform, whose documentation says it
  allows "the `image/avif` MIME type", which "without the Extension" would "yield an invalid glTF document, under the
  stricter core glTF specification" (`packages/extensions/src/ext-texture-avif/texture-avif.ts:66-68`); Godot,
  glTFast and Bevy do not read it. The loader reads its `source` for what it names, `UNUSED_OBJECT` (the owner's
  "Option 1, both lists", 2026-12-18). **Decided:** `image/avif` is not a type an image may declare, and an
  `EXT_texture_avif` source's type is not checked, as the validator has it, since no ratified specification allows the
  type; revisited if #2235 merges. **Rejected:** recognizing it as KTX2 is, which would also have `@kama/image` read
  AVIF's header, its size from ISOBMFF's `ispe` box, as glTF-Transform's `AVIFImageUtils.getSize` does.
- **2026-12-20, built: an image's rules that read no image** (kama-graphics acbfbb8 to 39f50d2), as the owner's four
  entries above have them, each named as glTF-Validator's source (`40a561d`) names it, in its order:
  - **`VALUE_NOT_IN_LIST` at an image's `mimeType`** (acbfbb8), a Warning, as `getString` names a value outside its list
    and keeps it (`lib/src/utils.dart:147-169`): `image/jpeg` and `image/png`, `image/webp` where the validator loads
    `EXT_texture_webp`, and `image/ktx2` where `extensionsUsed` lists `KHR_texture_basisu`, the departure (#177),
    `image/avif` never, its words naming the types the file allows;
  - **`UNSATISFIED_DEPENDENCY` and `ONE_OF_MISMATCH`** (ccdd060), each an Error, after the `mimeType`'s and before the
    image's extensions': a `bufferView` with no `mimeType`, at the `bufferView`, and both a `bufferView` and a `uri`, or
    neither, at the image;
  - **an image's `uri` held as a buffer's** (30e1ce6), a buffer's uri checks made one function both call: `URI_GLB`, a
    note, in a .glb; a data uri `DATA_URI_GLB` in a .glb, or `INVALID_URI` where it does not parse, one with no `,`
    among them, as Dart's `UriData` refuses one and `Uri.parse` sends a `data:` uri to it too, so `getUri` names it; and
    any other uri `NON_RELATIVE_URI` or `INVALID_URI` as a buffer's is. A buffer's data uri keeps
    `BUFFER_DATA_URI_MIME_TYPE_INVALID`;
  - **an image's view** (b9be7c3), as the images link after the accessors and before the meshes: its use, an image's,
    `BUFFER_VIEW_TARGET_OVERRIDE` at its `bufferView` on a view whose target or earlier use says vertex data or indices,
    and at a primitive's attribute or indices on a view an image used first; then `IMAGE_BUFFER_VIEW_WITH_BYTESTRIDE`,
    an Error, at its `bufferView`;
  - **`TEXTURE_INVALID_IMAGE_MIME_TYPE`** (39f50d2), an Error, last, after each skinned primitive's influences, as
    `validateResources` runs after the accessors' data (`lib/src/data_access/resources_loader.dart:68-80`): every
    texture's own source not `image/jpeg` or `image/png` first, then texture by texture, in the order the file gives its
    extensions, an `EXT_texture_webp` the validator loads whose source is not `image/webp`, and a `KHR_texture_basisu`
    the file lists whose source is not `image/ktx2`, the departure; an `EXT_texture_avif`'s source not held.

  `issues()` names 90 of the validator's codes. **Settled at the step, for the owner to object to:** a `uri` or
  `mimeType` that is not a string is refused at it by kama's reader, as every member of the wrong type is; an image with
  neither a `bufferView` nor a `uri` is named and not refused, since nothing draws an image yet, whether a map naming
  one is refused coming with the step that draws maps; and a texture's source is held to the type its image declares, as
  the validator holds it first (`_source?.mimeType ?? _source?.info?.mimeType`), the type its bytes give where it
  declares none and an image's data uri's declared type against its content (`image.dart:83-90`) each coming with
  IMG-14's header read. Each case was written first and seen red, but one green on its first run, a texture's extension
  `extensionsUsed` does not list holding its source to no type, and each document was listed alike by the npm build,
  `image/ktx2` under `KHR_texture_basisu` and that extension's source aside. Natively on 0.9.1126 in debug, on the 4090:
  1,351 cases, none failed (1,330 before); the debug web leg in headless Chrome for Testing, 1,421 cases and 23 goldens;
  over the 18 samples, the 12 alike and 6 differing as on 88cccee; the cube's web code 207,841 B. Pushed at the owner's
  word; CI's run 50702666564 on 39f50d2 is read by the next session, which then runs each commit's mutations, each
  alone.

  **Proved the next session:** CI's run 50702666564 on 39f50d2 was green on all three legs. Each commit's mutations ran
  alone at its commit, three worktrees side by side, each file restored byte for byte, 130 in all: 129 caught and one
  shown equivalent.
  - **acbfbb8:** all 32 caught. kama refused one as written, the type read in any case, and caught it when written to
    build.
  - **ccdd060:** 22 of 23 caught. The dependency named before the type is equivalent: `VALUE_NOT_IN_LIST` needs a
    `mimeType` and `UNSATISFIED_DEPENDENCY` needs none, so the two never fire for one image.
  - **30e1ce6:** all 23 caught. Two needed a second run:
    - one built only when written again, the image's uri pointer at the image;
    - one was missed until a case was added: the validator names `ONE_OF_MISMATCH` before anything about the uri, and
      no case held that order.
  - **b9be7c3:** all 20 caught.
  - **39f50d2:** all 32 caught. One was missed until the extensions case gained a texture whose `EXT_texture_avif` names
    an `image/avif` image: holding AVIF's source as a texture's own.

  The two cases are kama-graphics 6233d57, each document listed alike by the npm build: 1,352 cases natively in debug,
  none failed.
- **2026-12-20, the owner: `@kama/image`'s header read gives one `ImageInfo` for every format, built from each format's
  own header, and PNG's decode reads its header through it** ("ImageInfo over format headers (Recommended)", asked
  again after the owner's "is option 1 the production answer? what do peers do?", and "Yes, one parse (Recommended)";
  IMG-14's two questions). Every library read at source that day that reads several formats gives one shared facts type
  and keeps a format's own facts on that format's type, which its decode reads through: Skia's `SkCodec` and
  `SkEncodedInfo`, image-rs' `ImageDecoder` over the `png` crate's `Info`, Wuffs' `image_config`, stb_image's
  `stbi_info`, and libpng's `png_read_info` before every decode; glTF-Validator has one `ImageInfo`, and glTF-Transform
  one `ImageUtilsFormat` a format, a fact a call. **Decided,** with its reasons in `@kama/image`'s decision 6
  (AGENTS.image.md § Decided, its evidence RESEARCH § 6): an `ImageInfo` of the image's format, size, stored channels and
  bits, alpha, `ColorSpace`, pixel shape and frames, from one `readHeader(bytes:)` that tells the format by its
  signature, in a module that imports no decoder; each format module keeping its own header type, KTX2's with IMG-5; and
  one parse of a PNG to its first IDAT for the header read and the decode. The loader's six rules that read an image,
  and a texture's source held to the type its bytes give, read `ImageInfo`. **Rejected:** `ImageInfo` alone, a header
  type a format with no shared one, the facts as a decoded image's `PixelFormat`, and a PNG header reader beside its
  decode.
- **2026-12-20, built: `@kama/image`'s header read, PNG's and JPEG's, and `ImageInfo`** (kama-image ed524f5, b7d9c16
  and ecdfc53, IMG-14's first three parts, and 13ee528's cases), as the owner's entry above decides it:
  - **PNG's** (ed524f5): `image::png::readHeader` and `PngHeader` read to the first IDAT. The decode now reads its header
    through that same parse, so the two agree on every fact and every refusal before the image data. It also reads
    `pHYs` and `acTL`, which the decode never read, each as libpng's chunk table takes it: 9 and 8 bytes, before IDAT,
    once.
  - **`ImageInfo` and `image::header::readHeader`** (b7d9c16): one value for every format. It gives the format, size,
    channels with alpha counted, bits, alpha, colour space, pixel shape and frames. The read tells the format by the
    signature's first byte, and its module imports no decoder.
  - **JPEG's** (ecdfc53): `image::jpeg::readHeader` and `JpegHeader` read to the frame header (SOF). They refuse a file
    as libjpeg-turbo refuses it up to there (read at source, `a09e1684e4`), and read a JFIF's density and whether an ICC
    profile is present as libjpeg-turbo does.

  **Settled at the step, for the owner to object to** (kama-image's decision 6, settled while building):
  - a palette PNG with no PLTE is refused at its first IDAT, before that chunk's CRC, as `png_read_info` refuses it;
  - channels are counted as glTF-Validator counts them: a `tRNS`'s alpha is a channel, a palette's entries are colour,
    and a palette's bits are its index's;
  - JPEG's read is stricter than libjpeg-turbo in three places: a byte before a marker that belongs to no marker, a
    segment's length below 2 (the validator refuses both, its own `invalid_image_data.jpg` among them), and 2 or 5 to
    10 components, as stb_image refuses them;
  - a four-component JPEG (CMYK or YCCK) is 3 channels of colour, with `components()` 4;
  - JFIF densities that differ make the pixels not square.

  Where the validator reads a file otherwise, the loader's rules follow the validator from the format's own header type:
  - it refuses a four-component JPEG as invalid data;
  - it reads no JFIF density;
  - it refuses a `pHYs` of the wrong length, which libpng drops.

  Each case was written first and seen red; JPEG's builds its files marker by marker. The validator's `cyan.jpg`, read
  to its frame header, gives the facts the validator reports. Every single-bit flip and every cut of a JPEG header is
  read or refused with no trap, and the PNG sweep holds each flip's and each cut's header read to its decode. On 0.9.1165
  (kyoten's pin) `tools/test.sh` is green: 1,933 cases natively and on wasm under node, debug and release (1,401 before),
  and the sweep in debug and release. Natively on 0.9.1111, the package's own pin, 1,933 cases.

  **Proved by mutation:** each mutation ran alone at ecdfc53, two worktrees side by side, each file restored byte for
  byte, 141 in all: 137 caught and four shown equivalent.
  - **PNG's header read and `ImageInfo`** (ed524f5 and b7d9c16): 47 of 50 caught, two of them by hanging, the decode
    read past a cut and past `IEND`. Three are equivalent:
    - a `pHYs` and an `acTL` taken after the image data: the header read stops at the first IDAT, and the decode gives
      neither chunk's facts;
    - an `acTL` of 8 bytes or more: its frames are read as 0 unless it is 8 bytes, so it is not taken either way.
  - **JPEG's** (ecdfc53): 90 of 91 caught, 75 at first and 15 once 13ee528 added cases that hold:
    - RST0 and RST7 passed over;
    - SOF10 read as progressive and SOF11 as lossless, each as a frame;
    - a horizontal sampling factor of 5 and a vertical one of 0 refused;
    - no ICC profile where a marker numbered 0, or one past its count, stands beside a whole one;
    - an `ICC_PROFILE` APP2 of 13 bytes as none of a profile's;
    - an APP0 of 13 bytes, and JFIF in APP1, as no JFIF;
    - a JFIF density of 1 by 0 as square;
    - a 12-bit JPEG's info as 12 bits.
    The one equivalent is `squarePixels()` without its `!hasJfif` test: the read writes a density only where it reads a
    JFIF, so without one the density is 0 and the pixels square either way.

  At 13ee528, with its cases, `tools/test.sh` on 0.9.1165 is green: 1,940 cases on every leg, the sweep and every leg's encoded bytes alike. Not pushed: WebP's and KTX2's header reads come next, then the loader's six image rules through `ImageInfo`.
- **2026-12-20, built: `@kama/image`'s WebP header read** (kama-image 117cc97, IMG-14's fourth part, and a5b9ec0's
  case), as the owner's entry above decides it:
  - **`image::webp::readHeader` and `WebPHeader`** read the RIFF header. Then they read a simple file's one frame, or
    an extended file's VP8X and every chunk after it, to the RIFF's end. Each frame's bitstream header is read, and no
    pixel. A file is refused as libwebp's demuxer refuses it (`src/demux/demux.c` and the `VP8GetInfo` and
    `VP8LGetInfo` it calls, at `8d94efee91`, read at source). Chrome and Firefox both read WebP through that demuxer
    (`WebPDemuxPartial`: blink's `webp_image_decoder.cc` at `e53da48072`, Firefox's `nsWebPDecoder.cpp` at `566fc83f68`).
  - **Its facts:**
    - the size (the canvas's, for an extended file);
    - simple or extended;
    - lossy, lossless, or both across an animation's frames;
    - alpha and an ICC profile;
    - animated, the frame count, and the loop count.
  - **`ImageInfo` from it:** `ImageFormat::WebP`, told by its first byte, `R`. It has 3 channels, or 4 with alpha, at 8
    bits, with square pixels. Its frames are the animation's `ANMF` chunks, or 1. Its colour space is the ICC profile's,
    or unspecified.

  **Settled at the step, for the owner to object to** (kama-image's decision 6, settled while building):
  - **Reserved VP8X flag bits are refused,** as the demuxer's `IsValidExtendedFormat` refuses them. RFC 9649 § 2.7 has
    readers ignore them.
  - **A VP8X that is not 10 bytes is refused.** The demuxer reads a longer one, but `WebPGetFeatures` refuses it, and
    Chrome reads a still opaque file through `WebPGetFeatures`.
  - **Alpha is VP8X's flag, as the demuxer reports it:** an `ALPH` without the flag, or a simple file's, is dropped,
    where `WebPGetFeatures` would keep it.
  - **An ICC profile is the flag with an `ICCP` chunk,** as Firefox reads it.
  - **With no `ICCP`, the colour is unspecified,** as decision 6 says, and not the sRGB that RFC 9649 § 2.7.1.4 says
    SHOULD be assumed.

  **Where the validator reads a WebP otherwise,** the loader's rules settle it when they are built. The validator reads
  only the first chunk's 30 bytes, so it reads a file that the demuxer refuses past them. Its colour flag is VP8X's ICC
  bit alone, with or without an `ICCP` chunk. And it takes sRGB.

  **How it was tested.** Each case was written first and seen red, on WebPs built chunk by chunk:
  - glTF-Validator's own four WebP files (`40a561d`, Apache-2.0) give the validator's facts, 256 by 128, `rgb` or
    `rgba`, 8 bits. The one difference is the colour, as settled.
  - Three files made by libwebp 1.3.2's encoder through Pillow 10.2.0 give the facts Pillow reads back through the
    demuxer: lossy with alpha, an ICC profile, and an animation of three lossless frames that loops twice.
  - Every single-bit flip and every cut of three of these files is read or refused, with no trap.
  - On 0.9.1165 (kyoten's pin) and on 0.9.1111 (the package's own), `tools/test.sh` is green at 117cc97: 2,067 cases
    natively and on wasm under node, in debug and release, plus the sweep, with every leg's encoded bytes alike.

  **Proved by mutation:** 182 mutations, each run alone at 117cc97 in two worktrees side by side, each file restored
  byte for byte. 181 were caught, one of them only once a5b9ec0's case was added: that case reads a VP8 chunk of exactly
  10 bytes, as `VP8GetInfo` reads it. One is equivalent: a VP8L chunk's `padded < 5` against `< 6`, since a padded size
  is always even. At a5b9ec0, 2,068 cases pass natively in debug. Not pushed: KTX2's header read comes next, then the
  loader's six image rules through `ImageInfo`.
- **2026-12-21, the owner: KTX2's header read refuses what libktx refuses, and holds a KTX2's own facts now**
  ("libktx's (Recommended)" and "Hold them now (Recommended)"; kama-image's decision 6). Each question was asked with
  the readers read at source. The engines' KTX2 readers disagree widely on what they refuse:
  - **libktx** (`ktxTexture2_constructFromStreamAndHeader`, KTX-Software `7078dfd`) is Khronos' reference loader, and
    Godot 4 reads KTX through it (`modules/ktx`, `1c20993`). It checks the header, that every region and level is
    inside the file, the levels' order, the DFD's size and samples, and an sRGB format's transfer.
  - **Basis Universal's `ktx2_transcoder::init`** (`c9891ef`), three.js' path for a Basis file, refuses every format
    but Basis and ASTC.
  - **ktx-parse** (`d54092f`, three.js) and the **`ktx2` crate** (`d18d65f`, Bevy at `addd6a4`) check only that the
    regions are inside the file.
  - **`ktx validate`** checks every rule the specification states.

  libktx's refusals are taken, as PNG's read follows libpng, JPEG's libjpeg-turbo and WebP's libwebp's demuxer.
  `Ktx2Header` holds what the read checks: `vkFormat`, the size with depth, layers, faces, levels, supercompression,
  the DFD's colour model and an animation's `KTXanimData`. `@kama/graphics`' `KHR_texture_basisu` rules read these, as
  libktx's own glTF check does, rather than waiting for IMG-5's decode, which adds the level data and transcoding.

  **Settled at the step under kama-image's decision 6,** and shown to the owner beside the questions, to object to:
  - **Colour:** the DFD's primaries and transfer become a `ColorSpace` wherever it names them, and anything else is
    unspecified, as three.js' `parseColorSpace` gives no colour space for other primaries.
  - **Channels, bits and alpha:** read from the DFD's samples, as glTF-Transform's `getChannels` counts them.
  - **Frames:** the layers where `KTXanimData` marks an animation (the specification's § Animation Sequence), else 1.
  - **Square pixels:** always, since KTX2 holds no pixel aspect.
- **2026-12-21, built: KTX2's header read** (IMG-14's fourth part, kama-image `eefe965` and `2b7063a`):
  `image::ktx2::readHeader`, `Ktx2Header` and `Ktx2Supercompression`, as the owner decided above, and
  `ImageFormat::Ktx2`, told by its first byte, `0xAB`. It reads in libktx's order (KTX-Software `7078dfd`, read at
  source):
  - the header as `ktxCheckHeader2_` checks it, the `vkFormat` against libktx's own lists;
  - every region and level inside the file, each level's length and its place in the levels' span;
  - the DFD as `ktxFormatSize_initFromDfd` and dfdutils' `interpretDFD` read it, and the constructor's checks of it;
  - the key/value data as `ktxHashList_Deserialize` reads it, with `KTXorientation`'s and `KTXanimData`'s checks;
  - the supercompression global data.

  It reads no level's data. `info()` gives `ImageInfo`, its channels, bits and alpha from the DFD's samples.

  **Settled while building it, for the owner to object to** (kama-image's decision 6):
  - **Stricter than libktx in five places,** each where libktx reads other bytes than the file names, or has no single
    answer:
    - S1: the DFD straight after the level index, where libktx reads it whatever its offset says;
    - S2: every level inside the levels' span, where libktx's check wraps around below the smallest level;
    - S3: a descriptor block's size a multiple of 4, where libktx's walk steps by whole words;
    - S4: a basic block of at least 24 bytes before its samples are counted, where libktx's count wraps around;
    - S5: `KTXorientation` and `KTXanimData` each given once. Which entry libktx finds depends on its hash table: of
      two, the second; of ten, the first.
  - **A KTX 1 file is `Unsupported` at byte 5.** A file whose first bytes are not KTX2's is `Signature` at the first
    that differs, even one shorter than the identifier, which libktx calls cut short.
  - **A width, height, depth or layer count past `isize` is `Limit`** at its field, which happens on wasm32 alone.
  - **A block format's channels come from its model and the Khronos Data Format specification's channel ids,**
    where glTF-Transform's `getChannels` counts only uncompressed and Basis formats.

  **How it was tested.** The read is held to libktx itself: `tools/reference/ktx2.sh` builds a harness on libktx and
  records its answer for each fixture. The fixtures are 32 files `ktx create` wrote and 191 crafted field by field,
  each keeping or breaking one of libktx's rules. Each file has the read's own answer, kind and byte or facts, and must
  give libktx's facts or a refusal of the kind libktx's error names. The exceptions are S1 to S5's seven files, each
  listed with its reason and each required to differ, and the cut KTX 1 file. Besides those:
  - 306 `vkFormat`s on an sRGB file and a linear one, 612 rows held to libktx;
  - a size of 2³¹ in each of four fields, read as libktx reads it natively and `Limit` on wasm32;
  - every single-bit flip and every cut of five files, each read or refused with no trap.

  Against a stub reader, 324 of 2,581 cases failed first. At `2b7063a`, on 0.9.1232 (kyoten's pin) and 0.9.1111 (the
  package's own), `tools/test.sh` is green: 2,755 cases natively and on wasm under node, in debug and release, plus the
  sweep, with every leg's encoded bytes alike. kama 0.9.1111 refuses `try cast<isize>` of the literal 2³¹ for wasm32
  while compiling, so the test makes the value at run time; 0.9.1232 builds it.

  **Proved by mutation:** 255 mutations of `eefe965`, each alone, in three worktrees natively and seven on wasm, where
  only a 32-bit `isize` reaches the `Limit` code. 197 were caught at first, and the other 53 that needed a case were
  caught once `2b7063a` added one (a crafted file each, with libktx's answer). Most of those 53 were in the DFD: the
  rebuilt `bytesPlane0`, `interpretDFD`'s walk, depth and stencil after another channel, and the block formats'
  channels. The 53 also brought S5's first `KTXorientation` fixture. Four are equivalent:
  - more than 33 levels against 32, since a chain of 33 needs a size of 2³², past every 32-bit field;
  - a level starting past the span, whose length then runs past it too;
  - ETC1S's rebuilt `bytesPlane0` of 8 against 16, which only the 255 limit reads;
  - a channel's size added up against its last sample's, which is only compared with 0.

  One was code with no effect, ETC1S's rebuilt `bytesPlane1`, which only the 16-byte block check would read, and that
  check never covers ETC1S. It was removed. Pushed at the owner's word, kama-image `1a91770..2b7063a`; CI's run
  50840739942 on `2b7063a` was green on all three legs. The loader's six image rules that read an image come next,
  through `ImageInfo`.
- **2026-12-21, the owner: `@kama/image` 0.1.1 is readied on the Linux box and published from the Mac** ("Option 1 is
  fine... let me know when it is ready and I will publish on the other box with the registry project", and "The Mac").
  IMG-14's header reads were pushed (kama-image `2b7063a`) while the registry held 0.1.0 alone, and kama-graphics' CI
  installs `@kama/image` from the registry at its lock's version, so the first rule importing `image::header` would be
  red there until a version holding it is published. **Decided:** the Cargo book's "Working with an unpublished minor
  version", as web-and-native.md § Decided of 2026-12-13 has it: kama-image's manifest says 0.1.1 (`0ae1e30`), and
  kama-graphics builds on the checkout through a git-ignored `kama.local.json` in each of its two projects while the
  rules are written, none pushed. Once the rules are green on it, so the API about to be frozen has met its first
  consumer, kama-image is released as 0.1.0 was (`a2f584b`): a commit dating `[Unreleased]`, an annotated tag
  `v0.1.1`, the gate green on kyoten's pin and on the package's floor, 0.9.1111, and `kama publish --dry-run` read. The
  owner then publishes it from the Mac through kama-registry, and the Linux box never does. After that, kama-graphics'
  two manifests name `^0.1.1`, their locks come from the registry, the overrides go, and the rules are pushed.
  **Rejected:** publishing from this machine; and pushing the rules against an unpublished version, CI red until it is.
- **2026-12-21, the owner: `IMAGE_FEATURES_UNSUPPORTED` reads the facts `ImageInfo` gives** ("ImageInfo's facts
  (Recommended)"). The rule is a Warning that an image carries colour information other than the default, non-square
  pixels or animation (glTF-Validator `40a561d`, `resources_loader.dart:243-247`). The validator decides it with its own
  2019 header reader (`image_decoder.dart`): a PNG's `iCCP`, `gAMA` and `cHRM` (`:418-444`, `gAMA` 45455 sRGB and
  100000 linear, else custom) and `pHYs`; a WebP's `VP8X` ICC and animation flags (`:723-724`); nothing of a JPEG; no
  APNG frames and no `cICP`. glTF's specification has since said a JPEG should carry no ICC profile and a PNG no
  animation, `cICP` and more (its PR #2663, merged 2026-10-02), and the validator has not followed: its #21, open
  since 2017, still lists such checks to do. Measured over Khronos' glTF-Sample-Assets, 925 textures, each read to
  64 KiB (the Linux box's `.scratch/kg-tools/cases/2026-12-21/features-survey/`): PNG 531, the validator naming 4,
  `ImageInfo` under the validator's three conditions the same 4, and the specification's whole list 11, adding files
  that state only sRGB, `sBIT` or `eXIf`; JPEG 298, 0, 14 and 14, each of the 14 holding an ICC profile; KTX2 60 and
  WebP 36, none. No peer names an image rule: three.js, Godot, Bevy and glTFast pass over these facts. **Decided:** the
  validator's three conditions on what `@kama/image`'s `ImageInfo` reads, so a JPEG's ICC profile, a PNG's `cICP` and
  an APNG's frames count, a departure from the validator written down with #2663 and #21, as KTX2's was with #177. Of
  the loader's 18 sample models, VirtualCity's five JPEGs with an ICC profile carry it. **Rejected:** the validator's
  facts exactly, which leaves an ICC JPEG the specification now warns of unnamed and needs each format's raw chunks
  read beside `ImageInfo`; and the specification's whole list, which warns of a PNG stating only sRGB, glTF's own
  default, and needs chunk facts `ImageInfo` does not hold.
- **2026-12-21, the owner: a `KHR_materials_variants` mapping's material is held to its primitive's TEXCOORD sets now**
  ("Hold them now (Recommended)", asked as item 3 of the Linux box's list, found on 2026-12-20 beside the three rules).
  glTF-Validator links each mapping of a primitive's `KHR_materials_variants` before the primitive itself
  (`lib/src/base/mesh.dart:86-97`), and where the file's `extensions` gives the extension, holds the mapping's
  material's maps to the primitive's sets as it holds the primitive's own material's: one past them
  `MESH_PRIMITIVE_TOO_FEW_TEXCOORDS` at the mapping's `material`, else that set used
  (`lib/src/ext/KHR_materials_variants/KHR_materials_variants.dart:186-240`).
  The loader held the primitive's own material alone, so it missed the Error and named `UNUSED_OBJECT` at a set only a
  variant's material reads. No peer validates it: glTFast reads variants, three.js r187 leaves them to a third-party
  plugin (`GLTFLoader.js:110`), and Bevy marks them unsupported (`lib.rs:115`). **Decided:** as the validator, each
  mapping in its order before the primitive's other issues, its sets counted as read, where the file lists the
  extension and gives it. **Rejected:** waiting for the step that draws variants, the Error missed and a wrong note named
  until then.
- **2026-12-21, the owner: `INCOMPLETE_EXTENSION_SUPPORT` is named now** ("Name it now (Recommended)", the same list's
  item 3). glTF-Validator adds it, a note, at each channel target's `KHR_animation_pointer` it loads
  (`lib/src/ext/KHR_animation_pointer/khr_animation_pointer.dart:46`: "Validation support for this extension is
  incomplete; the asset may have undetected issues"), linked as an animation's extension (`animation.dart:343`), so after
  every animation and before what it finds once the file is linked (`gltf.dart:224-242`). It describes the checker, and
  the loader checks nothing of the extension yet, neither its pointer nor its target's node and path, which the validator
  names `KHR_ANIMATION_POINTER_ANIMATION_CHANNEL_TARGET_NODE` and `_PATH`. Godot imports the extension, three.js r187
  leaves it to a third-party plugin (`GLTFLoader.js:112`), Bevy marks it unsupported (`lib.rs:100`), and none validates
  it. **Decided:** named at the validator's place, its words saying what the loader does not check, true of the loader
  and listing alike with the validator on every file using the extension; the pointer's own rules come with the step
  that animates through it. **Rejected:** naming it with those rules, a note fewer than the validator a channel until
  then; and never, a standing departure.
- **2026-12-21, built: the six rules that read an image, and the two found on the way** (kama-graphics `9bcd2e4`,
  `161aa33`, `8cddb11` and `d3422d1`, GFX-2's second part), as the owner's entries above have them, each named as
  glTF-Validator's source (`40a561d`) names it, in its order:
  - **an image's bytes** (`9bcd2e4`), read where the validator keeps none of the image's extensions
    (`resources_loader.dart:159-260`): a `uri`'s file through the `Resolver` at parse, as a buffer's, `IO_ERROR` where
    it cannot be read; a data uri's data where it is what the uri declares; and a view's bytes from its buffer. With
    them a data uri whose media type, its case aside and `text/plain` where it gives none, is not the type its data's
    signature gives is `INVALID_URI` at it, its data dropped (`image.dart:83-90`);
  - **the six rules**, after `BUFFER_GLB_CHUNK_TOO_BIG` and before the accessors' data, through `@kama/image`'s
    `formatOf` and `readHeader`, which allocates no pixels and is held to no limit on what a decode would allocate:
    bytes of no whole signature, or a KTX2 where the file does not list `KHR_texture_basisu`,
    `IMAGE_UNRECOGNIZED_FORMAT`, a Warning; a header cut short, `IMAGE_UNEXPECTED_EOS`, or refused otherwise,
    `IMAGE_DATA_INVALID`, each with the header read's words; then a WebP where the validator does not load
    `EXT_texture_webp`, `IMAGE_NON_ENABLED_MIME_TYPE`; a `mimeType` other than the type its bytes give,
    `IMAGE_MIME_TYPE_INVALID` at the `uri` or `bufferView` they were read by; a side not a power of two,
    `IMAGE_NPOT_DIMENSIONS`, a note; and `IMAGE_FEATURES_UNSUPPORTED`, a Warning, from `ImageInfo`'s colour space,
    pixels and frames, as the owner's entry above has it. A texture's source that declares no type is held to the type
    its bytes give (`_source?.mimeType ?? _source?.info?.mimeType`), `TEXTURE_INVALID_IMAGE_MIME_TYPE`;
  - **the two found on the way** (`161aa33`), as the owner's two entries above have them: each `KHR_materials_variants`
    mapping's material held to its primitive's TEXCOORD sets before the primitive's own, where the file lists the
    extension and its `extensions` gives it, and `INCOMPLETE_EXTENSION_SUPPORT`, a note, at each channel target's
    `KHR_animation_pointer` the file lists, after every animation's issues.

  `issues()` names 99 of the validator's codes. **The departures,** each in the SPEC, are where the two readers
  differ: a KTX2 under `KHR_texture_basisu` is read (#177); a format is named by its whole signature, where the
  validator names none in fewer than 14 bytes; a PNG chunk's CRC is held, which the validator skips; the features
  are `ImageInfo`'s (#2663, #21), and among them a `cHRM` within 0.001 of sRGB's primaries is sRGB's, as `@kama/image`
  reads it, where the validator holds it to their exact values (`8cddb11`); and a WebP is animated by more than one
  frame, where the validator reads its flag. Each case was written first and seen red, 18 of 1,370 at `9bcd2e4` and 2
  of 1,375 at `161aa33`, but those green on their first run, and every new document is listed alike by the npm build
  but the departures. Natively on 0.9.1126 in debug, on the 4090: 1,383 cases at `d3422d1`, none failed (1,352
  before); the debug web leg in headless Chrome for Testing, 1,453 cases and 23 goldens; over the 18 samples, 12
  alike and 6 differing, InterpolationTest now alike and VirtualCity differing only in `IMAGE_FEATURES_UNSUPPORTED` at
  its five JPEGs with an ICC profile, the owner's departure, the other five as before; the cube's web code 207,841 B,
  as its record says.

  **Proved by mutation,** each alone, at its commit and then on the cases sharpened after it, up to four worktrees
  side by side, each file restored byte for byte, 112 in all: 111 caught and one shown equivalent.
  - **`9bcd2e4`:** 86 of 87 caught. At first 76 were caught and ten missed, and one was refused as written: its
    helper replaced the `Error` in `IoError` too, and built when written again. `8cddb11` sharpened the cases for the
    ten, each document listed alike by the npm build: a PNG's `sRGB` chunk, a `cHRM` of BT.2020's primaries with no
    `gAMA`, a 4 by 6 image, a 3 by 2 one of non-square pixels after it, a 16384 by 16384 header, a WebP not enabled
    and declared a PNG, a data uri of no media type and no signature, and a .glb whose image follows its BIN chunk's
    padding. Nine were then caught, and a side of 0 counted a power of two is equivalent: no format's header read
    gives one.
  - **`161aa33`:** all 25 caught, one by its trap. Two were missed until `d3422d1` gave each a document the npm build
    lists alike: a primitive's mapping's issue before its `POSITION`'s, the order the validator links them in, and a
    channel target's extension other than `KHR_animation_pointer`, which is no note.

  **Found on the way,** each older than these rules and each a question for the owner: the validator names
  `EMPTY_ENTITY` at every empty list it reads (`utils.dart`), `"accessors": []` among them, where the loader names it
  at a few; a mapping where the file's `extensions` gives no `KHR_materials_variants` is `UNSATISFIED_DEPENDENCY` at
  it, its material then counted unused, where the loader refuses a variant index the file has no variant for and, its
  `variants` empty, names nothing; and a channel target's `path` of `pointer` where the validator does not load
  `KHR_animation_pointer` is `VALUE_NOT_IN_LIST`, a Warning, which the loader does not name.

  **Pushed once 0.1.1 was published** (by the owner, from the Mac, 2026-12-21): kama-graphics `97f6166` names
  `@kama/image` `^0.1.1` in its three manifests, the package's, the tests' and the cube's, each lock reinstalled from
  the registry, whose copy is the tag's 490 files byte for byte, and no override left. On it, on 0.9.1126: `kama check`
  on the three; natively in debug 1,383 cases, none failed; the debug web leg 1,453 cases and 23 goldens; and the
  cube's web code 207,179 B, 662 B less, its record lowered with the reason: `ImageError`'s message, which the
  renderer's readback keeps, no longer inlines `error::letter`, which 0.1.1 gave a digit and a space for WebP's
  `VP8 `, measured by function against 0.1.0 and 0.1.1 on the same kama. `6233d57..97f6166` was pushed. CI's run
  50921159538 was green on Linux and Windows; GitHub dropped macOS for want of a runner ("not acquired by Runner of
  type hosted even after multiple attempts"), so that leg waits for a re-run or the next push.
- **2026-12-21, the owner: `EMPTY_ENTITY` is named at every empty list or object glTF-Validator names it at**
  ("Everywhere (Recommended)", the first of the three found on the way, asked at the Linux box's sixth session's start).
  glTF's schema gives a `minItems` of 1 to every root array, `extensionsUsed` and `extensionsRequired` among them, to a
  mesh's `primitives` and `weights`, a node's `children` and `weights`, a scene's `nodes`, a skin's `joints` and a
  primitive's `targets`, and a `minProperties` of 1 to a primitive's `attributes` (`specification/2.0/schema/` on
  Khronos' `main`, read 2026-12-21). The validator names each empty one `EMPTY_ENTITY`, an Error, through the readers
  every object goes through (`40a561d`, `lib/src/utils.dart`: `getIndicesList` `:233`, `getIndicesMap` `:272`,
  `getIndicesMapsList` `:305` and `:315`, `getFloatList` `:368`, `getStringList` `:464`, `getMapList` `:501`, and the
  root arrays in `lib/src/base/gltf.dart:127`), at about fifty places. The loader named it at four: an accessor's `min`
  or `max`, a skin's `joints`, a primitive's `targets` and a shape's numbers. No runtime loader names one: three.js
  r187, cgltf and gltf-rs read an empty list as one with nothing in it. **Decided:** named at each place the validator
  names it, in its order, each a member of `issues()` that refuses no file. **Rejected:** the four, a standing departure
  from the validator.
- **2026-12-21, the owner: a `KHR_materials_variants` mapping in a file whose `extensions` gives no variants follows
  glTF-Validator** ("Follow validator (Recommended)", the second). The validator links a primitive's mapping only where
  the file's own `extensions` holds `KHR_materials_variants`; where it does not, it names `UNSATISFIED_DEPENDENCY` at
  the mapping, pointing at `/extensions/KHR_materials_variants`, and links nothing of it, so neither its variants nor
  its material are counted used (`lib/src/ext/KHR_materials_variants/KHR_materials_variants.dart`, the mapping's
  `link`, its `else`). The loader refused the file, its variant index out of range of no variants, and named nothing
  where the mapping's `variants` was empty. Among the peers, cgltf refuses it (`cgltf.h:1726`, a mapping's variant past
  `variants_count`, `cgltf_result_invalid_gltf`); glTFast loads it, a variant counted only when one is applied
  (`Schema/Root.cs:659`, `MaterialsVariantsCount` 0 where the root gives none); gltf-rs loads it, a mapping's
  `variants` plain `u32`s it never checks (`gltf-json/src/extensions/mesh.rs:42`); and three.js r187 and Bevy read no
  variants (`GLTFLoader.js:110`, `lib.rs:115`). **Decided:** as the validator, no refusal: `UNSATISFIED_DEPENDENCY`
  at each such mapping, nothing of it linked, its material then `UNUSED_OBJECT` where nothing else uses it. Each
  primitive draws with its own material, as the file means it. A variant index past a variant list the file does give
  stays refused, as every reference out of range is (2026-12-18). **Rejected:** refusing the file, as cgltf does.
- **2026-12-21, the owner: a channel target's `path` is read now** ("Read path now (Recommended)", the third). glTF's
  schema gives `path` four names and any other string, "Custom Path" (`animation.channel.target.schema.json`), so
  the validator names a path outside translation, rotation, scale and weights `VALUE_NOT_IN_LIST`, a Warning, and adds
  `pointer` to that list only where it loads `KHR_animation_pointer` (`lib/src/base/members.dart:113`,
  `lib/src/base/animation.dart:348`, `lib/src/ext/KHR_animation_pointer/khr_animation_pointer.dart:75`); it is
  required, so one left out is `UNDEFINED_PROPERTY`. The loader read no path, leaving it to the step that plays clips.
  Among the peers, gltf-rs takes `pointer` always and refuses any other name (`gltf-json/src/animation.rs:283`, an
  `Invalid` that its `validate` reports as an error); three.js r187 builds a track of a path it does not know by its
  output's width (`GLTFLoader.js:4698`, the `default` case); and cgltf leaves it `cgltf_animation_path_type_invalid`
  and loads the file (`cgltf.h:6111-6129`). **Decided:** read now, each path outside the list named `VALUE_NOT_IN_LIST` at
  the target's `path`, as the validator names it, with skins' and morph targets' "All readable now" (2026-12-19).
  **Rejected:** waiting for the step that plays clips, a Warning fewer than the validator until then.
- **2026-12-21, the owner: 25 of Khronos' sample models in `@kama/graphics`' tests, and the rest run by hand** ("25 in
  the suite, the rest by hand (Recommended)", asked at step 1e, after the owner asked of the first question: "what is
  this for? does this test every feature or something? why so many? Should we even vendor this? Should this be treated
  like mutations or do we need these in our test suite for kama graphics? it should probably only impact kama graphics
  if we do and NOT what consumes kama graphics"). The 2026-12-13 entry vendors the models under CC0-1.0 or CC-BY-4.0
  alone in the tests: 117 at glTF-Sample-Assets `6927e3f` (each model's `metadata.json`, read 2026-12-21), 504 MB as
  `glTF` with its files. A test build copies its assets beside the program, the mutation trees' each, and each web leg
  preloads them into the page. Of the 60 at most 1 MB, 8.1 MB, 54 load giving the issues glTF-Validator's source
  gives, the three that differ from its npm build the departures settled before, and 6 are refused at
  `extensionsRequired`, naming an extension not read yet (`KHR_materials_unlit`, `KHR_texture_transform` twice,
  `KHR_node_visibility` twice, `KHR_mesh_quantization`). gltf-rs runs every model, checked out by its CI, held to
  loading and to its buffers' and images' counts (`.github/workflows/test.yml`, `tests/import_sample_models.rs`); cgltf
  fetches them at its test, held to parsing and to its conversions (`test/test_all.py`).
  - **Decided:** one model per feature the loader reads, 25: Triangle, TriangleWithoutIndices, SimpleMeshes, Box,
    BoxInterleaved, BoxVertexColors, MeshPrimitiveModes, SimpleSparseAccessor, Cameras, MultipleScenes, OrientationTest,
    NegativeScaleTest, MetalRoughSpheresNoTextures, TwoSidedPlane, PointLightIntensityTest, AnimatedTriangle,
    InterpolationTest, SimpleMorph, MorphPrimitivesTest, SimpleSkin, RiggedFigure, SimpleInstancing, SimpleTexture,
    UnlitTest and Unicode❤♻Test, 1.7 MB in every form each comes in, `.gltf` with its files, `.glb`, embedded and
    Draco ("Every form given (Recommended)"). Each is held to the issues glTF-Validator's source gives it, pointer, code
    and severity, recorded beside it by a tool from the npm build with the departures settled before written in, and to
    the validator's counts, draw calls, vertices, triangles, UV sets, influences, attributes, animations and materials,
    computed from the loader's result; a model refused, to its refusal's words ("Issues and counts (Recommended)").
    They live in `tests/assets/`, the tests' one assets directory, the goldens moved into `tests/assets/goldens/` and
    the models in `tests/assets/gltf/<model>/<form>/`, each model's source commit and license listed and each CC-BY
    model credited in the tests' notices ("tests/assets/, goldens moved in (Recommended)"). The package's publish
    leaves them out as it leaves out the goldens, and nothing reaches a program that uses `@kama/graphics`: the tests
    are a program of their own, and kama refuses a dependency's assets in a build. The other 92 run by hand at a
    readying, as the mutations do, fetched at a pinned commit. **Rejected:** by hand alone, where CI never sees a real
    file regress, reversing the 2026-12-13 entry; every model at most 1 MB, 60 of them and 14.4 MB in every form,
    chosen by size rather than by feature; and the larger cuts, 79 MB at 5 MB each and 504 MB for all 117.
  - **Settled at the step, for the owner to object to:** `load(path:)` reads the model through `std::asset` and each
    file it names against the model's own name by RFC 3986 § 5.2, as a browser resolves three.js r187's
    (`LoaderUtils.resolveURL` joins a relative URL to its path and leaves the rest to the browser), dot segments
    removed and one above the root left at it; a URI with a scheme or an authority is refused `Unsupported`, as
    cgltf refuses one holding `://` (`cgltf.h:1534`).
- **2026-12-21, built: the three rules the owner answered at the session's start** (kama-graphics `873a280`,
  `0f3da2c`, `ca3982f`, `0863605` and `55bde83`, the cases sharpened in `3175d5e`), as the owner's three entries above
  have them, each named as glTF-Validator's source (`40a561d`) names it, in its order:
  - **a `KHR_materials_variants` mapping in a file whose `extensions` gives no variants** (`873a280`):
    `UNSATISFIED_DEPENDENCY` at each mapping where the validator loads the extension, and nothing of it linked, its
    variants and material refused out of range only where the file gives the extension, its material counted used only
    where it is linked. Three refusal cases that used a mapping in such a file now give the file a variant list, each
    still holding what it was written for;
  - **a channel target's `path`** (`0f3da2c`), read now and required, as every member glTF requires of an animation
    is, so one left out or not a string is refused as `Json` at it, and `VALUE_NOT_IN_LIST`, a Warning, at one outside
    translation, rotation, scale and weights, `pointer` among them where the validator loads `KHR_animation_pointer`,
    after the target's extensions and before its channel's;
  - **`EMPTY_ENTITY` at every empty list or object the validator names it at:** the 13 root lists, each first among
    its kind's, `cameras` not where `loadCameras()` is off (`ca3982f`); a scene's `nodes`, a node's `children` and
    `weights`, a mesh's `weights` and `primitives`, a primitive's `attributes` in place of
    `MESH_PRIMITIVE_NO_POSITION`, and an animation's `channels` and `samplers` (`0863605`), a mesh with no primitives
    naming neither node link rule and an animation with no channels or no samplers no unused sampler, as the
    validator links neither (`node.dart:193`, `animation.dart:70`); and inside the extensions, `KHR_lights_punctual`'s
    `lights`, `KHR_materials_variants`' `variants`, a primitive's `mappings` and each mapping's `variants`, a
    `KHR_texture_transform`'s `offset` and `scale`, and the five material factors the validator reads as lists,
    `KHR_materials_pbrSpecularGlossiness`' `diffuseFactor` and `specularFactor`, `KHR_materials_sheen`'s
    `sheenColorFactor`, `KHR_materials_specular`'s `specularColorFactor` and `KHR_materials_volume`'s
    `attenuationColor` (`55bde83`). A list the file may give is a `GltfListJson`, which reads whether it is given,
    where `@field(default)` read a list given empty as one left out; the weights, the transform's two and the five
    factors are read for this alone until what they change is drawn, so a value of the wrong type there is refused.

  No code is new: each names one `issues()` named before, at more places. Every `EMPTY_ENTITY` reader at `40a561d`
  (`utils.dart` 233, 272, 305, 315, 368, 464 and 501, and `gltf.dart:127`) is covered, or refused as settled below; an
  empty `extensions` object names nothing, as the validator names nothing there. Each case was written first and seen
  red, and every new document is listed alike by the npm build. Natively on 0.9.1126 in debug: 1,419 cases at
  `3175d5e`, none failed (1,383 before); the debug web leg in headless Chrome for Testing, 1,471 cases at `55bde83` and
  23 goldens; the 18 samples as before; the cube's web code 207,179 B, as its record says.

  **Proved by mutation,** each alone, at its commit and then on the cases sharpened after it, four worktrees side by
  side, each file restored byte for byte, 112 in all: 107 caught and 5 shown equivalent.
  - **`873a280`:** all 8 caught.
  - **`0f3da2c`:** 15 of 16 caught, rotation and weights in the list once `3175d5e` named each. The path list taking
    `pointer` where the file lists `KHR_animation_pointer`, not where the validator loads it, is equivalent: the
    validator reads that extension, so the two agree for it.
  - **`ca3982f`:** 25 of 26 caught, `cameras` with `loadCameras()` off once `3175d5e` named it. A root list of another
    type read on as given empty, its reader failed, is equivalent: the struct reading it turns a reader that failed
    into the same error at the same member (`kama.cemit.cpp:46005`, "a sticky failure ... naming the field the reader
    stopped in"), so the file is refused at the same pointer as before.
  - **`0863605`:** 27 of 29 caught, a mesh's weights with numbers and an empty member's words once `3175d5e` named
    each. Two are equivalent: an animation's samplers named before its channels, since an empty list's loop names
    nothing; and a sampler linked by its channels alone, since a channel whose samplers are empty is refused, "there
    is no sampler 0".
  - **`55bde83`:** 32 of 33 caught, ten once `3175d5e` named them: variants, mappings and lights left out, the
    transform's offset alone, read as its scale and lost in a copy, the factors' words of three and of four numbers,
    and `specularFactor` alone. A factor named where the validator does not load its extension is equivalent: each
    factor's extension, pbrSpecularGlossiness, sheen, specular or volume, is one the validator reads, so where the file
    lists it the validator loads it.

  **Refusals that stay, settled for the owner to object to,** where the validator names `EMPTY_ENTITY` and reads on
  but the loader cannot draw the file as it means: the seven empty number lists that give a value, a node's `matrix`,
  `translation`, `rotation` and `scale`, a material's `baseColorFactor` and `emissiveFactor`, and a light's `color`,
  each refused for its count of numbers as before ("its translation has 0 numbers: glTF gives it 3"); an animation
  whose `samplers` is empty and whose channel names sampler 0, refused as an unresolved reference; and a primitive
  whose `attributes` is empty and which has indices, refused as an index out of bounds.
- **2026-12-21, built: step 1e, `GLTFLoader.load(path:)` and 25 of Khronos' sample models** (kama-graphics
  `e54b6f3`, `576429b`, `5942ae2`, `b99093e` and `45d19e3`, GFX-2's first part), as the owner's entry above has them:
  - **the goldens moved into `tests/assets/goldens/`** (`e54b6f3`), the tests' one assets directory, which the models
    join; `update-goldens.sh`, the gate's count of goldens and `check-features.sh` look there, and the publish leaves
    `tests/assets/` out. Red first on the debug web leg, 23 goldens declared and none matched, then 23 matched;
  - **`load(path:)`** (`576429b`): the model read through `std::asset`, which reads a file packed with the program the
    same way on every host, natively beside the program and on the web preloaded with the page, and handed to `parse`
    with `AssetFiles`, which reads each file a uri names beside the model as `resolveBeside` names it: the uri resolved
    against the model's asset name by RFC 3986 § 5.2, a uri with a scheme or an authority `Unsupported`.
    `resolveBeside` is exported for a program's own resolver, as three.js exports `LoaderUtils.resolveURL`. Ten
    cases, red first, the tests not compiling without the three names: RFC 3986 § 5.4's normal and abnormal examples,
    the uris that name no asset, and `load` on three models of the tests' own. `b99093e` drops § 5.2.4's A and D,
    which its input, starting with `/` at every step, never meets;
  - **the corpus** (`5942ae2`): the 25 models in every form, 57 files, 1.76 MB, each Khronos' blob at `6927e3f`, in
    `tests/assets/gltf/<model>/<form>/`, each model's `LICENSE.md` and `metadata.json` beside it and the CC-BY credits
    in its `README.md`; `.gitattributes` names `*.bin`, `*.glb` and `*.jpg` binary, so no new model's bytes are taken
    for text. Each file is read through `load(path:)` with its notes checked and held to its record,
    `<model>/<form>.txt`: the counts the validator gives it, computed from the loaded `GLTF`, then the loader's
    issues, pointer, code and severity, or its refusal alone. A file that differs, or has no record, fails and is
    printed as a `corpus-record` line; `tools/update-corpus.sh`, run on purpose, holds those lines to the npm build and
    writes each record, refusing one that differs but for four departures it names: `UNSUPPORTED_EXTENSION`; a refusal
    at a required extension the loader does not read; `NODE_SKINNED_MESH_PARENT_TRANSFORMS` and
    `NODE_SKINNED_MESH_NON_ROOT`'s severity, which the npm build predates (the validator's `2be17ea`); and the
    `UNUSED_OBJECT` it names at `EXT_mesh_gpu_instancing`'s accessors, which the source reads. The gate holds every
    model file to being a passing case on each leg, and every record to a form's folder;
  - **the comparison's own cases** (`45d19e3`): Box's and UnlitTest's records written otherwise, a count of 13
    triangles, an issue the loader does not give and another refusal, each failing in its words; a count of digits, of
    letters and none; the TEXCOORD sets and influences counted on attributes written for them; and a `.glb`'s framing
    issue recorded at its byte.

  Red first: 57 cases failed, each with no record. The tool then wrote 52 records alike with the validator and 5
  refused at a required extension, Draco's three and `KHR_materials_unlit`'s two. **The animations' count is recorded
  and not yet held:** the owner's entry holds each file to the validator's counts, animations among them, and the
  loaded `GLTF` holds no animations until the clips are built (FEATURES: clips), so that line waits for them. Natively
  on 0.9.1126 in debug: 1,480 cases at `45d19e3`, none failed (1,419 before); the debug web leg in headless Chrome for
  Testing, 1,550 cases at `45d19e3` and 23 goldens, the names with ❤♻ packed and read; the cube's web code
  207,179 B, as its record says. The gate's hold is red on a case missing from the log, one failed, a model file no
  case reads and a stale record.

  **Proved by mutation,** each alone, four worktrees side by side: 43 at `b99093e`, 36 caught and 7 missed, each in the
  corpus case's own code where no vendored model reaches or no matching record shows; `45d19e3` holds them with the
  cases above, and on it the seven were caught, with the influences mutation that moved into `influencesOf`: 43
  of 43 caught.

  **Found on the way,** each asked and answered the next day (the four entries below): `UNDEFINED_PROPERTY` at a
  required list left out inside `KHR_lights_punctual` or `KHR_materials_variants`; the four rules that read the
  weights `0863605` reads; an animation sampler's `interpolation`; and `KHR_MATERIALS_VOLUME_NO_TRANSMISSION`.
- **2026-12-22, the owner: a required list left out inside `KHR_lights_punctual` or `KHR_materials_variants` is
  `UNDEFINED_PROPERTY`, read as empty** ("Name it, read empty (Recommended)", the first of four found on the way at
  step 1e, each asked with glTF-Validator's source, `40a561d`, read first). A file can list either extension and leave
  out the list glTF requires inside it: the root's `lights` or `variants`, or a primitive's `mappings`. The validator
  names `UNDEFINED_PROPERTY`, an Error, at the extension and reads on as if the list were empty; three.js r187 reads
  it as empty and says nothing (`GLTFLoader.js:718`, `extensions.lights || []`), as cgltf does, which parses each
  list only where it appears (`cgltf.h:6532`, `:6560`, `:3269`); gltf-rs refuses the file, each list a bare `Vec` with
  no `#[serde(default)]`, so serde fails on the missing field (`gltf-json/src/extensions/root.rs`, `mesh.rs`). The
  loader read each as empty and named nothing, where it refuses other required members left out, a mapping's
  material or a light's type. **Decided:** `UNDEFINED_PROPERTY` at the extension, as the validator names it, and the
  file read as three.js reads it; nothing drawable is lost, since a node naming light 0 or a mapping naming variant 0
  is still refused out of range. **Rejected:** refusing the file, as gltf-rs does, which refuses what three.js and
  cgltf load.
- **2026-12-22, the owner: the four rules that read a node's and a mesh's `weights` are named now** ("Name them now
  (Recommended)", the second). The 2026-12-19 entry put `MESH_INVALID_WEIGHTS_COUNT`, `NODE_WEIGHTS_INVALID` and
  `UNUSED_MESH_WEIGHTS` with the step that reads the weights, and kama-graphics `0863605` reads them, for
  `EMPTY_ENTITY` alone. With them, a node's `weights` without a `mesh` is `UNSATISFIED_DEPENDENCY` at it
  (`node.dart:116`); a node's weights not as many as its mesh's first primitive's targets, `NODE_WEIGHTS_INVALID`
  (`node.dart:194`); a mesh's not as many as its targets, `MESH_INVALID_WEIGHTS_COUNT` (`mesh.dart:69`); and a mesh's
  weights that every node using it overrides, `UNUSED_MESH_WEIGHTS`, a note (`gltf.dart:390`). The loader already
  counts each primitive's targets. **Decided:** the four named now, each as the validator names it, in its order.
  **Rejected:** waiting for the morph targets to be drawn, while `issues()` gives a shorter list than the validator's
  for a file with weights.
- **2026-12-22, the owner: an animation sampler's `interpolation` is read now** ("Read it now (Recommended)", the
  third). The validator reads it as LINEAR, STEP or CUBICSPLINE, LINEAR by default, and names `VALUE_NOT_IN_LIST`, a
  Warning, at a value outside the list (`animation.dart:387`); the loader did not read it, leaving it to the step that
  plays clips, as it left a channel target's `path` until the owner had it read (2026-12-21). **Decided:** read as
  `path` is, `VALUE_NOT_IN_LIST` at a value outside the list, and one not a string refused as `Json` at it. The rules
  that read CUBICSPLINE's counts come with the animations', as the 2026-12-19 entry has them. **Rejected:** waiting
  for the clips, the loader naming nothing at a bad interpolation until then.
- **2026-12-22, the owner: `KHR_MATERIALS_VOLUME_NO_TRANSMISSION` is named now** ("Name it now (Recommended)", the
  fourth). The validator names it, a Warning, at a material's `KHR_materials_volume` where the material has no
  `KHR_materials_transmission`, since a volume needs a surface that lets light through, and names nothing where the
  material also has an extension it does not load, such as `KHR_materials_diffuse_transmission`
  (`KHR_materials_volume.dart:86`). The loader reads each material's extension names already. **Decided:** named now,
  as the validator names it. **Rejected:** waiting for the volume and transmission materials to be drawn.
- **2026-12-22, the owner: the material extensions' factors are read for their rules now, and the rules that compare
  them named** ("All 28 now (Recommended)", asked after rule (d) was built, with the peers read first). glTF-Validator
  (`40a561d`) holds 22 factors in 12 material extensions to their ranges, `VALUE_NOT_IN_RANGE` at one outside it, and
  each of the five it reads as lists to its length, `ARRAY_LENGTH_NOT_IN_LIST`: `KHR_materials_anisotropy`'s
  `anisotropyStrength`, `KHR_materials_clearcoat`'s two, `KHR_materials_dispersion`'s,
  `KHR_materials_emissive_strength`'s, `KHR_materials_ior`'s `ior` (at least 1, or 0), `KHR_materials_iridescence`'
  four, `KHR_materials_pbrSpecularGlossiness`' three, `KHR_materials_retroreflection`'s, `KHR_materials_sheen`'s two,
  `KHR_materials_specular`'s two, `KHR_materials_transmission`'s and `KHR_materials_volume`'s three
  (`attenuationDistance` above 0). It names six rules that compare them with the material:
  `KHR_MATERIALS_VOLUME_DOUBLE_SIDED` at a volume with a `thicknessFactor` above 0 on a double-sided material, as the
  extension's spec has it ("If the value is 0 the material is thin-walled. Otherwise the material is a volume boundary.
  The `doubleSided` property has no effect on volume boundaries."), `KHR_MATERIALS_DISPERSION_NO_VOLUME`,
  `KHR_MATERIALS_EMISSIVE_STRENGTH_ZERO_FACTOR`, `KHR_MATERIALS_ANISOTROPY_ANISOTROPY_TEXTURE_TEXCOORD`, and
  iridescence's `THICKNESS_TEXTURE_UNUSED` and `THICKNESS_RANGE_WITHOUT_TEXTURE`. The loader read the five lists for
  being empty alone and the rest not at all, until what each changes is drawn (2026-12-21, `55bde83`). No loader names
  any of them: three.js r187 reads each as given (`GLTFLoader.js:1279`, `thickness = extension.thicknessFactor`, and
  `doubleSided` made `DoubleSide` whatever the volume), as Bevy's gltf-rs (`volume.thickness_factor()`) and glTFast
  (`clearcoatFactor > 0`, `Extensions.cs:450`) do; cgltf's `cgltf_validate` reads no material; Godot at `49759c5e`
  imports neither the volume nor the clearcoat. The validator names them all, and glTF-Transform's `validate` runs it.
  **Decided:** each factor read for its rules now, as the weights were, and every one of the rules named as the
  validator names it, in its order. A factor that is not a number is refused at it, as the five lists' are since
  `55bde83`. **Rejected:** naming only the volume's double-sided rule now; and waiting for each extension to be drawn,
  while `issues()` gives a shorter list than the validator's for a file with such a factor.
- **2026-12-22, the owner: `KHR_MATERIALS_CLEARCOAT_CLEARCOAT_NORMAL_TEXTURE_TEXCOORD` is named with them** ("Name it
  with them (Recommended)", found while the entry above was written). The validator names it, a Warning, where a
  material's clearcoat normal map reads another TEXCOORD set than its normal map (`khr_materials_clearcoat.dart:108`),
  the anisotropy rule's twin, and the loader reads both maps' sets already. **Decided:** named with the rules above,
  29 in all. **Rejected:** waiting for the clearcoat to be drawn.
- **2026-12-22, the owner: a `KHR_texture_transform`'s `offset` and `scale` are read for their length now** ("Name it
  now (Recommended)", found with the one above). The validator reads each as a list of two numbers and names
  `ARRAY_LENGTH_NOT_IN_LIST`, an Error, at one of another length (`KHR_texture_transform/*.dart:49`, `:52`); the loader
  read each for being empty alone, as it read the five list factors. three.js r187 reads each as given
  (`GLTFLoader.js:2113`, `texture.offset.fromArray( transform.offset )`, a one-number offset leaving its `y`
  undefined) and warns of nothing. **Decided:** each read for its length now, the rule named at it as the validator
  names it; what the transform changes is read with the step that draws it. **Rejected:** waiting for that step.
- **2026-12-22, built: the four rules answered at step 1e, and the material extensions' 29 with the transform's
  lengths** (kama-graphics `a22e390` to `7f7b478`, twelve commits), as the owner's entries above have them, each named
  as glTF-Validator's source (`40a561d`) names it, in its order:
  - **`UNDEFINED_PROPERTY` at a required list left out** (`a22e390`): a `KHR_lights_punctual` with no `lights`, a
    `KHR_materials_variants` with no `variants` and a primitive's with no `mappings`, an Error at the extension, each
    list read as empty, before its `EMPTY_ENTITY` where given empty;
  - **the four weights rules** (`7c58066`, sharpened in `3082eb3`): `UNSATISFIED_DEPENDENCY` at a node's `weights`
    without a mesh, after its skin's; `MESH_INVALID_WEIGHTS_COUNT` after a mesh's primitives' issues and before its own
    extensions'; `NODE_WEIGHTS_INVALID` as the nodes are linked, against the mesh's first primitive's targets, a list
    holding an empty target counting none; and `UNUSED_MESH_WEIGHTS`, a note, after every `UNUSED_OBJECT`, at a used
    mesh's weights that every node using it overrides or that no node can read, the mesh having no primitives;
  - **an animation sampler's `interpolation`** (`b1c4ce4`), LINEAR by default, `VALUE_NOT_IN_LIST`, a Warning, at one
    outside LINEAR, STEP and CUBICSPLINE, and one not a string refused as `Json` at it;
  - **`KHR_MATERIALS_VOLUME_NO_TRANSMISSION`** (`1155b1c`), a Warning, as the materials' extensions are linked, after
    the images' link issues and before the meshes', none beside an extension the validator does not load;
  - **the 22 factors' ranges** (`58cbfbc`, sharpened in `49d6d9a`): each read in its extension's `fromMap` order between
    the maps, `VALUE_NOT_IN_RANGE` at a number outside its range, each number of a list's, and
    `ARRAY_LENGTH_NOT_IN_LIST` at a list of another length, its numbers then unread; `KHR_materials_dispersion`,
    `KHR_materials_emissive_strength` and `KHR_materials_ior` given records of their own, their factor read before their
    extensions' names; a factor not a number refused at it. The factors' table grows from the five lists to the 22, each
    with its extension, length and range;
  - **iridescence's two notes** (`4b4b522`, sharpened in `3b5bb9b`), after its thickness texture's own issues and
    before its extensions, where notes are checked: `KHR_MATERIALS_IRIDESCENCE_THICKNESS_TEXTURE_UNUSED` where the
    thickness minimum and maximum are equal, each its default where left out, and
    `KHR_MATERIALS_IRIDESCENCE_THICKNESS_RANGE_WITHOUT_TEXTURE` at a minimum without the texture, neither where a
    thickness is outside its range, which the validator reads as NaN;
  - **the five link rules** (`4efd93a`), each a Warning, the materials in the file's order and each one's extensions in
    the order it gives them: the anisotropy's and the clearcoat normal map's `TEXCOORD` set against the normal map's,
    each below 0 read as -1, as the validator's `getUint` reads it; `KHR_MATERIALS_DISPERSION_NO_VOLUME`, none where
    the material gives a volume the file does not list, which the validator keeps under its name;
    `KHR_MATERIALS_EMISSIVE_STRENGTH_ZERO_FACTOR`; and `KHR_MATERIALS_VOLUME_DOUBLE_SIDED` after the volume's
    `NO_TRANSMISSION`; none where a factor it reads is outside its range;
  - **a `KHR_texture_transform`'s `offset` and `scale` held to two numbers** (`d452660`), `ARRAY_LENGTH_NOT_IN_LIST`,
    after `EMPTY_ENTITY` at one given empty, the offset's before the scale's, before the transform's `texCoord`.

  Each case was written first and seen red, but for three, each a rule naming nothing where it must not, green on its
  first run and proved by mutation; every new document is listed alike by the npm build, but for
  `KHR_materials_retroreflection`'s factor, which the source reads and that build does not, the departure settled on
  2026-12-19. No record in `tests/assets/gltf/` changed. Natively on 0.9.1126 in debug: 1,502 cases at `7f7b478`, none
  failed (1,480 before); the debug web leg in Chrome for Testing 1,572 cases and its 23 goldens on SwiftShader, none
  failed; the 18 samples as before; the cube's web code 207,179 B, as its record says.

  **Proved by mutation,** each alone, at its commit and then on the cases sharpened after it, four worktrees side by
  side, a list's tail dealt to a second worktree at the same commit as one came free, each file restored byte for
  byte: 226, 225 caught and 1 shown equivalent.
  - `a22e390`'s 23, all caught;
  - `7c58066`'s 44, one, the mesh's count read after its extensions', caught only once `3082eb3` gave the case's first
    mesh an extension `extensionsUsed` does not list;
  - `b1c4ce4`'s 13, one written again to build, at `1155b1c`, where its code is the same; `1155b1c`'s own 15;
  - `58cbfbc`'s 55, three caught only once `49d6d9a` sharpened the case (an ior's own extension after its factor,
    sheen's two maps given, two thicknesses unequal), and one shown equivalent: a factor before a map read without
    asking whether the validator loads its extension, since that loop runs only for an extension the file lists, and
    each one with a factor in the table is one the validator reads;
  - `4b4b522`'s 25, one, the thickness maximum read as the minimum, caught only once `3b5bb9b` gave the case a
    thickness texture of an unequal range;
  - `4efd93a`'s 38, the emissive factor's red left unread caught only once `7f7b478` gave the case factors whose red
    alone and whose green alone is not zero, the green's mutation written with them, and one written again to build;
  - `d452660`'s 13, all caught.

  **Found on the way:** kama's "has no method" at a call on a parameter whose type is not imported, which 0.9.1126 gave
  at `7c58066`'s first build, follows the error that names the fix ("type `Thing` is not imported — it lives in
  `imp::a`; add `import { imp::a::Thing };`"), on 0.9.1126 and on kyoten's pin 0.9.1232 alike, so it is a cascade and
  no gap.
  The debug web leg, 1,572 cases, takes 192 s of the 300 s `bounded` gives a browser run, KY-53's guard against a
  browser that never asks for the page, on the Linux box with nothing else running; run beside two mutation runs, a
  load of 19, it was stopped there at 1,521 cases, and run again alone it passed.

  **The other 92 sample models** (the owner's "25 in the suite, the rest by hand" of 2026-12-21): a tool for the
  readying, on the Linux box at `.scratch/kg-tools/corpus/`, fetches them at glTF-Sample-Assets `6927e3f`, 1.1 GB,
  and reads each `.gltf` and `.glb` of every form with the loader, notes checked, and with the npm build, compared as
  `tools/update-corpus.mjs` compares the 25: pointer, code and severity, in order, `UNSUPPORTED_EXTENSION` left out of
  both. Its run on `7f7b478`'s loader: 192 files, 132 alike and 60 departing only as settled before: 46 refused at a
  required extension the loader does not draw; 6 naming `IMAGE_FEATURES_UNSUPPORTED` from `ImageInfo`'s facts
  (2026-12-21); 3 a skinned mesh's parent transforms and its non-root note; 2 a texture only
  `KHR_materials_retroreflection` uses, which the source reads and the npm build does not (2026-12-19); and 3 a
  texture only `KHR_materials_diffuse_transmission` uses, which glTF-Transform reads and the validator does not, so
  the npm build calls it unused and the loader does not (2026-12-18, "Option 1, both lists"). None differs otherwise
  and none is refused otherwise.
  - **Settled at the step, for the owner to object to:** the tool reads each model through `parse`, each file it names
    read beside it, not `load(path:)`, which is the same read through `std::asset`, since a program's assets are
    copied beside it at every build, here 1.1 GB. The two differ only in `AssetFiles`' RFC 3986 join, and none of the
    192 names a file by a dot segment, a `%` or a scheme; the 25 hold `load(path:)` in every form.
- **2026-12-22, the owner: JPEG is decoded natively by a decoder written in kama, its pixels libjpeg-turbo's at the
  browsers' settings** ("Written in kama (Recommended)", asked as GFX-2's second part reached its decode, the peers
  read at source first; `@kama/image`'s IMG-4, its decision 7). glTF's core images are PNG and JPEG; on the web the
  browser decodes a JPEG (`@kama/image`'s decision 5), and natively something in `@kama/image` must, reading files
  from anywhere, so a bad one may neither end the program nor reach past a buffer, and the native leg's pixels should
  be the web's. What decodes JPEG natively:
  - **Godot** (`1d0a6fe`): libjpeg-turbo 3.1.3, its C alone, no SIMD built (`thirdparty/README.md:564-567`), through
    `tj3Decompress8` at its defaults (`modules/jpg/image_loader_libjpeg_turbo.cpp:81`);
  - **Bevy** (`640b444`): the `image` crate 0.25 (`crates/bevy_image/Cargo.toml:28`, `:75`), whose JPEG is zune-jpeg
    0.5.15 (`image` `e70e9fe`, `Cargo.toml:69`, `:94`), safe Rust, which says "Bit identical results with
    libjpeg/libjpeg-turbo will never be an aim of this library";
  - **Filament** (`3cd45c5`): stb_image v2.20 in gltfio (`TextureProvider.h:171`), whose header says "If security is
    a priority, consider using Wuffs instead";
  - **Chromium** (`f560ab7`): libjpeg-turbo 3.1.0, `dct_method = JDCT_ISLOW`, `do_fancy_upsampling = true` and
    `do_block_smoothing = true` (`jpeg_image_decoder.cc:552-555`), beside a path that decodes to YUV and converts
    elsewhere (`:539-543`); **Firefox** (`a7e2219`): libjpeg-turbo 3.1.4.1 (`media/libjpeg/moz.yaml`), the same
    settings (`nsJPEGDecoder.cpp:474-478`);
  - **Unreal** and **Unity**: not read, the one behind a login and the other closed.

  The three ways: **libjpeg-turbo vendored**, complete (baseline, progressive, arithmetic coding, 12-bit, lossless)
  and what Godot and both browsers ship, but hand-written C with five CVEs in its decoding path since 2020 by NVD's
  keyword search, two rated high (CVE-2021-29390, an over-read in `decompress_smooth_data`, 7.1; CVE-2021-37972, 8.8),
  its x86 SIMD built only by NASM or Yasm (`BUILDING.md:13-14`), which kama's build runs neither of, and its IJG
  licence asking a binary's documentation to credit the Independent JPEG Group (`README.ijg:143-145`); **Wuffs'
  `std/jpeg`** (`38daabf`), Apache-2.0 OR MIT, its bounds and overflow checks proved at compile time, "the same
  algorithm as libjpeg-turbo's jidctint.c" (`decode_idct_default.wuffs:14`) and "the same triangle filter that
  libjpeg-turbo also uses by default" (`decode_quirks.wuffs`), byte-equal to libjpeg-turbo on valid files
  (`test/c/std/jpeg.c:882-890`), refusing arithmetic coding, 12-bit, lossless and hierarchical files
  (`decode_jpeg.wuffs:24-34`), but only in v0.4's alpha, one 3.8 MB C file, the stable v0.3 holding no JPEG, and its
  JPEG shipped by no one found (Chromium's Wuffs is GIF's alone); and **a decoder written in kama**, memory-safe as
  the PNG codec, held byte for byte to libjpeg-turbo as the PNG decoder is held to libpng, costing the work and its
  speed: scalar kama against libjpeg-turbo's SIMD, a few times its time by estimate, as std's inflate takes 1.4 to 1.7
  times zlib's natively (`@kama/image`'s RESEARCH § 1.4). **Decided:** a decoder written in kama, natively, held byte
  for byte to libjpeg-turbo's RGB output at the settings both browsers set (`JDCT_ISLOW`, fancy upsampling, block
  smoothing), so the native leg draws a JPEG as Chrome and Firefox do; Wuffs' source, MIT, a reference to read beside
  libjpeg-turbo's. The web keeps the browser's decoder. What it refuses that libjpeg-turbo reads (arithmetic coding,
  12-bit, lossless) is asked when IMG-4 reaches it. Bevy chose a memory-safe native decoder too and gave up equal
  pixels; this one keeps them. Its speed falls mostly on a glTF imported raw, since a level ships KTX2.
  **Rejected:** libjpeg-turbo vendored, its decoding path's CVEs reaching every native program; Wuffs vendored, an
  alpha nobody ships; and stb_image, by its own words.
- **2026-12-22, the owner: an image's bytes are kept on the `GLTF` until its decode reads them** ("Keep them
  (Recommended)", asked again after the owner's "I assume option 1 is what the others do?"). `parse` reads each
  `uri` image, a file through the `Resolver` or a data uri, for the six rules that read an image (2026-12-21, the
  built entry) and drops its bytes; a `bufferView` image's are in its buffer, which the `GLTF` keeps already
  (`GLTFParser`, `src/loaders/gltf.kama`). The decode runs after `parse`, since on the web it is the browser's
  request, which a parse cannot wait for (`@kama/image`'s decision 5). Each peer reads an image once and holds its
  bytes until its decode takes them: three.js r187 loads each source once, cached by its index, the browser
  decoding it (`GLTFLoader.js:3401-3507`, `sourceCache`), its result keeping `parser` (`:2789`), whose cache holds
  every buffer (`:3080`); Godot decodes each at parse (`gltf_document.cpp` at `797b08e`, `_parse_images`,
  `:2330-2445`), its `GLTFState` keeping `glb_data` and the buffers; Bevy decodes a view's or a data uri's in the load
  and hands a file to the image's own asset load (`loader.rs` at `f9a0441`, `load_image`, `:1252-1316`); glTFast at
  load (`ImageImport.cs:115`). None reads one twice. **Decided:** each image's bytes kept on the `GLTF`, as its
  buffers are, each file read once, the decode reading them from there. **Rejected:** reading each again through the
  resolver at the decode, which no peer does.
- **2026-12-22, the owner: KTX2's Basis Universal payloads are transcoded by Basis Universal's own transcoder,
  vendored, on every leg** ("if option 1 is the production best answer yes"; it is, what three.js, Godot and Filament
  ship; `@kama/image`'s IMG-5, its decision 8). A `KHR_texture_basisu` image is ETC1S with BasisLZ or UASTC with
  Zstandard or none (`KHR_texture_basisu/README.md:142`, `:165`, `:173`), turned at load into a format the device
  has. No browser transcodes Basis, and none decodes Zstandard (Compression Streams' formats are brotli, deflate,
  deflate-raw and gzip), so unlike JPEG the web build carries it too. What the peers do:
  - **three.js** r187 (`examples/jsm/loaders/KTX2Loader.js` at `050286d`): Basis Universal v1.50's own transcoder as
    wasm, in workers, 527,333 B, 245,386 B gzip, the target ranked for UASTC ASTC 4x4, BC7, ETC2, ETC1, BC1 or BC3,
    then PVRTC, and for ETC1S ETC2, ETC1, BC7, BC1 or BC3, then PVRTC, RGBA32 last, a KTX2 of another format read on
    the main thread (`:486-507`), zstd through `zstddec` (`:1133-1146`);
  - **Godot** (`1c20993`): Basis Universal's transcoder (`modules/basis_universal`) beneath 19 files of libktx 4.4.2
    (`modules/ktx`), with zstd 1.5.7, the same C++ in its web export;
  - **Filament**: Basis Universal's `ktx2_transcoder` directly (`libs/ktxreader/src/Ktx2Reader.cpp:29`, `:221`),
    BC7, ATC, PVRTC and FXT1 off;
  - **Unity**'s KtxUnity: libktx's `ktxTexture2_TranscodeBasis` through a native plugin, as wasm on WebGL;
  - **Bevy** (`crates/bevy_image/src/ktx2.rs` at `addd6a4`): the `basis-universal` crate over Basis Universal's C++,
    UASTC alone, ETC1S "TODO: Implement transcoding" (`:227`), and broken on wasm (its issue #17657, open).

  The three ways: **Basis Universal's transcoder vendored** (`c9891ef`, tag `v2_50_final_snapshot`, "final snapshot of
  v2.5 before v3.0"): Apache-2.0, its NOTICE carried; C++17 with no exceptions, RTTI or threads, so kama builds it
  natively and for wasm as `@kama/jolt` builds Jolt; about 75,100 lines with its other transcoder files; its own
  zstd decoder, `zstddeclib.c` (zstd 1.5.7, BSD-3 or GPLv2 at our option); `BASISD_SUPPORT_*` switches dropping a
  target; an `extern "C"` API (`encoder/basisu_wasm_transcoder_api.h`); its full web build 452,343 B gzip; a failed
  allocation ending the program (`containers_impl.h:38`, `std::terminate()`); and only a Basis or ASTC KTX2 taken
  (`basisu_transcoder.cpp:19899-19904`). **libktx vendored**: any format, DFD and zstd, but its reader links Basis
  Universal's encoder and astcenc, a Basis Universal v2.1 fork and threads, and with its ETC unpack on an Ericsson
  file under `LicenseRef-ETCSLA`, not an open licence; Godot takes 19 of its files rather than it. **A transcoder
  written in kama**: about 17,000 to 20,000 lines of bit-exact C++ to port for ETC1S and UASTC to BC, ASTC 4x4, ETC
  and RGBA32, and a zstd decoder, as v3.0 moves it again. **Decided:** Basis Universal's own transcoder vendored in
  `@kama/image` with its `zstddeclib.c`, under BSD-3, built natively and for wasm, pinned at `v2_50_final_snapshot`
  and moved to v3.0 as a decision of its own once it ships; the targets WebGPU has no feature for (PVRTC, ATC,
  FXT1) compiled out; the container read by IMG-14's `Ktx2Header`, a KTX2 of a plain format read by `@kama/image`
  itself; every size the transcoder would allocate for held to `DecodeLimits` from the header first, so no file
  reaches its `std::terminate`; and its web size measured when built. A program that imports no KTX2 pays nothing
  for it (`@kama/image`'s decision 3). **Rejected:** libktx, for what its reader drags in; and a port in kama, for its
  size and the format's churn.
- **2026-12-22, the owner: GFX-2's second part builds the texture path first, on PNG** ("Texture path on PNG
  (Recommended)"). Every format needs `@kama/graphics`' texture path, which it does not have yet: a `Texture`, its
  sampler, its upload, mipmaps, colour space and a material's maps. PNG is decoded by kama on every leg already
  (`@kama/image`'s IMG-1), so the corpus' PNG-textured models draw first, and JPEG's decoder (IMG-4) and then KTX2
  (IMG-5) each plug in behind it and are drawn end to end as each lands. The texture path's own questions are asked
  as it reaches them, and before its first golden, how Windows' WARP goldens get written. **Rejected:** JPEG's decoder
  first, which draws nothing until the texture path is built.
- **2026-12-22, the owner: the texture path's first four questions** (asked as GFX-2's second part reached its texture
  path, after the entry above, the peers read at source: Bevy `640b444`, Godot `1d0a6fe`, Filament `3cd45c5`, glTFast
  `fdb5805`, Unity's scripting reference, three.js r187). Each as recommended.
  - **A texture's sampler settings are on the texture** ("On the texture (Recommended)"), three.js' `Texture`: its
    image, `wrapS` and `wrapT`, `magFilter`, `minFilter`, `anisotropy`, `colorSpace`, `flipY`, `generateMipmaps` and
    `channel`, under three.js' names and with its defaults (`Texture.js:48`: `ClampToEdgeWrapping`, `LinearFilter`,
    `LinearMipmapLinearFilter`, an anisotropy of 1, `NoColorSpace`; `flipY` and `generateMipmaps` true). Textures may
    share one image, the renderer keeping one GPU texture an image and one sampler for each distinct setting, as
    three.js' `_samplerCache` keys one by its settings (`WebGPUTextureUtils.js:162-201`), so an image under two samplers
    costs no copy. The peers: Bevy's image holds its sampler (`image.rs:675`, `pub sampler: ImageSampler`), its plugin's
    default linear and clamped (`:184`), and so does Unity's `Texture2D` (`wrapMode`, `filterMode`, `anisoLevel`), where
    one image under two samplers is cloned (glTFast `GltfImport.cs:1763-1769`); Filament binds a sampler with each map
    (`FilamentAsset.cpp:154`, `setParameter(name, texture, sampler)`); Godot holds one for the material, taken from its
    base colour's alone (`gltf_document.cpp:3080-3083`). **Rejected:** the sampler on the material's binding, and
    Godot's one a material, which cannot draw a glTF whose maps sample differently.
  - **A texture's decoded pixels are kept after its upload by default, and a switch on it lets them go once uploaded**
    ("Kept, switch to let go (Recommended)"), built now, so a program that reads a texture back, changes it or uploads
    it again after a lost device has its pixels, and one that does not halves its memory. three.js keeps them; Bevy
    keeps them by default (`render_asset.rs:49-50`, `MAIN_WORLD | RENDER_WORLD`), `RENDER_WORLD` alone taking them
    (`gpu_image.rs:46`, `source.data.take()`); Unity keeps a script's texture until `Apply(makeNoLongerReadable)`;
    glTFast lets them go by default (`ImportSettings.cs:93`, `texturesReadable` false); Filament always does
    (`StbProvider.cpp:187-189`). **Rejected:** let go by default, a switch keeping them.
  - **A PNG's or JPEG's mipmaps are made on the GPU** ("On the GPU (Recommended)"): after its upload, a render pass a
    level, each drawn from the one above with a linear sample, through the texture's sRGB format where it has one, so
    it is filtered in linear light, by default where its `minFilter` reads mipmaps, as three.js r187's
    (`texture.generateMipmaps = ! texture.isCompressedTexture && texture.minFilter !== NearestFilter && texture.minFilter
    !== LinearFilter`, `GLTFLoader.js:3383`; `WebGPUTexturePassUtils.generateMipmaps`). Filament makes them on the GPU
    always (`StbProvider.cpp:192-194`), its WebGPU backend by a render pass as three.js' (`WebGPUDriver.cpp:1561-1580`);
    Bevy makes none at runtime (`image.rs:1193`, `mip_level_count: 1`; its issue #18037 open), its new compute
    generator opt-in and refusing sRGB formats (`mip_generation/mod.rs:192-221`, `:243-244`); Godot's runtime glTF makes
    none (`gltf_document.cpp:2304`; its issue #100481 open), though its default filter reads them; glTFast makes none
    by default (`ImportSettings.cs:89`, "Creating mipmaps from Jpeg/PNG textures is very slow"). **Rejected:** made on
    the CPU in `@kama/image`, slow and, as Godot's (`image.cpp:4805-4806`), averaged in gamma; and none until a KTX2.
  - **A 16-bit image is uploaded as `rgba16float` on every leg** ("rgba16float everywhere (Recommended)"), through
    `@kama/image`'s `convert(to:)`, its sRGB decoded in the shader, since a float format has no sRGB form, as three.js'
    `TextureNode` decodes a colour space the format does not (`TextureNode.js:759-761`, `colorSpaceToWorking`); about 11
    bits near white where 8 bits keep 8, at twice an 8-bit texture's memory. WebGPU's `rgba16unorm` needs
    `texture-formats-tier1` and is `unfilterable-float` even with it (gpuweb `865201d`, `index.bs:17979-17982`), so
    `rgba16float` is core WebGPU's one filterable 16-bit format. Godot cuts a 16-bit PNG to 8 bits
    (`png_driver_common.cpp:76-77`), as Filament (`StbProvider.cpp:137`), Unity ("PNG files are loaded into
    TextureFormat.ARGB32 format") and the browsers under three.js do; Bevy keeps `Rgba16Unorm`, a wgpu feature "native
    only" (`features.rs:321-333`), dropping its sRGB (`image_texture_conversion.rs:107-110`). **Rejected:** 8 bits,
    which loses what `@kama/image` keeps (its decision 1); and `rgba16unorm` natively, different pixels a leg.
    *(Corrected 2026-12-22, below: its sRGB is made linear as it is uploaded, not decoded in the shader, which r187's
    WebGPU backend never does, so it is filtered and its levels made in linear light.)*
  - **Settled with them, as three.js r187 has them, and reported:** `flipY` true by default, the glTF loader setting it
    false (`GLTFLoader.js:3366`), since `BoxGeometry`'s `uv`s are three.js'; glTF's `uv` read with no flip, as Bevy,
    Godot and Filament read it; an 8-bit sRGB image uploaded as `rgba8unorm-srgb`, an 8-bit linear one as `rgba8unorm`
    (`WebGPUTextureUtils.js`, `getFormat`); a texture uploaded the first time a renderer uses it, on its device, as a
    target's textures are; glTF's sampler read as three.js reads it, a filter or a wrap it does not name `LinearFilter`,
    `LinearMipmapLinearFilter` and `RepeatWrapping` (`GLTFLoader.js:3379-3382`); and the first piece `map` on
    `MeshBasicMaterial` and `MeshStandardMaterial`, sampled at the set its `channel` names, from a program's own `Image`
    and then from glTF's `baseColorTexture` in sRGB, the other maps following one at a time under three.js' names.
- **2026-12-22, the owner: a 16-bit image in sRGB is made linear as it is uploaded, not decoded in the shader**
  (asked as the 16-bit upload came up, after mipmaps: "is option 1 the best production grade solution? if so yes.";
  it is, as below). The entry above recorded its sRGB "decoded in the shader, … as three.js' `TextureNode` decodes a
  colour space the format does not". Read at source, r187's WebGPU backend never does: `needsToWorkingColorSpace`
  returns false in `NodeBuilder.js:1754-1758` and `WGSLNodeBuilder.js` does not override it, the WebGL fallback's
  `GLSLNodeBuilder.js:224-226` decoding a video texture alone, and `WebGPUTextureUtils.js:1682-1684` uploads a half float
  texture as `RGBA16Float` whatever its colour space, so r187 reads a half float sRGB texture as linear, washed out, as
  Bevy `640b444` reads its `Rgba16Unorm` (`image_texture_conversion.rs:107-110`). Godot, Filament, Unity and the
  browsers cut a 16-bit PNG to 8 bits (the entry above). No peer keeps such an image's colour at 16 bits.
  - **Made linear as it is uploaded:** the upload, which turns a 16-bit unorm's samples into half floats in one pass
    already, takes each colour sample through a table of its 65,536 values made linear by sRGB's curve, made once an
    upload, its alpha through one of the plain values, and a half float image's colour through one of every half's
    bits, not through `@kama/image`'s `convert(to:)` as the entry above had it, which changes no colour ("nothing here
    converts colour"). The texture holds linear values, so it is filtered and its mip levels made in linear light, as an 8-bit sRGB
    texture's are by its `-srgb` format, and a material's shader is the same for both, so a texture's `colorSpace`
    changes its upload and recompiles nothing. Its precision is a half float's of the linear value, about 12 bits near
    white, where the encoded value's half keeps about 11, and finer near black than either. This is the production
    answer: it is what a GPU's own sRGB formats do, decoding before they filter.
  - **Rejected:** decoded in the shader, as the entry above had it, which filters and averages the encoded values,
    darkening edges and minified detail against an 8-bit texture of the same image, and makes each material's shader
    hang on its textures' colour spaces; and read as linear, as r187 and Bevy, whose colours are wrong.
- **2026-12-22, settled building it, and reported: the switch that lets a texture's pixels go is its source's**
  (kama-graphics `TextureSource.keepsImage()`/`keepsImageMut()`, true by default), as Bevy's `asset_usage` is its
  `Image`'s (`RenderAssetUsages`), since textures share a source and two of them disagreeing could honour neither. Its
  image goes once a renderer has it uploaded; `image()` is then None, an `Optional<Image>` as three.js' `source.data`
  may be null, its size kept; and a renderer that would upload it again, laid out another way or on another device,
  draws nothing with it and says so once, as a 32-bit float image is refused, until it is given a new image. Bevy's
  image is gone from its assets after extraction, so it has nothing to upload again either.
- **2026-12-22, the owner: a PNG a base color map draws whose data does not decode is `IMAGE_DATA_INVALID` at its image,
  an Error, and the load goes on** ("An issue at the image"; kama-graphics `1ec1c73`). Its header reads, so the image
  phase of `issues()` names nothing, and its data is corrupt or would pass `@kama/image`'s decode limit, 512 MiB in all
  (its decision 2). Until then its map was listed in `notDrawn()` as read but not drawn yet, with no reason. What the
  peers do: three.js r187 prints "Couldn't load texture" with the image's uri (`GLTFLoader.js:3499-3504`), and its
  `loadTextureImage` gives no texture and goes on (`:3389-3393`); Godot (`797b08e`, `gltf_document.cpp`'s
  `_parse_image_bytes_into_image`) prints "glTF: Couldn't load image index '%d' with its given mimetype" and puts an
  empty image in its place; Bevy (`f9a0441`, `loader.rs:1273-1280`, `:699`) fails the whole load for an image in a view
  or a data URI, through `Image::from_buffer(…)?`, and loads a file's image as an asset of its own. **Decided:** the
  issue at the image, once however many maps name it, in the decoder's words, printed with the rest; the load goes on
  and the map stays listed, as three.js and Godot go on and say so. A broken image is a fault in the file, and
  `issues()` is where an author reads the file's faults. glTF-Validator decodes no image's data, so it names none of
  these, a departure named as `IMAGE_FEATURES_UNSUPPORTED`'s is. **Rejected:** the reason in the map's `notDrawn()`
  line, which would still read "not drawn yet", a feature to come rather than a broken file; refusing the file, as Bevy
  does, which loses a model to one bad texture; and leaving it unsaid.
- **2026-12-22, built: GFX-2's second part's texture path, on PNG, and glTF's base color maps of a PNG drawn**
  (kama-graphics `3e75533` to `1ec1c73`, eight commits, then `917632c` to `113285d`, three found by their mutations), as
  the entries above have it:
  - **`Texture`, three.js r187's** (`3e75533`), of an `@kama/image` `Image` held by a `TextureSource` textures share, its
    settings on it with three.js' defaults; uploaded the first time a renderer draws with it and again once its image
    changes, an 8-bit image as `rgba8unorm-srgb` in sRGB and `rgba8unorm` otherwise, grey and grey with alpha laid out as
    four in the same pass, its rows flipped where `flipY` holds; sampled by a sampler made from its settings and shared
    by every texture of the same settings. A material's textures are written into its group 1 after its settings, each
    at binding 1 + 2i and its sampler at 2 + 2i, group 1's layout made once for each count a material binds, and its
    group made again when a texture or its image changes. `MeshBasicMaterial`'s and `MeshStandardMaterial`'s `map`, its
    colour times theirs, a `colorNode` in place of both; a geometry's `uv` at location 3; TSL's `uv()` and
    `texture(name:, at:)`;
  - **the node compiler refuses a shader function named `max`, `select` or `textureSample`** (`2919e67`), found writing
    a texture's name checks: each is a built-in it calls itself, and a function so named passed where no node called
    the built-in, the device's compile then refusing the WGSL;
  - **mip levels made on the GPU** (`5f1e565`), as r187's `WebGPUTexturePassUtils.generateMipmaps`, where
    `generateMipmaps` holds and the `minFilter` reads them, down to 1 by 1, each a render pass from the level above
    through the texture's own format, in an encoder of their own submitted before any render samples them, an internal
    module (`src/mipmaps/`);
  - **an image of 16 bits uploaded as `rgba16float` on every leg** (`a1e101f`), a unorm's or half floats, its colour
    made linear as it is uploaded in sRGB through a table of 65,536 values, its alpha as it is; sRGB's curve and
    `halfOf` moved into an internal `graphics::encoding`, `halfOf` now keeping a sign and making too large a value
    infinite and a NaN 0, as IEEE 754 converts. Only an image of 32-bit floats is refused, once;
  - **a source letting its image go once uploaded** (`d6ee43e`), `TextureSource.keepsImage()`, true by default;
  - **glTF's sampler read for its rules** (`e0907e7`): a `magFilter`, `minFilter`, `wrapS` or `wrapT` outside the GL
    enums glTF allows it is glTF-Validator's `VALUE_NOT_IN_LIST` at it, a Warning, read as none, before the sampler's
    extensions, as its `sampler.dart` reads them;
  - **glTF's base color map of a PNG drawn** (`70ee29e`), as r187's `loadTexture` and `assignTexture` make it: its image
    decoded by `@kama/image` from the bytes its issues are read from, kept on the parser and read once, in sRGB, its rows
    not flipped; filtered and wrapped as r187's `WEBGL_FILTERS` and `WEBGL_WRAPPINGS` read the sampler's codes
    (`GLTFLoader.js:2305-2318`, `:3376-3383`), a `magFilter` of a mipmap filter's code as its WebGPU backend samples it
    (`WebGPUTextureUtils.js:1281-1293`), its levels made where the `minFilter` reads them; named as r187 names it
    (`:3368-3374`); one `Texture` an image and sampler and one `TextureSource` an image, as r187's `textureCache` and
    `sourceCache` give them. A map of a JPEG, of a `TEXCOORD` other than 0 or under a `KHR_texture_transform` the file
    lists stays in `notDrawn()`, as does every other map, and one under a transform the file does not list is drawn, as
    r187 reads none; a texture's and an image's `name` are read, as strings;
  - **`IMAGE_DATA_INVALID` at a drawn PNG that does not decode** (`1ec1c73`), the owner's entry above.

  Natively on 0.9.1126 in debug: 1,605 cases at `113285d`, none failed (1,502 before), on the 4090 and on lavapipe, as
  CI's Linux leg draws; the debug web leg in Chrome for Testing 1,675 cases and the 23 goldens on SwiftShader, none
  failed. Of the 87 cases the eight commits add, 45 were seen red first; the 25 of `3e75533` with no GPU and 6 of its 26
  drawn, `2919e67`'s `textureSample`, two of `5f1e565`'s six, none made with `generateMipmaps` off or with a `minFilter`
  that reads none, and `d6ee43e`'s eight, which compiled only once the switch existed, were green on their first run.
  The SimpleTexture sample's quad, from its file and its data URI, is drawn upright at glTF's `uv`s, byte for byte as
  its twin built by hand with three.js' `uv`s and its rows flipped. No record in `tests/assets/gltf/` moved, and the
  other 92 read on the rebuilt `kg-probe` as before, 132 of 192 files alike and 60 departing only as settled: across the
  84 `.gltf` files that load, every base color map listed is a JPEG, under a listed transform, of `TEXCOORD_1` or of no
  source, and every PNG decodes. The cube's web code grew from 207,179 B to 219,696 B, 12,517 B, its record raised at
  each commit with its reason: `3e75533` 7,855 B, `5f1e565` 2,965 B, `a1e101f` 789 B, `d6ee43e` 606 B and `d65afca`
  302 B.

  **Proved by mutation,** each alone, four worktrees side by side, each file restored byte for byte: 81, 76 caught, 9
  of them only once a case was sharpened or written for it, 1 shown equivalent and 4 open. At `1ec1c73`, two lists over
  the code under the 42 cases green on their first run: 78, 65 caught. Of the 13 missed, 9 were caught at `d65afca` and
  `113285d` on cases written for them: a checkerboard minified with a `minFilter` of Nearest, drawn a texel at a time;
  `wrapS` and `wrapT` apart, then swapped in the same renderer, so the sampler cache keys them apart (two); a texture
  declared after one named as its sampler; a let-go source given a new image, then a setting changed; an anisotropy
  with a Nearest filter, drawn at 1; the texture count check, its report once a version written with it; and the
  let-go at a view's cache hit, whose case found a bug (below). Their own code's 3 more were caught: `u` wrapped by
  `wrapT`, the fix reverted, and the count's report made every render, caught once the case rendered again.
  - **Shown equivalent:** a material's group stamped with 0 for each texture, which makes it again at every draw once
    a texture changed, from the same views and samplers, so it only repeats work.
  - **Open, for the next session:** the filter between mip levels made always Nearest, and the sampler cache's key
    without it, which no case can see while every level of a one-texel checkerboard is the same grey; a source's
    upload found whatever the device, which no case can see on one device; and the anisotropy never given to the
    sampler, which no case can hold on every leg, since WebGPU leaves it to the adapter: "Anisotropic filtering is
    enabled when maxAnisotropy is > 1 and the implementation supports it… The precise filtering behavior is
    implementation-dependent" (gpuweb `865201d`, `index.bs:5861-5873`).

  **Found on the way, each a commit of its own:**
  - **a source told to let its image go after its upload kept it** (`d65afca`) until something else made its
    material's group again, since a group found current asks no texture for its view; it now lets each texture's
    source go there, as SPEC's "once a renderer has it uploaded" says, its case red on the code before;
  - **the refusal of a texture declared after one named as its sampler** (`917632c`) read "the texture `a` takes a name
    another texture's sampler takes", which it does not; it now reads "the texture `a`'s sampler, `a_sampler`, takes
    another texture's name".
- **2026-12-23, the owner: a texture's anisotropy is held by a case on every leg, what it draws at 16 against at 1**
  ("if that's the production answer, yes, go with it"; asked as the built entry above left its mutation open). WebGPU
  leaves the filtering to the adapter: "Anisotropic filtering is enabled when maxAnisotropy is > 1 and the
  implementation supports it… The precise filtering behavior is implementation-dependent" (gpuweb `865201d`,
  `index.bs:5861-5873`). Its conformance suite fails no implementation on it (gpuweb/cts `4bb3570`,
  `src/webgpu/api/operation/sampling/anisotropy.spec.ts`): "Note that anisotropic filtering is never guaranteed to
  occur, but we might be able to test some things. If there are no guarantees we can issue warnings instead of
  failures"; its `anisotropic_filter_checkerboard` gives a `t.warn` where a maxAnisotropy of 1 and of 16 draw alike, and
  fails only where 16 and 1024 draw apart; and `anisotropic_filter_mipmap_color` takes its maxAnisotropy of 4 as
  `_generateWarningOnly`. A suite that must pass every conformant adapter can do no more, but a gate runs only the
  adapters it pins.
  - **Decided:** a case on every leg, a floor seen at a grazing angle, its stripes running into the distance, all three
    filters linear and mipmapped, whose far rows keep the stripes at an anisotropy of 16 that they draw grey at 1.
    Anisotropic filtering reads a finer mip level and averages along the floor's depth, which the stripes do not vary
    along, so it keeps them where the level the depth alone chooses greys them. The case holds what anisotropy is for,
    not an adapter's pixels, so it needs no golden. First, a probe on each adapter the gates run, natively and on the
    page, shows each does so; one that ignores anisotropy comes back to the owner, its leg's case then skipped by name
    with a guard that fails a run skipping any other, as `@kama/window`'s trusted-input cases are under `kama run`. This
    is the production answer: it is what a player sees on every leg CI runs, held the same on every run since each leg's
    adapter is pinned.
  - **Rejected:** a case on a real GPU alone, which CI never runs, so a dropped anisotropy would land green; none, which
    leaves unheld a regression a player sees on every floor at a grazing angle; and a golden of the floor, which holds
    one adapter's pixels where the case holds the effect, and waits on how Windows' WARP goldens get written.
- **2026-12-23, the owner: CI's adapters that the Linux box cannot reach are probed by CI's own run on `main`** ("what is
  wrong with just pushing on CI main?", asked as the entry above's probe reached WARP on Windows' runner, the macOS
  runner's Metal, and Chrome for Testing and Firefox there). Nothing much: a leg whose adapter ignores anisotropy, or
  draws past a threshold set here, is red until one push, and kyoten's gate runs none of `@kama/graphics`' cases.
  **Decided:** the case lands once every adapter the Linux box has shows it, and the run on `main` is the probe for the
  rest. That amends the entry above's "first, a probe … shows each does so" for those adapters. A case that fails prints
  each far row's spread, so a red leg's annotation, readable with no token, says what its adapter drew. A leg red for
  want of anisotropy still comes to the owner before its case is skipped by name. **Rejected:** a probe branch run by
  the owner's dispatch, which keeps `main` green at the cost of a branch and a click; and the Windows box and the Mac
  probing in their own sessions, whose real GPUs are not CI's adapters.
- **2026-12-23, built: the texture path's four open mutations held** (kama-graphics `e585130`), the built entry of
  2026-12-22 having left them open, each case probed first on every adapter the Linux box has. All four are named
  `samplers: …`:
  - **the filter between mip levels, and the sampler cache's key on it:** a checkerboard of a texel each, 32 × 32,
    whose level 1, made on the GPU, is grey, drawn at a level of about 0.65 (its 32 texels across 0.84 of a quad 17
    pixels wide). `LinearMipmapLinear` blends the two levels, so it is uneven, held past 16 from the grey.
    `LinearMipmapNearest`, set after a render, reads level 1 alone at the next render, even within 2, by a sampler of
    its own;
  - **a source's upload on two devices:** a second device opened on the leg's adapter through the tests' `GpuOpen`,
    which `TexturesRun` now asks with the leg's `gpu`, and one texture drawn red by a renderer on each, nothing
    reported;
  - **the anisotropy, as the owner's entry above decided it:** a floor 10 wide and 20 long, seen from 1 above it looking
    level, into a 64 × 64 target. Its stripes are 4 texels wide and run into the distance, about a texel a pixel across
    at z = 5 and five times as dense along it, and all three filters are linear. Its far rows, 44 to 52, are held to a
    spread across the floor of at least 128 at an anisotropy of 16 and at most 16 at 1, set after a render by the same
    renderer, so the cache's key on it is held too.

  **The probe,** each case drawn on every adapter the Linux box has, debug, each row's spread across the floor its
  brightest texel's red less its darkest's:

  | adapter | far rows at 16 / 1 | the levels, blended / nearest | two devices |
  |---|---|---|---|
  | the 4090, natively (Vulkan) | 255 / 0 | 32 / 1 | red on both |
  | the 4090, in Chrome for Testing and in Firefox | 255 / 0 | 32 / 1 | red on both |
  | lavapipe, natively (CI's Linux leg) | 255 / 0 | 36 / 0 | red on both |
  | SwiftShader, in Chrome for Testing (CI's macOS page leg) | 255 / 0 | 35 / 0 | red on both |

  Nearer than row 44 the depth alone reads a level where the stripes still show; past row 52 the floor nears its end,
  at row 35. The two levels' case at a uv scale of 0.76 reads level 1 alone on the 4090, and at 0.7 level 0, so 0.84
  stands clear of the halfway level on each adapter. WARP on Windows' runner, the macOS runner's Metal, and Chrome for
  Testing and Firefox there are probed by CI's run on `main`, as the owner's entry above has it.

  **Settled building it, and reported:** the four named `samplers: …`, so FEATURES.md's Samplers row is built (a
  sampler made from a texture's settings, its wrapping, its filters and the filter between its mip levels, and its
  anisotropy where all three filters are linear, shared by every texture of the same settings), its budget the cube's
  219.7 KB, unmoved since the cases are tests alone. Natively in debug 1,611 cases at `e585130`, none failed (1,605
  before), on the 4090 and on lavapipe; the debug web leg 1,681 cases and its 23 goldens on SwiftShader, and 1,656 in
  Firefox on the 4090. The six cases were written for the mutations and green on their first run.

  **Proved by mutation,** each alone in a worktree at `e585130` on the 4090, its baseline of 1,611 cases green first:
  the four the built entry of 2026-12-22 left open, and the cache's key on the anisotropy, five, each caught. The
  filter between levels made always Nearest is caught by the two levels' case and the floor's; its key dropped, by
  the nearest level's; the anisotropy never given, by the floor at 16; its key dropped, by the floor made 1 after a
  render. The upload found whatever the device aborts the run as the second device draws, wgpu-native panicking
  ("TextureView[Id(10,41)] does not exist") as the first device's view reaches the second's bind group.
- **2026-12-23, the owner: an image and sampler that glTF names as both a base color map and a metallic-roughness map
  is a texture for each colour space, sharing the decoded image** ("A texture each (Recommended)"; asked as the
  metallic-roughness map's piece reached `textureFor`, which keyed a `Texture` by its image and sampler alone). A base
  color map reads its bytes as sRGB colour, and a metallic-roughness map as numbers, linear: a green of 128 is a
  roughness of 0.502, and read as sRGB 0.216. One `Texture` for both reads one of them wrongly. In the corpus here, 104
  `.gltf` files, one does it: Khronos' TextureTransformMultiTest draws texture 0 as material 2's base color and as
  material 13's metallic-roughness map, each at `TEXCOORD` 0 with no transform. What the peers do, each read at source:
  - **Filament** (`3cd45c5`) keys its texture caches by colour space: "We use two of each cache (indexed by
    (uint64_t)flags & 1) to prevent color space collisions (sRGB vs Linear) when the same image source is bound to
    multiple parameters" (`libs/gltfio/src/ResourceLoader.cpp:102-106`), and "A cgltf_texture can map to multiple asset
    textures (Filament textures) if they have different color space flags (sRGB vs Linear)"
    (`FFilamentAsset.h:331-332`). Both maps draw right.
  - **Godot** (`797b08e`) puts the colour space on the material's sampler, not the texture: `uniform sampler2D
    texture_albedo : source_color` (`scene/resources/material.cpp:948`) and `uniform sampler2D texture_metallic :
    hint_default_white` (`:1003`), its roughness's under `hint_roughness_*` (`:1009-1021`), and its glTF importer gives
    each slot the one texture of its image (`gltf_document.cpp`, `_get_texture`, `return p_state->images[image]`).
    Both draw right.
  - **three.js r187** keys a texture by its image and sampler,
    `const cacheKey = ( sourceDef.uri || sourceDef.bufferView ) + ':' + textureDef.sampler;` (`GLTFLoader.js:3355`), and
    `assignTexture` sets the colour space on the shared texture (`texture.colorSpace = colorSpace;`, `:3552`), which a
    metallic-roughness map sets none for, so it reads sRGB. Reported as #35859 (2026-12-07, "Shared image makes
    metallic-roughness texture use sRGB"), closed not planned: "This is an invalid use case. In practice, an image holds
    either color or non-color data. So sharing one image between the base color and metallic-roughness slots isn't a
    realistic setup"; its fix, #35860, closed unmerged. TextureTransformMultiTest is Khronos' own sample model doing it.
  - **glTFast** (`fdb5805`) marks a texture sRGB where a base color or emissive map names it
    (`GltfImport.cs:1668-1702`), each other `forceSampleLinear = textureGamma != null && !textureGamma[textureIndex]`
    (`:1790`), so a shared one's metal-roughness reads sRGB, as r187's.
  - **Bevy** (`f9a0441`) marks one linear where a data map names it
    (`crates/bevy_gltf/src/loader/gltf_ext/mod.rs:46-60`, `get_linear_textures`; `loader.rs:1261`,
    `let is_srgb = !linear_textures.contains(&gltf_texture.index());`), so a shared one's base color reads linear.
  - Unity's and Unreal's own importers were not read.

  **Decided:** `textureFor` keys a `Texture` by its image, its sampler and its colour space, so each map reads its bytes
  as glTF means them, the two `Texture`s sharing the image's `TextureSource`, decoded once. The renderer already uploads
  a source once for each way it is laid out, sRGB or not, so only the shared case costs anything, one more GPU
  texture. This is the production answer: what the spec says each map holds, as Filament and Godot draw it.
  **Rejected:** r187's one `Texture` in sRGB, and glTFast's alike, whose roughness and metalness are wrong; and Bevy's
  one linear, whose colour is wrong.
- **2026-12-23, built: `MeshStandardMaterial`'s roughness and metalness maps, and glTF's metallic-roughness textures of
  PNG drawn as both** (kama-graphics `83ca53f`), the next of the maps the texture path's first four questions settled
  ("the other maps following one at a time under three.js' names"), in FEATURES.md's Texture maps row's order, and the
  owner's entry above on an image both kinds of map name. Each was read in three.js r187 at source:
  - **the maps:** `roughnessMap()` and `metalnessMap()`, each `None` by default, a change moving `version()` and
    `graphVersion()` as `map`'s does. The roughness is its setting times the map's green and the metalness its setting
    times the map's blue, `node = roughnessNode.mul( this.getTexture( scope ).g );` and
    `node = metalnessNode.mul( this.getTexture( scope ).b );` (`src/nodes/accessors/MaterialNode.js:201`, `:229`);
  - **a slot's node in a map's place:** `const metalnessNode = this.metalnessNode ? float( this.metalnessNode ) :
    materialMetalness;` (`src/materials/nodes/MeshStandardNodeMaterial.js:153`, the roughness's at `:159`), so a
    `roughnessNode` takes the place of the roughness and its map, and a `metalnessNode` of the metalness and its, the
    map then not bound;
  - **the bindings:** each map after `map`, in three.js' order, and one texture named by both two bindings of one view
    and one sampler, as r187's `getUniformFromNode` makes a uniform for each node it is handed
    (`src/nodes/core/NodeBuilder.js:2368-2390`), each map a node of its own;
  - **the loader:** a metallic-roughness texture is both maps, one `Texture`, as
    `parser.assignTexture( materialParams, 'metalnessMap', metallicRoughness.metallicRoughnessTexture )` and its
    `'roughnessMap'` twin assign it (`examples/jsm/loaders/GLTFLoader.js:3726-3727`), in no colour space, since neither
    call names one. It is drawn on the base color map's rules, a PNG at `TEXCOORD` 0 under no `KHR_texture_transform`
    the file lists, and any other is still listed by `notDrawn()`. A PNG named by either kind of map that does not
    decode is `IMAGE_DATA_INVALID`. `textureFor` keys a `Texture` by its image, its sampler and its colour space, as the
    owner's entry above decided.

  **The drawn case, a probe first:** a lit quad whose two maps are one texel of red 255, green 230 and blue 64, under a
  roughness of 0.8 and a metalness of 0.9, held within a step to its twin with no maps, whose roughness is 0.8 × 230/255
  and metalness 0.9 × 64/255. On the 4090 a white material drew both maps dropped only 3 steps from its twin, too near
  to hold. An orange one, `0xff8040`, drew each mistake probed at least 8 apart: the roughness read from the red, 8; the
  settings dropped, 14; both maps dropped, 18; the metalness read from the red, 26. So the case is orange, and needs no
  golden.

  **Settled building it, and reported:** FEATURES.md's Texture maps row holds the two maps and glTF's
  metallic-roughness texture built. Natively in debug, 1,626 cases, none failed (1,611 before), on the 4090 and on
  lavapipe; the debug web leg, 1,696 cases and its 23 goldens on SwiftShader. The cube's web code is 219,812 B, 116 B
  more: the cube links no loader, so the material's code is all that grew. Its record and FEATURES.md's budget cells
  were raised with that reason. In the corpus here, 104 `.gltf` files, 13 PNG metallic-roughness maps at `TEXCOORD` 0
  with no transform are drawn now, in 5 files: ClearCoatTest, TextureEncodingTest, TextureTransformMultiTest,
  TransmissionRoughnessTest, and TwoSidedPlane, which the tests vendor and hold. The corpus' records hold no
  `notDrawn()`, so none moved. The other 92 on `kg-probe` at the tree: 192 files, 132 alike and 60 departing only as
  settled, each line as on 2026-12-22.

  **Proved by mutation,** in worktrees on the 4090, each baseline green first: 51, each caught. 45 were caught as
  written. Four were missed, each then caught by a case sharpened for it: the two getters crossed, which no case saw
  since each had set both maps to one texture, caught by a roughness map set alone; the roughness map declared with the
  metalness map's texture, caught by each map alone bound and sampled, as is its mirror, added; and a texture's
  extensions read no further than the first, caught by a metallic-roughness map whose transform is its second. The map
  never sampled, which kama refused to build as written, was caught rewritten. The cube's record, first written before
  an unused branch left the shader's channel read, was measured again at the tree.
- **2026-12-23, the owner: glTF's `KHR_materials_emissive_strength` is read as the material's `emissiveIntensity`, in
  the emissive map's step** ("Read it now (Recommended)"; asked as the emissive map's piece began).
  - **The problem.** glTF holds an `emissiveFactor` to 1 a channel, so a bright emissive, a lamp, a screen or a neon,
    takes the extension's `emissiveStrength` past 1. The loader read the extension for glTF-Validator's rules alone
    (`emissiveStrengthIssue`), never its value, and `notDrawn()` did not name it, so such a file drew at a strength of
    1, too dim, with no word.
  - **What the peers do,** each read at source, each one factor on the emissive:
    - **three.js r187:** `materialParams.emissiveIntensity = extension.emissiveStrength;`
      (`examples/jsm/loaders/GLTFLoader.js:883-885`), on the `MeshStandardMaterial` it makes, no physical material
      needed;
    - **Bevy** (`f9a0441`): `let emissive = base_emissive * material.emissive_strength().unwrap_or(1.0);`
      (`loader.rs:1487`), after "be willing to exceed 1.0 in our channels" (`:1484`);
    - **Godot** (`797b08e`): `material->set_emission_energy_multiplier(emissive_strength["emissiveStrength"]);`
      (`modules/gltf/gltf_document.cpp:3000-3003`);
    - **Filament** (`3cd45c5`): `emissiveFactor *= inputMat->emissive_strength.emissive_strength;`
      (`libs/gltfio/src/AssetLoader.cpp:1810-1811`).
  - **Asked first whether this was a step toward the production answer with something else still waited on,** the
    owner was told it is the extension's whole answer, as glTF defines it:
    - the scene is drawn into an `rgba16float` target before AgX tone maps it (`@kama/graphics`' `renderer.kama`,
      `output.kama`), so a value above 1 is not clipped;
    - kyoten's `ModelReader` already copies `emissiveIntensity` (`engine/src/content/model_reader.kama:135`), so the
      engine takes it at the next `.siblings` bump with no change.

    Only bloom, for the glow around a strong emissive that Unreal, Unity and Godot draw, is separate, and it is a row of
    its own in `@kama/graphics`' FEATURES.md, planned. Without bloom the surface draws brighter, with no halo.

  **Decided:** the loader reads `emissiveStrength` into `emissiveIntensity`, beside the emissive map. FEATURES.md moves
  it from the Physical material row to the standard material's. **Rejected:** a step of its own after the maps, with
  `notDrawn()` naming it meanwhile; and leaving it to the Physical material row, unread and unnamed.
- **2026-12-23, the owner: the material extensions the glTF loader does not draw are named by `notDrawn()`, a step of
  their own right after the emissive map's, before `aoMap`** ("Listed, own step next (Recommended)"; found while asking
  the entry above).
  - **The problem.** The loader makes every glTF material a `MeshStandardMaterial` (`@kama/graphics`'
    `src/loaders/gltf/meshes.kama`, `materialOf`), and reads the 13 material extensions glTF-Validator reads for its
    rules alone. So a material's clearcoat, sheen, transmission, specular, IOR, volume, iridescence, anisotropy or
    dispersion is drawn as if absent, as was its emissive strength, and so is `KHR_materials_unlit`: Khronos' UnlitTest,
    which the tests vendor, draws lit, though `MeshBasicMaterial` is built. `notDrawn()` names none of them.
  - **The rule it falls under.** The owner's entry of 2026-12-14 is that what the loader cannot draw yet is kept and
    printed, so nothing is dropped silently. Its list named texture maps and alpha modes, and no material extension.
    three.js r187 draws each of these (`GLTFLoader.js:80-106` lists its extensions), so it has no such list to follow.

  **Decided:** a step of its own, after the emissive map's and before `aoMap`: `notDrawn()` names each material
  extension a material uses that the loader does not draw, typed, with its pointer and its FEATURES row, as it names a
  texture map. Its shape, which extensions it covers and where it stands in the list are settled as the step starts.
  Any question it raises, such as an unlit material drawn as `MeshBasicMaterial`, is asked then. **Rejected:** the
  listing in the emissive map's step; an unlit material drawn as `MeshBasicMaterial` in the same step; and no listing
  until each is drawn.
- **2026-12-23, built: `MeshStandardMaterial`'s emissive map, glTF's emissive textures of PNG drawn as it, and
  `KHR_materials_emissive_strength` read as `emissiveIntensity`** (kama-graphics `fc8f303`), the next of the maps the
  texture path's first four questions settled ("the other maps following one at a time under three.js' names"), and
  the owner's first entry above. Each was read in three.js r187 at source:
  - **the map:** `emissiveMap()`, `None` by default, a change moving `version()` and `graphVersion()` as `map`'s does.
    The emissive is its colour times its intensity times the map's colour,
    `const emissiveNode = this.getColor( scope ).mul( emissiveIntensityNode );` then
    `node = emissiveNode.mul( this.getTexture( scope ) );` (`src/nodes/accessors/MaterialNode.js:239-244`), added after
    the lights, `emissive.assign( vec3( emissiveNode ? emissiveNode : materialEmissive ) );`
    (`src/materials/nodes/NodeMaterial.js:1133`), so an `emissiveNode` takes the place of the colour, the intensity and
    the map, the map then not bound;
  - **the binding:** after the roughness and metalness maps, at 7 and 8 where a material has all four, the order
    r187's `NodeMaterial.setup` builds them in: `setupDiffuseColor`, then `setupVariants`, the metalness and then the
    roughness, then `setupLighting`, the emissive (`:527-531`). Settled building it, and reported: each existing binding
    is where it was. This said "the roughness and the metalness" and the package bound them so, corrected on
    2026-12-25 (the entry on the metalness map's binding, below);
  - **the loader:** an emissive texture is the material's `emissiveMap`, in sRGB,
    `parser.assignTexture( materialParams, 'emissiveMap', materialDef.emissiveTexture, SRGBColorSpace )`
    (`examples/jsm/loaders/GLTFLoader.js:3807-3809`), on the base color map's rules, a PNG at `TEXCOORD` 0 under no
    `KHR_texture_transform` the file lists, any other still listed by `notDrawn()`. A base color map and an emissive map
    of one image and sampler are one `Texture`, both sRGB, as r187's `textureCache` gives one; an emissive map beside a
    metallic-roughness map of one image is a `Texture` of its own, as the owner's entry of 2026-12-23 keys them. A PNG
    only it names that does not decode is `IMAGE_DATA_INVALID`;
  - **the strength:** `emissiveStrength` is the material's `emissiveIntensity`, 1 where the file gives none, read
    whether or not `extensionsUsed` lists it, as r187's `getMaterialExtension` reads a material's extension
    (`GLTFLoader.js:627-639`) and as the loader builds a node's light. It is read as written, as the loader reads glTF's
    own factors: one below 0, which glTF-Validator names, is drawn so. One past float32's range refuses the file at it,
    as the other factors do. `factorNumbered` moved into the schema beside the paths it numbers, so the material's
    reader and the issues share it.

  **The drawn case:** an unlit black `MeshStandardMaterial`, its emissive `0xffc080` at an intensity of 0.8 and its
  emissive map one texel of 230, 180 and 140 in sRGB, held within a step to its twin with no map whose emissive is the
  product, linear. Drawn, 208, 121 and 60; with the map ignored, as before the change, 231, 174 and 115.

  **Settled building it, and reported:** FEATURES.md's Texture maps row holds the emissive map and glTF's emissive
  texture built, and its Standard material row the strength, moved from the Physical material row. Natively in debug,
  1,640 cases, none failed (1,626 before), on the 4090 and on lavapipe; the debug web leg, 1,710 cases and its 23
  goldens on SwiftShader. The cube's web code is 220,095 B, 283 B more: the cube links no loader, so the material's code
  is all that grew. Its record and FEATURES.md's budget cells were raised with that reason. In the corpus here, the 117
  `.gltf` files of the 25 models the tests vendor and the other 92, 23 emissive maps of PNG at `TEXCOORD` 0 with no
  listed transform are drawn now, in 14 files, and 10 in 6 files stay listed. Six strengths, in three files, now draw:
  EmissiveStrengthTest's 4, 2, 8 and 16, AnisotropyBarnLamp's 25 and ScatterPlant's 2. The other 92 on `kg-probe` at the
  tree: 192 files, 132 alike and 60 departing only as settled, each line as on 2026-12-22, since `run92.mjs` compares
  issues alone and every PNG among them decodes.

  **Proved by mutation,** in worktrees on the 4090, each baseline green first: 45, each caught. 43 were caught as
  written. The emissive map never sampled, which kama refused to build as written, was caught rewritten. And the drawn
  case's first half, "is drawn", which passed on its first run, was proved by the emissive dropped altogether: both
  twins then draw black and match, and it was among the ten cases that turned red.

- **2026-12-24, the owner: question 44, how `@kama/graphics` reaches kyoten's pin: the five copies KR-531 refuses are
  fixed on the Windows box now, (A)** ("Fix the five errors as recommended, then push both"). kyoten takes kama-graphics
  past `123ebe8` for the glTF document read (content-delivery-tool.md § Decided, question 43) and the texture path, and
  on 0.9.1232, kyoten's pin, its engine refused five copies in GFX-2's texture path: kama's KR-531 (0.9.1156) keeps a
  handle copied out of a `const` place read-only. kama's KR-532, the Linux box's `const` arc, gives such a handle a type,
  `Shared<const T>`, its step 2 giving the programs waiting on it their `const` back, and is about 4 to 6 sessions from
  its end (the owner), then a kama release and kyoten's bump; on kama's `dev` at 0.9.1323 the engine has 48 errors, 43
  of them from rules after the pin (33 of `nodes.kama`'s operators, 9 of `loading.kama`'s loops, 1 of `scene.kama`), for
  that bump. Rejected: (B) waiting for KR-532, which holds kyoten on `123ebe8`, c4 untextured and c3's tool on
  `--webgpu` past the arc's end; (C) the Linux box porting it, between its KR-532 sessions.
  1. **Three fixed for good** (kama-graphics `e8ffdca`): the loader's `textureMaps` and `textureFor`, which set each
     material's maps, are no `const fn`, and reach the materials through `BuiltMeshes.materialListMut()`. The place they
     write through is writable, so the fix holds under KR-532 too. No API changes.
  2. **Two as a named stopgap** (`6c396ed`): `Material`'s `settings(into:)` is a plain `fn`, with its 34
     implementations, and `declared` and `MaterialGpu.hold` take what they copy from by `ref`. The renderer keeps the
     textures a material declares, uploads each and lets its image go, so it writes the texture, and KR-532 alone does
     not give `settings` its `const` back. **What replaces it:** KR-532's step 2 and the renderer keeping a texture's
     state on the device itself, GFX-2's to settle, its peers read then. 0.2.0 is unreleased and already changes
     `Material` (`state()`), so the stopgap costs no version. Said in the source, SPEC's contract and CHANGELOG.
  3. **Measured:** kyoten's engine checks OK against `6c396ed` on 0.9.1232 (188 units), where it had five errors;
     natively in debug on 0.9.1126, 1,717 cases, none failed, with WARP's 23 goldens; `examples/inspect` built with no
     GPU on both compilers. The cube's web code is 220,383 B, 288 B more, all wasm: kama compiles a method that may write
     `this` as a checked body and a local one behind a dispatch on its access check, which a `const fn` needs neither of,
     and the two materials' `settings` are the four functions its C gains. Its record and FEATURES.md's four cells were
     raised with that reason. Left for kama-graphics' own bump past 0.9.1156, which waits on `@kama/gpu` 0.1.1: the tests
     program's own 32 copies on 0.9.1232, 30 of them `GLTF.scenes()` and `materials()` read through `const`, which that
     bump gives by value as `cameras()` does (the entry of 2026-12-16), and `standin`'s and `views`' one each.
- **2026-12-24, the owner: a glTF material's `KHR_materials_unlit` is named by `notDrawn()` with the other twelve
  extensions the loader does not draw, and drawn in a step of its own right after, before `aoMap`** ("List now, own
  step next (Recommended)"; asked as the material extensions' step began, the question the entry of 2026-12-23 kept
  for it).
  - **The problem.** Unlit is the one extension whose material is built: `MeshBasicMaterial`, FEATURES' Unlit material
    row. Only the loader does not make it, every glTF material being a `MeshStandardMaterial`. Drawing it as r187 does
    changes the type that `GLTF.materials()`, `defaultMaterial()` and `GLTFPrimitive.material()` hold, a
    `MeshStandardMaterial` today. kyoten's `ModelReader` reads `p.material()` as one
    (`engine/src/content/model_reader.kama:65`), so the engine would follow at the next `.siblings` bump.
  - **What the peers do,** each read at source:
    - **three.js r187:** a type of its own, `getMaterialType() { return MeshBasicMaterial; }`
      (`examples/jsm/loaders/GLTFLoader.js:821-825`), given the colour and the map of `pbrMetallicRoughness` alone
      (`:827-855`). No normal, occlusion or emissive map reaches it (`materialType !== MeshBasicMaterial`, `:3772`,
      `:3788`, `:3800`, `:3807`);
    - **Bevy** (`f9a0441`): a flag on its one `StandardMaterial`, `unlit: material.unlit(),` (`loader.rs:1529`);
    - **Godot** (`797b08e`): a mode on its one `BaseMaterial3D`,
      `material->set_shading_mode(BaseMaterial3D::SHADING_MODE_UNSHADED);` (`modules/gltf/gltf_document.cpp:2996-2997`);
    - **glTFast:** drawn, `ExtensionName.MaterialsUnlit` among its `k_SupportedExtensions`
      (`Runtime/Scripts/GltfImport.cs:173`).

    Filament was not read.
  - **Whether a loader names what it reads and does not draw:** only glTFast does. It gives a Warning for each used
    extension it does not support, `CheckExtensionSupport(Root.extensionsUsed, false);` (`GltfImport.cs:1566`),
    "glTF extension {0} is not supported" (`Logging/LogMessages.cs:307`). The others speak only of a required
    extension. r187 warns only of a required one,
    `if ( extensionsRequired.indexOf( extensionName ) >= 0 && plugins[ extensionName ] === undefined )`
    (`GLTFLoader.js:545-549`); Godot fails a required one it does not support (`gltf_document.cpp:7412-7414`); and Bevy
    warns only of a required meshopt (`loader.rs:310-318`).

  **Decided:** unlit is named by `notDrawn()` now, and drawn in the next step, before `aoMap`. That step's question is
  r187's type of its own against Bevy's and Godot's flag on the standard material. It is surveyed and asked as the step
  starts. **Rejected:** drawing it as `MeshBasicMaterial` in this step, which would bring the API's change in with the
  listing.
- **2026-12-24, built: `GLTF.notDrawn()` names each material extension the loader reads and does not draw**
  (kama-graphics `aa7d316`, on the Windows box's `6c396ed`). This is the step the owner's entry of 2026-12-23 made, with unlit named in it by the
  entry above.

  **Settled at the step, for the owner to object to,** each following a precedent of the loader's:
  - **the shape:** `GLTFUndrawn::MaterialExtension(material:, extension:)`, a `GLTFMaterialExtension` naming which, in
    the order of their names. Each is named alone, with none of its values, as a skin and a texture map are named
    (2026-12-17: each named alone until the step that draws it reads it whole);
  - **which:** thirteen. These are glTF-Validator's material extensions (`40a561d`, `lib/src/ext/`) but
    `KHR_materials_emissive_strength`, drawn since 2026-12-23, and glTF-Transform's `KHR_materials_diffuse_transmission`:
    anisotropy, clearcoat, diffuse transmission, dispersion, IOR, iridescence, the archived specular-glossiness,
    retroreflection, sheen, specular, transmission, unlit and volume. An extension's own texture maps, seventeen in all,
    are named with it, not each.
    - `KHR_materials_variants` belongs to a primitive, and the file's default material is drawn as the file means it,
      so it is not named.
    - A material extension neither tool reads, such as `KHR_materials_diffuse_roughness` or `EXT_materials_bump`, both
      of which r187 draws, stays `UNSUPPORTED_EXTENSION`'s note;
  - **when:** whenever a material gives one, `{}` included, and whether or not `extensionsUsed` lists it, as the
    material's reader reads its maps and its strength. One given twice is named once, at its first place. One
    `extensionsRequired` lists still refuses the file at it, as every required extension but `KHR_lights_punctual`
    does;
  - **where:** at `/materials/i/extensions/<name>`, "a material's <name>", after the material's texture maps and
    before the next material's own item, in the order the file first gives each, as glTF-Validator links them;
  - **the rows:** `transmission` for the transmission, the volume and the diffuse transmission, the row whose Known as
    names them; `material-unlit` for the unlit; `material-physical` for the other eight; and `material-specgloss` for
    the specular-glossiness.
    - Spec-gloss gets a row of its own, planned, because it is no lobe of the physical material: Godot converts it to
      metal-roughness as it imports, `spec_gloss_to_rough_metal(spec_gloss, material);`
      (`gltf_document.cpp:3069`), glTFast draws it (`GltfImport.cs:172`), and r187 no longer reads it.
    - FEATURES.md's Physical material row names retroreflection among its methods, and its Transmission row's Known
      as and methods gain the diffuse transmission. The Unlit material row reads partial, `MeshBasicMaterial` built and
      glTF's `KHR_materials_unlit` not drawn, until the next step.

  **Settled building it, and reported:**
  - **The 2026-12-23 entry was wrong about UnlitTest.** Khronos' UnlitTest, which the tests vendor, does not draw lit.
    It is refused at `/extensionsRequired/0` ("the file requires KHR_materials_unlit, which this loader does not
    read"), which its corpus record holds. The unlit material drawn lit with no word is a file that uses the extension
    without requiring it: in the corpus here, TrafficCone and PointLightIntensityTest. The next step's drawing of
    unlit has to take it as required too.
  - **A gap the emissive strength's step left:** `KHR_materials_emissive_strength` is drawn, but a file that requires it
    is still refused, since `reads()` accepts `KHR_lights_punctual` alone. No file in the corpus requires it. It is
    raised with the owner.
  - **The counts at `fc8f303`:** natively in debug, 1,646 cases, none failed (1,640 before), on the 4090 and on
    lavapipe; the debug web leg, 1,716 cases and its 23 goldens on SwiftShader. The cube's web code is 220,095 B, as its
    record says: the cube links no loader.
  - **Rebased onto `6c396ed`,** the Windows box's three commits pushed meanwhile: natively 1,654, none failed, on both.
    The cube's web code is 220,383 B, as the record `6c396ed` raised says.
  - **The debug web leg overflows its 256 KiB stack there, from `f2fb5b7`, before this commit,** at `fc8f303` green.
    It fails in `gltf_document.kama`'s `gltfExtensionsReadCases`, through `parse`, `readFile` and the JSON's
    deserializers, the test's own frame 85,920 B and `readFile`'s 33,968 B. Only CI's macOS job runs a web leg, and it
    was dropped on the last four runs. The owner: "That session fixes it (Recommended)", the Windows box's, which owns
    `f2fb5b7` and was about to mutate its files; this commit was pushed meanwhile, as it does not touch that path
    (FIRST-SLICE § Where it stands, Next).
  - **The corpus:** of the 117 `.gltf` files of the 25 models the tests vendor and the other 92, 100 load and 17 are
    refused as before, seven of them for requiring a material extension. 41 of the 100 now name 1,516 material
    extensions: 694 iridescence, 399 IOR, 150 transmission, 115 volume, 66 anisotropy, 46 specular, 26 dispersion,
    11 clearcoat, 4 diffuse transmission, 2 sheen, 2 unlit and 1 retroreflection. The other 92 on `kg-probe` at the
    tree: 192 files, 132 alike and 60 departing only as settled, `results92.txt` byte for byte as before, since
    `run92.mjs` compares issues alone.

  **Proved by mutation,** in three worktrees on the 4090, each baseline green first: 51, every one caught as written,
  at `fc8f303` and again at the rebased commit.
  - Each of the thirteen names was dropped, read as its neighbour and given another row.
  - The call was dropped, and moved before the maps, after every material and after the lights. It was also run only
    where `extensionsUsed` is given.
  - The file's order was reversed.
  - The emissive strength and an extension neither tool reads were named.
  - The pointer, the words and the material's index were changed.
  - A name given twice was kept twice.

  The case of none named, green on its first run, is proved by the two mutations that name the strength and an unread
  extension. The order case was sharpened before the run, the next material given a `MASK` of its own, and the
  mutation that lists every material's extensions after all the materials is caught by it alone.
- **2026-12-24, the owner: glTF's `KHR_materials_unlit` is held as a type in `@kama/graphics` and as a flag in kyoten,
  and the loader takes it and `KHR_materials_emissive_strength` as required** ("Type in library, flag in kyoten
  (Recommended)", after "what is the production answer for kama/kyoten? what do others do?"; and "Yes, in this step
  (Recommended)"). Asked as the unlit step began, the question the entry above kept for it.
  - **The problem.** A glTF material can be marked unlit: drawn in its colour, whatever lights it. The spec's colour is
    "the product of `baseColorFactor`, `baseColorTexture`, and vertex color (if any)", and "Alpha coverage and
    doubleSided still apply to unlit materials". Every other property of the PBR model is "meant only as fallbacks"
    (KhronosGroup/glTF, `extensions/2.0/Khronos/KHR_materials_unlit/README.md`). The library already has an unlit
    material, `MeshBasicMaterial`. Whatever shape is chosen, the same pixels are drawn. The choice is whether the
    loader hands back that type, or the standard material with its lighting turned off.
  - **What the peers do,** each read at source but Unreal:

    | Peer | An unlit glTF material | Read at |
    |---|---|---|
    | three.js r187 | a type of its own, `getMaterialType() { return MeshBasicMaterial; }`, given the colour and the map alone; unlit takes the place of every other material extension | `examples/jsm/loaders/GLTFLoader.js:821-855`, `:3690-3700` |
    | Unity, glTFast | one `Material` class, an unlit shader graph of its own, `material = GetUnlitMaterial(gltfMaterial); materialType = MaterialType.Unlit;` | `Runtime/Scripts/Material/ShaderGraphMaterialGenerator.cs:221-227` (`fdb5805`) |
    | Bevy | a flag on its one `StandardMaterial`, `pub unlit: bool`, "Normals, occlusion textures, roughness, metallic, reflectance, emissive, shadows, alpha mode and ambient light are ignored"; `out.color = pbr_input.material.base_color;` | `crates/bevy_pbr/src/pbr_material.rs:689-693`, `src/render/pbr.wesl:83-87` (`0d12e9b`) |
    | Godot | a mode on its one `BaseMaterial3D`, `SHADING_MODE_UNSHADED`, drawn as `frag_color = vec4(albedo, alpha);` | `modules/gltf/gltf_document.cpp:2996-2997` (`797b08e`), `servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl:3180-3181` (`1d0a6fe`) |
    | Filament | a key on its one generated material, `.unlit = !!inputMat->unlit`, drawn `Shading::UNLIT`, its emissive set only `if (!config.unlit)`, and its extensions' lobes only where it is not unlit | `libs/gltfio/src/AssetLoader.cpp:1610-1619`, `:1650`; `JitShaderProvider.cpp:190`, `:806-807` (`e617d5e`) |
    | Unreal | a material's Shading Model: "The **Unlit** Shading Model only outputs Emissive for color". How its glTF importer makes one is not in its docs | dev.epicgames.com, "Shading Models in Unreal Engine" (5.9) |

    All six draw the same thing: the colour times its map times the vertex colours. Each keeps the alpha and the sides,
    and drops the emissive, the normals and the lights. They split by how their materials are built. A library of
    typed presets (three.js), or of a shader for each look (Unity), gives unlit a type or a shader of its own. An
    engine with one material and a shading mode (Bevy, Godot, Filament, Unreal) gives it a flag.
  - **The production answer for each, each tier built as its peers are:**
    - **`@kama/graphics` is three.js-shaped**, typed presets over one node system (area 3, item 2: "The presets keep
      Three.js's names"). So its loader hands back the type, held in a typed `GLTFMaterial`, `Standard` or `Basic`, as
      `AttributeArray` holds a typed array (the owner's entries of 2026-12-13). In kama this is more than following
      three.js:
      - **No reader can miss unlit.** kama has no downcast, and a `match` takes every case, so a reader that does not
        handle unlit does not compile. With a flag, a reader that never asks draws an unlit file lit with no word, and
        kyoten's `ModelReader` would do so as it stands, copying the colour, the metalness and the roughness. That is
        the silent drop the owner's entry of 2026-12-14 rules out.
      - **The library keeps one way to draw unlit**, and the standard material gains no mode in which most of its
        settings do nothing. Its WGSL is the same either way.
      - **It costs no version.** About 46 reads in three test files become a `match`, and kyoten's `ModelReader` at
        its bump. 0.2.0 is unreleased and already changes `Material`.
    - **kyoten's `Material` is record-written data,** as Unity's, Unreal's, Godot's and Bevy's material assets are, so
      it gains a flag, `unlit`, as question 42 already expects ("until `Material` gains an unlit flag (glTF's
      `KHR_materials_unlit`)", content-delivery-tool.md § Decided, 2026-12-23). The platform draws an unlit `Material`
      as a `MeshBasicMaterial`, as c3 draws the missing magenta, and `ModelReader`'s `match` sets the flag. It is built
      at the `.siblings` bump that takes the unlit commit.
  - **The emissive strength as required.** It has been drawn since `fc8f303`, yet a file requiring it was still
    refused, since `reads()` took `KHR_lights_punctual` alone. r187 warns only of a required extension with no plugin
    (`GLTFLoader.js:545-549`), and the strength has one (`:209`). Godot lists it among those it supports
    (`get_supported_gltf_extensions_hashset`, `gltf_document.cpp:7016`).

  **Decided:**
  - The glTF loader makes an unlit material a `MeshBasicMaterial`, held as `GLTFMaterial::Basic(material:)`, and every
    other material a `MeshStandardMaterial`, held as `GLTFMaterial::Standard(material:)`. Each of `GLTF.materials()`,
    `defaultMaterial()` and `GLTFPrimitive.material()` gives that type.
  - `reads()` takes `KHR_materials_unlit` and `KHR_materials_emissive_strength` as required, beside
    `KHR_lights_punctual`, in the same step.
  - kyoten's `Material` gains `unlit` at the bump that takes the commit.

  **Rejected:** a flag in both, `MeshStandardMaterial.unlit()` in the library, which leaves a reader that never asks
  drawing unlit files lit, and gives the library two ways to draw unlit.
- **2026-12-24, built: glTF's `KHR_materials_unlit` drawn, `GLTFMaterial::Basic`, a `MeshBasicMaterial`, and the
  loader taking it and `KHR_materials_emissive_strength` as required** (kama-graphics `8f311f8`, on `aa7d316`). This is
  the step the entry above decides.
  - **The type:** `GLTFMaterial`, `Standard(material:)` a `MeshStandardMaterial` or `Basic(material:)` a
    `MeshBasicMaterial`, its `material()` the `Shared<Material>` it draws with, as a `Mesh` holds it.
    `GLTF.materials()`, `defaultMaterial()` and `GLTFPrimitive.material()` give it, and the default material is always
    `Standard`.
  - **An unlit material** is a `MeshBasicMaterial` with:
    - its `baseColorFactor`;
    - its base color texture as its `map`, in sRGB;
    - `Side::Double` where it is `doubleSided`;
    - `vertexColors` on where its primitive gives `COLOR_0`.

    This is how r187's `GLTFMaterialsUnlitExtension` makes it (`GLTFLoader.js:821-855`). Every factor's refusal
    stands, unlit or not, since those are the file's rules whatever is drawn.
  - **`reads()`** takes `KHR_materials_unlit` and `KHR_materials_emissive_strength` beside `KHR_lights_punctual`, so a
    file requiring either loads.

  **Settled at the step, for the owner to object to,** each following the spec, r187 or Filament, or a precedent of the
  loader's:
  - **unlit is drawn whether or not `extensionsUsed` lists it,** as the emissive strength and `notDrawn()`'s listing
    read a material's extensions. r187 would throw on such a file: its `extensions[KHR_MATERIALS_UNLIT]` is set only
    from `extensionsUsed` (`:529-530`), then read at `:3692`;
  - **an unlit material's other properties are neither drawn nor named.** Its metallic-roughness and emissive textures
    are not decoded. `notDrawn()` names none of its metallic-roughness, normal, occlusion or emissive maps, nor its
    other material extensions. This follows:
    - the spec's "ignoring all properties of the default PBR model related to lighting or color";
    - r187's `materialType !== MeshBasicMaterial` (`:3772`, `:3788`, `:3800`, `:3807`), and its unlit branch, which
      skips every other extension (`:3690-3700`);
    - Filament's `!inputMat->unlit` (`AssetLoader.cpp:1610-1619`).

    `notDrawn()` still names two things: its alpha mode, `MASK` or `BLEND`, since the spec keeps alpha for unlit and
    the library does not draw it yet; and its base color map where that is not drawn;
  - **`GLTFMaterialExtension` loses `Unlit`,** so `notDrawn()` names twelve.

  **Settled building it, and reported:**
  - **The tests' reads** of a material's standard settings go through one helper. It gives a `Basic` as a standard
    material no case could pass with.
  - **UnlitTest loads.** Its two records are rewritten by `tools/update-corpus.sh`: 2 draw calls and 2 materials, and
    the three `BUFFER_VIEW_TARGET_MISSING` hints glTF-Validator names, the two lists alike. The corpus case that held a
    required extension's refusal with UnlitTest now holds it with Box's Draco form.
  - **The drawn case:** an unlit glTF quad under a strong sun, its emissive white, drew white before the change
    (255 255 255 at its middle). After it, it draws the bytes of its `MeshBasicMaterial` twin.
  - **The counts:**
    - natively in debug, 1,660 cases, none failed (1,654 before), on the 4090 and on lavapipe;
    - the release web leg, 1,730 cases and its 23 goldens on SwiftShader;
    - the debug web leg overflows as at `f2fb5b7`, until the Windows box's fix;
    - the cube's web code is 220,383 B, as its record says, since the cube links no loader.
  - **The corpus:** of the 117 models' `.gltf` forms, 102 load and 15 are refused, five of them for requiring a
    material extension. Before, it was 100 and 17, seven of them for a material extension: UnlitTest and
    AnimationPointerUVs now load. The other 92 on `kg-probe` at the tree: 192 files, 132 alike and 60 departing only
    as settled.
    - Before this step, AnimationPointerUVs' two forms were refused at the required unlit.
    - Now their only departure is the diffuse transmission's of 2026-12-18. glTF-Validator alone names
      `UNUSED_OBJECT` at the 8 textures only `KHR_materials_diffuse_transmission` names. It also names it at the
      `TEXCOORD_0` of the 6 primitives whose materials' only maps are that extension's, maps the owner's 17 of that
      day read as a texture map's place.
    - `run92.mjs` held the textures already. It now holds the attribute too, which no file had shown before.
  - **Proved by mutation,** in three worktrees on the 4090, each baseline green first: 21, every one caught.
    - Unlit was read as standard, and every file's material 0 as unlit.
    - Each of the two required names was dropped.
    - The colour, the side and the map were dropped, and the vertex colours, an unlit one's and a standard one's.
    - The base colour was named where drawn, and not named where not.
    - The metallic-roughness and the emissive textures were decoded.
    - The metallic-roughness map was named, then the other maps and extensions, and `notDrawn()` read no material as
      unlit.
    - Unlit was read only where `extensionsUsed` lists it.
    - The default material was made `Basic`.
    - The standard map, metalness map and emissive map were dropped, in the code the change moved.

    Every new case was red first. One mutation, unlit read only where listed, was first written moving the material on
    one path alone, which kama refuses. Written again to compile, it was caught.
  - **kyoten's half waits for the bump.** Against the tree, the engine checks with one error,
    `model_reader.kama:65`'s `p.material()`, which gives a `GLTFMaterial` where it holds a
    `Shared<MeshStandardMaterial>`. `ModelReader`'s `match`, `Material`'s `unlit`, and the platform drawing it as a
    `MeshBasicMaterial` are built at the `.siblings` bump that takes this commit. They are, in its built entry of
    2026-12-25 below.
- **2026-12-25, the owner: a glTF material stays one material, its `vertexColors` on where a primitive drawing it has
  `COLOR_0`** ("Keep it, fix the records (Recommended)"). The Windows box's c4 found the loader turning `vertexColors`
  on in a material every primitive naming it shares, where three.js r187 draws a copy, and recorded it as a bug of the
  package's (content-delivery-tool.md § Decided, question 45's item 2). It is the entry of 2026-12-16 above, decided
  with its reason: here a geometry with no colour draws as with the flag off. That reason still holds: `tinted` takes
  the vertex colour only where the material's flag is on and the geometry has a `color` attribute (kama-graphics
  `src/material.kama:308`, `if (!state.vertexColors || !builder.hasGeometryAttribute(name: "color"))`, as r187's
  `NodeMaterial.setupDiffuseColor`, `this.vertexColors === true && geometry.hasAttribute( 'color' )`).
  - What differs from r187 is what a program reads: `GLTF.materials()` gives such a material with `vertexColors()`
    true, where r187's `parser.getDependency( 'material', i )` keeps its own false and draws a clone keyed
    `'ClonedMaterial:' + material.uuid + ':vertex-colors:'` (`GLTFLoader.js:3627-3630`). Setting it off turns the
    colours off on every primitive drawing it.
  - kyoten is not hit, since its platform builds its own materials and reads each primitive's own `color` attribute
    (`engine/src/platform/draw.kama:699`).

  Nothing changes in the package. The two records calling it a bug are corrected to point here.
- **2026-12-25, the owner: `aoMap` reaches a lighting model as one typed input to its `indirect`, and
  `MeshBasicMaterial` takes it too** (asked as GFX-2's second part reached its occlusion map, the next map under
  three.js' names by the entry of 2026-12-22, the peers read at source: three.js r187, Bevy `e715d2d`, Filament
  `e617d5e`, Godot `1d0a6fe`). The occlusion darkens the indirect light alone, never a directional light's, in every
  peer by default. But `@kama/graphics`' `LightingModel` contract had `direct(lightDirection:, lightColor:)` and
  `indirect(irradiance:)` alone, so the occlusion had no way in.
  - **Decided** ("One typed input (Recommended)", after "is option 1 the production answer?", option 1 being the
    occlusion as a parameter of `indirect`): **`indirect` takes one typed input, carrying `irradiance()` and
    `occlusion()` now, 1 where the material has none.** Each model applies the occlusion as it knows how, and each
    later indirect input joins the type as a member, so a program's own model breaks once, now, and not again:
    environment maps' radiance, a light map's irradiance, screen-space occlusion and a bent normal. The type's name is
    settled building it; Filament's `IndirectLight` is its environment object, so that name is not taken.
    - `PhysicalLightingModel` multiplies its ambient diffuse by the occlusion. Its specular occlusion, r187's
      `clamp(pow(NdotV + ao, exp2(-16r - 1)) - 1 + ao)`, is built with environment maps, since its indirect specular
      is zero until then and no case could see it.
    - `direct` keeps its two inputs, which r187's `direct` takes too, an area light being a method of its own
      (`directRectArea`).
  - **`MeshBasicMaterial` takes `aoMap`, `aoMapIntensity` and an `aoNode` in the same step** ("Both, as three.js
    (Recommended)"). Its colour is multiplied by the occlusion, as r187's `BasicLightingModel.indirect` multiplies it.
    Its `lightMap`, the other half of r187's basic indirect, is a step of its own. glTF's loader gives an unlit
    material no occlusion texture, as r187's (`GLTFLoader.js:3788`, `materialType !== MeshBasicMaterial`).
  - What the peers do, each read at source:
    - three.js r187 hands each model one context object, `{ radiance, irradiance, iblIrradiance, ambientOcclusion:
      float( 1 ), reflectedLight, … }` (`nodes/lighting/LightingContextNode.js`, `getContext`), which each model's
      `indirect( builder )` reads. `BasicLightingModel.indirect` multiplies its indirect diffuse, its light map's or
      1, by `ambientOcclusion`, then by `diffuseColor.rgb`; `PhongLightingModel.indirect` multiplies its by it; and
      `PhysicalLightingModel.indirect` ends with its own `ambientOcclusion( builder )`, which multiplies the indirect
      diffuse by it and the indirect specular by the specular occlusion above. `LightingModel.ambientOcclusion` is an
      empty hook that `LightsNode` never calls. `MeshBasicNodeMaterial` sets `this.lights = true` and draws through
      `BasicLightingModel`, so its `aoMap` darkens its colour.
    - Bevy hands `apply_pbr_lighting( in: PbrInput )` one input holding `diffuse_occlusion: vec3<f32>` and
      `specular_occlusion: f32` (`pbr_types.wesl`). The occlusion texture's red multiplies the diffuse occlusion
      (`pbr_fragment.wesl:543-545`). The ambient light is `(diffuse_ambient + specular_ambient * specular_occlusion) *
      lights.ambient_color.rgb * occlusion` (`pbr_ambient.wesl`); the environment's diffuse takes the diffuse
      occlusion and its specular the specular occlusion, which stays 1 unless screen-space occlusion derives it from
      the same formula (`pbr_fragment.wesl:555`).
    - Filament's `evaluateIBL( const MaterialInputs material, … )` takes `diffuseAO = min( material.ambientOcclusion,
      ssao )` and derives `specularAO( shading_NoV, diffuseAO, pixel.roughness, … )`, Lagarde's by default
      (`surface_light_indirect.fs:814-817`, `surface_ambient_occlusion.fs:131`).
    - Godot multiplies its ambient light by `ao` and its specular by a specular occlusion of its own; its
      `ao_light_affect`, 0 by default, reaches the direct light too, which its docs say "typically looks unrealistic"
      (`BaseMaterial3D.xml`).
  - **Rejected:** the occlusion as a bare parameter of `indirect`, each later input another break for every
    program's model; `lit` multiplying the indirect parts itself, the contract kept, where no model can treat the
    occlusion differently and its specular occlusion cannot be built; and a third contract method, as r187's hook
    names one, whose order against `indirect` would become part of the contract.
- **2026-12-25, built: `aoMap` on `MeshStandardMaterial` and `MeshBasicMaterial`, `LightingModel.indirect` taking
  `IndirectInputs`, and glTF's occlusion textures of PNG drawn as `aoMap`** (kama-graphics `9e8d5e8`), the entry
  above and the next of the maps under three.js' names (2026-12-22). Each was read in three.js r187 at source:
  - **the contract:** `indirect(inputs: IndirectInputs)` and `lit(model:, inputs:)`. `IndirectInputs.make()` holds
    `irradiance()`, the scene's ambient lights' sum, and `occlusion()`, 1 unless the material sets `occlusionMut()`. The
    type's name was settled building it. `PhysicalLightingModel` multiplies its indirect diffuse by it, as r187's
    `ambientOcclusion` step multiplies `indirectDiffuse`. kyoten's code implements no `LightingModel` and calls no
    `lit`, so the bump to it changes nothing of kyoten's for the contract;
  - **the map:** the occlusion is the map's red less 1, times `aoMapIntensity`, plus 1,
    `this.getTexture( scope ).r.sub( 1.0 ).mul( this.getFloat( 'aoMapIntensity' ) ).add( 1.0 )`
    (`src/nodes/accessors/MaterialNode.js:424`), an `aoNode` in the place of both (`NodeMaterial.setupAmbientOcclusion`,
    `src/materials/nodes/NodeMaterial.js:1056-1078`). A change to the map moves both version numbers, to the intensity
    `version()` alone, and to the node `graphVersion()`. `aoMapIntensity` is a setting only where the map is drawn;
  - **the binding:** after the colour map. r187's `NodeMaterial.setup` runs `setupDiffuseColor`, then
    `setupAmbientOcclusion`, then `setupVariants` (`:527-529`). A standard material with an `aoMap` has its other three
    maps two bindings on, and one without has each where it was. Settled building it, and reported;
  - **the loader:** a lit material's occlusion texture is its `aoMap`, in no colour space,
    `parser.assignTexture( materialParams, 'aoMap', materialDef.occlusionTexture )`, its `strength` the
    `aoMapIntensity`, set beside it, and none for a `MeshBasicMaterial`
    (`examples/jsm/loaders/GLTFLoader.js:3788-3796`). It is drawn on the base color map's rules. Read in no colour
    space, as the metallic-roughness map is, a packed occlusion-roughness-metallic image of one sampler is one `Texture`
    for the three maps. The strength is set whether or not the map is drawn, as r187 sets it, read as written, refused
    past float32's range, and named `VALUE_NOT_IN_RANGE` outside 0 to 1 after its `texCoord`, as glTF-Validator
    `40a561d` reads it (`lib/src/base/material.dart:206-208`).

  **The drawn cases:** a white material and an `aoMap` of one texel of red 64 at an intensity of 0.75, an occlusion of
  (64/255 − 1) × 0.75 + 1. Under an ambient light of 2, it is held within a step of its twin with no map under 2 × the
  occlusion. Under a sun alone, it is held within a step of its twin, unoccluded. A `MeshBasicMaterial` with it is held
  within a step of its twin whose colour is the occlusion.

  **Settled building it, and reported:** FEATURES.md's Texture maps row is built, every map it names drawn. The cube's
  web code is 220,799 B, 416 B more. 68 B of that are the trap sites' line numbers in `material.kama`, moved by
  rewrapping its comments; the rest is the materials' code and `lit`'s, since the cube links no loader.

  - **The counts at `9e8d5e8`,** on kama-graphics' pin 0.9.1126: natively in debug, 1,688 cases, none failed (1,660
    before), on the 4090 and on lavapipe. On the web, Chrome for Testing ran 1,758 cases in debug and in release, its
    23 goldens matched on SwiftShader, and Firefox 160 ran 1,733 in each, none failed. The 92 corpus models gave 192
    files, 60 DEPARTS and 132 SAME, `results92.txt` byte for byte as at `b8df3a7`.
  - **Proved by mutation,** on the tree before its comments were rewrapped, which changed no code: 87, every one caught.
    75 of the first 82 were caught as written, and two that kama refused were caught rewritten. Five survived, all on
    `MeshBasicMaterial`. They were caught once one case read the versions before the colour map was set and two cases
    were added, for its intensity and its node. Five more were written for those two cases and caught.
- **2026-12-25, built: the metalness map bound before the roughness map, as three.js r187 builds them**
  (kama-graphics `c33355c`; the owner, on the claim found at the session's end: "if you need to fix the claim and
  reword you can do that as well"). `MeshStandardMaterial` declared its `roughnessMap` before its `metalnessMap`, and
  its comments, SPEC and CHANGELOG called that r187's order, as this doc's entry on the emissive map did. r187 builds
  the metalness first, `metalness.assign( metalnessNode );` before `roughness.assign( roughnessNode );` in
  `MeshStandardNodeMaterial.setupVariants` (`src/materials/nodes/MeshStandardNodeMaterial.js:149-162`), and its loader
  assigns `metalnessMap` before `roughnessMap` (`examples/jsm/loaders/GLTFLoader.js:3726-3727`). Rewording the claim
  would have left a departure from r187 with no reason, so the code moved: the maps are declared `map`, `aoMap`,
  `metalnessMap`, `roughnessMap` and `emissiveMap`, and with all five the metalness map is at 5 and the roughness map
  at 7. One alone is where it was. Nothing draws otherwise, and kyoten's code names no binding.
  - **The counts at `c33355c`,** on kama-graphics' pin 0.9.1126: the three binding cases red first, 3 failed, then
    1,688 cases natively in debug, none failed, on the 4090 and on lavapipe, and Chrome for Testing's debug leg 1,758
    cases, its 23 goldens matched on SwiftShader. The cube's web code is 220,714 B, 85 B less, its record lowered with
    the reason. The comment above the two branches was kept at four lines: at five, the trap sites' line numbers after
    it moved and the cube measured 220,884 B. Its cases were red first, so no mutation is owed.
- **2026-12-25, built: kyoten's half of unlit, at the `.siblings` bump to kama-graphics `b8df3a7`** (the entry of
  2026-12-24, "Type in library, flag in kyoten"). The bump takes `aa7d316`, `8f311f8`, `9958d97` and `b8df3a7`, which
  change no manifest, so no lock moves; kyoten's fixture models use no material extension, so no notice held changes.
  The code and the bump are one commit, since the engine checks at `b8df3a7` with the one error above.
  - **`Material` gains `unlit`,** a `bool`, false by default: `"Material": { "unlit": true }` is drawn in its colour
    alone, whatever lights it, its metallic, roughness and emissive not drawn. `Material` is 40 B where it was 36, the
    flag padded to 4 after its nine `float32`s.
  - **`ModelReader` reads a `GLTFMaterial`:** `Standard(material:)` as before, and `Basic(material:)`, glTF's
    `KHR_materials_unlit`, as an unlit `Material` of its colour in sRGB, its other fields their defaults, so nothing of
    the lit model is carried.
  - **The platform draws an unlit `Material` as a `MeshBasicMaterial` of its colour,** with `vertexColors` on a
    primitive with colours, as the lit one; a lit one is the `MeshStandardMaterial` as before. Each kept material holds
    either, so `sameMaterialAs` compares `unlit` too: a lit and an unlit material of the same numbers are two entries,
    two unlit ones one. A test reads an entry's basic material through `basicAt`, beside `standardAt`.
  - **Tested:** the engine's cases went from 1,723 to 1,732, natively in debug:
    - **reading:** a GLB with `KHR_materials_unlit`, one primitive in the unlit material and one in the lit; the unlit
      one is read unlit in its colour in sRGB, holding nothing of the lit model, beside a lit one read lit, and the file
      hands back no notice. The crate's material is read lit;
    - **the record:** `{"unlit": true}` reads, the rest at their defaults;
    - **the drawing:** an unlit `Material` is drawn in the library's basic material, its colour its one setting; lit
      and unlit are two entries; a model's unlit part is drawn unlit with its vertex colours and its lit part lit; and
      an own unlit `Material` covers every part.

    On a stub that read `Basic` as a default `Material` and drew every material standard, 6 failed: the unlit read,
    `Material`'s size and the four drawing cases. The other four were green at their first run; the commit's 8
    mutations (on a worktree of `16f81d2`'s code) were each caught: an unlit material read with the lit model's
    numbers, or its colour kept linear; a lit one read unlit; an unlit one named as a notice; the record's `unlit` not
    read; a lit and an unlit material one entry; an unlit material's vertex colours not drawn; and its colour not set,
    the library's white.
  - **The smoke, natively in debug:** `kama check` on the engine, its tests and physics_jolt; the engine's 1,732 cases;
    and the tool's thirteen groups, fps's 50 cases among them.
  - **The web code,** each record written with its reason, measured on `86a1480` at kama-graphics `6c396ed` to the
    byte: the hello cube goes from 404,935 B to 404,520 B, 364 B less in the wasm and 51 B less in the JS; fps from
    929,143 B to 933,063 B, 3,896 B more in the wasm and 24 B more in the JS. fps links the glTF loader, which the bump
    has reading `KHR_materials_unlit` as a `MeshBasicMaterial`, naming a material's extensions and reading a file in
    stages; the hello cube names no model and links none of it.
- **2026-12-25, the owner: a texture's `channel` reads any texture coordinate set, as three.js** ("Any set, as three.js
  (Recommended)"; asked as GFX-2's second part reached a map's `channel`, the texture path's next after `aoMap`). Each
  map sampled `uv()`, set 0, and the glTF loader left in `notDrawn()` every map whose `texCoord` is not 0. In Khronos'
  157 sample models, every map reads set 0 or set 1. Eight files read set 1: six for occlusion alone, MultiUVTest for
  its emissive map, and TextureTransformMultiTest for every map. MosquitoInAmber holds a `TEXCOORD_2` that no map
  reads. glTF asks clients for two sets: "client implementations **SHOULD** support at least the following:
  `TEXCOORD_0`, `TEXCOORD_1`, `COLOR_0`, and the pair `JOINTS_0` / `WEIGHTS_0`" (Specification.adoc:1700).
  - **Decided:** `channel` n reads the geometry's `uv<n>`, `uv` at 0, as TSL's `uv( index )` does
    (`src/nodes/accessors/UV.js`, `attribute( 'uv' + ( index > 0 ? index : '' ), 'vec2' )`). The library sets no limit
    of its own. Each set is a vertex buffer of its own, bound only where a material reads it. The device's buffer limit
    is the one bound, 8 by WebGPU's defaults, which the renderer asks for, a mesh binding at most 4 before this step.
    A material's program is keyed on its textures' channels, as r187's `getMaterialCacheKey` keys it (`valueKey +=
    value.channel;`, `src/renderers/common/RenderObject.js:850`), so a channel changed after a draw compiles it again.
    r187 compares that key only once the material's version moved, `if ( renderObject.version !== material.version ||
    … ) { if ( renderObject.initialCacheKey !== renderObject.getCacheKey() ) {`
    (`src/renderers/common/RenderObjects.js:156-158`), so a program there sets `material.needsUpdate` after changing a
    channel. Here the channel moving is enough, as a
    texture's other settings are already noticed for its material's group. Found while building, after the owner's
    answer, and reported.
  - **Following from it:** the glTF loader names every `TEXCOORD_n` as `uv<n>`. r187's `ATTRIBUTES` names `TEXCOORD_0`
    to `TEXCOORD_3` as `uv` to `uv3` and lowercases a later set, `texcoord_4`, a name its own `uv( 4 )` never reads,
    so r187 draws a map of that set at zeros. This is a departure from r187's names, made so that any set is drawn.
  - What the peers do, each read at source:
    - three.js r187 keeps the channel on the texture, `this.channel = 0;`, documented as "0 for uv, 1 for uv1, 2 for uv2
      and 3 for uv3" (`src/textures/Texture.js:114-118`). A texture node reads `uv( this.value.channel )` when it is
      given no coordinate (`TextureNode.getDefaultUV`, `src/nodes/accessors/TextureNode.js:319`). The loader clones a
      map's texture for a `texCoord` above 0 and sets it, with no clamp
      (`examples/jsm/loaders/GLTFLoader.js:3529-3532`).
    - Bevy `e715d2d` keeps one `UvChannel` per map on its material, `Uv0` or `Uv1`. A higher set warns and is drawn on
      set 0: "Only 2 UV Channels are supported, but {material_name} ({material_index}) has the TEXCOORD attribute {}
      on texture kind {texture_kind}, which will fallback to 0."
      (`crates/bevy_gltf/src/loader/gltf_ext/material.rs:55-74`).
    - Filament `e617d5e` keeps each map's set in its `MaterialKey`. It maps glTF sets 0 to 7 onto two shader sets,
      `enum UvSet : uint8_t { UNUSED, UV0, UV1 };` and `constexpr int UvMapSize = 8;`
      (`libs/gltfio/include/gltfio/MaterialProvider.h:137-139`). A map of a third distinct set in one material is
      dropped, `MAX_INDEX = 2` (`libs/gltfio/src/MaterialProvider.cpp:36-57`), and a set of 8 or more is an error.
    - Godot gives a material one primary set and lets its occlusion and emission alone read UV2 (`1d0a6fe`,
      `doc/classes/BaseMaterial3D.xml:743-746`, `FLAG_AO_ON_UV2` and `FLAG_EMISSION_ON_UV2`). Its glTF importer warns
      where the maps disagree: "Godot does not support this, it only supports up to two UV maps. Using occlusion
      texture's UV map only and ignoring emission texture's UV map." (`a4be629`, `modules/gltf/gltf_document.cpp:3222`).
    - glTFast `fdb5805` reads a map's set as 0 or 1 (`Runtime/Scripts/Material/MaterialGenerator.cs:450`, `texCoord <
      2f`). A higher set logs "UV set index {0} is not supported in current render pipeline" and stays on UV0. Its
      meshes import eight sets, "Only eight UV sets will get imported"
      (`Runtime/Scripts/Logging/LogMessages.cs:347-348`).
  - **Rejected:** sets 0 to 3, r187's documented range and its loader's four names, which refuses a set its own `uv(
    index )` reads; and sets 0 and 1, as Bevy, Filament, Godot and glTFast, which draws every model in the corpus but
    sets a limit no device needs.
- **2026-12-25, built: a texture's `channel`, each map sampled at its own, any texture coordinate set, and glTF's maps
  on any `texCoord` drawn** (kama-graphics `6546948`; the entry above). Each part was read in three.js r187 at
  source:
  - **the texture:** `channel()`/`channelMut()`, 0 by default, as r187's `Texture.channel`, a change moving its
    `version()`. Each library map is sampled at its own texture's channel, r187's `TextureNode.getDefaultUV()`, `return
    uv( this.value.channel );`. A program's own `texture(name:, at:)` samples where `at` says;
  - **TSL's `uv(index:)`,** where `uv()` was: kama has no default parameter values, so the first set is written
    `uv(index: 0)`. kyoten's code calls neither;
  - **the layout:** `VertexLayout` holds a geometry's sets, `uv` and each `uv<n>` of two values a vertex, in the order
    of their numbers. A `uv0`, or a number written with a leading zero, is no set, as TSL's `uv( 0 )` reads `uv`. It is
    a resource holding its sets where it was three bools, compared with `sameAs`, and each renderer numbers the layouts
    it meets for its kept draws. Each set is a vertex buffer of its own, bound only where a pipeline reads it, at the
    next location from 3 in the order of their numbers, so a material reading `uv1` and `uv5` takes them at 3 and 4.
    Settled building it, and reported;
  - **the compile's key:** a material's compiled forms, and each record's kept entry, are keyed on a number beside its
    graph that moves when one of its textures' channels does. Its textures are read again once its version moved, so a
    map set since its last draw is compiled from at that draw, not again at the next. A texture added or taken away
    moves the graph and not this number, so one added without moving it is still reported as the misuse it is. Where
    r187 reads its key, the entry above says. Settled building it, and reported;
  - **the bound:** none of the library's. A program's own material reading eight sets, nine vertex buffers with its
    position, is refused by the device and reported, in `@kama/gpu`'s words on every leg, since wgpu-native leaves the
    slots uncounted: "the render pipeline 'a mesh' has 9 vertex buffer slots, past the device's maxVertexBuffers of 8
    (a device asks for more in DeviceOptions.limits, up to its adapter's): WebGPU refuses it". No library material
    reaches it: its five maps on five sets, with its position, normal and colour, take eight;
  - **the loader:** a map's `texCoord` is its texture's channel, as r187's `assignTexture` sets it
    (`examples/jsm/loaders/GLTFLoader.js:3529-3532`). One image and sampler on two sets is two `Texture`s over one
    `TextureSource`, uploaded once, as r187 clones one for a set past 0. A `texCoord` no `uint32` holds, below 0 or past
    it, stays in `notDrawn()`. Each `TEXCOORD_n` is named `uv<n>`, as the entry above decides.

  **The drawn cases:** a texture of a red texel and a blue, sampled nearest, over a quad whose `uv` reads the red and
  whose `uv1` the blue. A map of channel 0 draws the red and one of channel 1 the blue, and that one set to channel 0
  after a render draws the red at the next. A map of channel 6 over a quad with `uv6` alone draws the blue. A map
  replaced after a render by one on a set the quad lacks draws the texel at zeros and is reported once, and not again
  at the next render. A map on set 1 beside an occlusion map on set 0 binds both sets in one draw.

  **Settled building it, and reported:** FEATURES.md's Texture maps row names the channel and glTF's `texCoord`. The
  cube's web code is 223,539 B, 2,825 B more, its record raised with the reason. Traced by function against
  `c33355c`, that is 8,647 B of code before brotli: the layout scanning each attribute's name for a set, a buffer for
  each set, the channels' number each draw, and the renderer numbering its layouts. Of the eight sample models that
  read set 1, MorphStressTest's occlusion map and MultiUVTest's emissive map now leave `notDrawn()`.
  ChairDamaskPurplegold's maps stay listed as JPEGs, SheenChair, SheenWoodLeatherSofa and TextureTransformMultiTest are
  refused, since they require `KHR_texture_transform`, and ChronographWatch and CarConcept are not fetched on this
  machine.
  - **The counts,** on kama-graphics' pin 0.9.1126:
    - the refactor of `VertexLayout` alone, 1,688 cases natively, as before it;
    - ten cases red first on a stub, `channel` on `Texture` and nothing reading it;
    - 1,712 cases natively in debug, none failed (1,688 before), on the 4090 and on lavapipe;
    - Chrome for Testing ran 1,782 cases in debug and in release, its 23 goldens matched on SwiftShader, and Firefox 160
      ran 1,757 in each, none failed;
    - the 92 corpus models gave 192 files, 60 DEPARTS and 132 SAME, line for line as at `c33355c`;
    - kyoten's engine and its tests check OK against the tree, 190 units and 219.
  - **Proved by mutation:** 59, 58 caught and one shown equivalent: a kept draw that does not keep its channels' number,
    which costs a search a draw and finds the same form and the same entry by its WGSL, as the stand-in's entry not kept
    through a render does. It went unnoticed again on the final tests. Three survived their first run, and each was
    caught once its case was sharpened: the set's name taking a leading zero (`uv05`), and taking any second letter
    (`uw2`), and the emissive map read at set 0 (the case put every map on a set of its own past 0). The replaced map's
    case was red first without the textures read again at a version's move, which showed that read is needed to draw
    right: a material's first draw holds no texture yet, so without it a channel moved later goes unseen.
- **2026-12-25, the owner: kama-graphics' own pin moves to 0.9.1232, kyoten's, first, as a commit of its own**
  ("0.9.1232, first (Recommended)"; asked as the Linux box's session began, `@kama/gpu` 0.1.1 published that day). The
  package's pin waited at 0.9.1126, since 0.9.1156 and later refuse the `@kama/gpu` 0.1.0 its tests installed (the
  entry of 2026-12-24, question 44, item 3). A package's `"kama"` minimum above kyoten's pin would leave kyoten unable to
  take it until kyoten's own bump, and kyoten's engine already checked clean against the package on 0.9.1232. Moved
  first, so `KHR_texture_transform`'s cases are written on the compiler kyoten builds them with. **Rejected:** the move
  after `KHR_texture_transform`, its cases written on a compiler about to be left; and 0.9.1332, kama's `dev` that day,
  its minimum above kyoten's pin, and the KR-532 arc's rules past 0.9.1232 (33 of `nodes.kama`'s operators) before it.
- **2026-12-25, the owner: a texture's transform is on the texture, as three.js, and every library map is drawn through
  it always** ("Always, as three.js (Recommended)"; asked as GFX-2's second part reached `KHR_texture_transform`, the
  texture path's next after a map's `channel`). glTF gives a transform for each map, `offset`, `rotation`, `scale` and
  a `texCoord`, so where it lives follows from the texture path's first question (the entry of 2026-12-22: a texture's
  settings are on the texture, under three.js' names): `offset`, `repeat`, `center`, `rotation`, `matrixAutoUpdate` and
  `matrix`, r187's `Texture` (`src/textures/Texture.js:193-240`), its matrix r187's `Matrix3.setUvTransform`. The
  question was when the matrix is applied: to every map, at the identity too, or only in a material that has a
  transform, compiled in where it does.
  - **Decided:** always, as r187: a library map's `TextureNode`, given no coordinate of the program's, multiplies its
    `uv` by its texture's matrix (`src/nodes/accessors/TextureNode.js:190`, `this.setUpdateMatrix( uvNode === null );`,
    and `:480-482`, `uvNode = this.getTransformedUV( uvNode );`). Each map costs a `mat3x3f` in its material's settings,
    48 bytes, and a multiply a sample, and a transform that starts to move compiles nothing again: a scrolling texture,
    or one `KHR_animation_pointer` animates. A multiply by the identity is exact, so every frame drawn before it is
    drawn the same.
  - What the peers do, each read at source:
    - three.js r187 keeps the transform on each texture and applies it always, as above. Its uniform is one for the
      texture (`_getMatrixUniform`, `TextureNode.js:368-384`), updated as each object is drawn, `if (
      texture.matrixAutoUpdate === true ) texture.updateMatrix();`.
    - Filament `e617d5e` keeps a matrix for each map, `baseColorUvMatrix` and the others, and multiplies it in only
      where the material's key says some map has one: `bool hasTextureTransforms = sgConfig.diffuse_texture.has_transform
      || …` (`libs/gltfio/src/AssetLoader.cpp:1621`), then `if (config.hasTextureTransforms) { shader += "baseColorUV =
      (vec3(baseColorUV, 1.0) * materialParams.baseColorUvMatrix).xy;\n"; }`
      (`libs/gltfio/src/JitShaderProvider.cpp:161-163`).
    - glTFast `fdb5805` keeps a scale and translation for each map, `baseColorTexture_ST`, and a rotation beside it,
      and compiles them in only behind a keyword, `if (hasTransform) { material.EnableKeyword(TextureTransformKeyword);`
      (`Runtime/Scripts/Material/MaterialGenerator.cs:386-470`, `"_TEXTURE_TRANSFORM"`).
    - Bevy `f9a0441` keeps one transform for a material, `pub uv_transform: Affine2` ("The transform applied to the UVs
      corresponding to `ATTRIBUTE_UV_0` on the mesh before sampling", `crates/bevy_pbr/src/pbr_material.rs:805-806`),
      applies it always, `var uv = (uv_transform * vec3(in.uv, 1.0)).xy;`
      (`crates/bevy_pbr/src/render/pbr_fragment.wesl:131`), and takes it from the base color map alone: "Only texture
      transforms on base color textures are supported, but {material_name} … has a texture transform on
      {texture_name} …, which will be ignored." (`crates/bevy_gltf/src/loader/gltf_ext/material.rs:153-155`).
    - Godot `1d0a6fe` keeps one scale and offset for a material's first set and applies it always, `UV = UV *
      uv1_scale.xy + uv1_offset.xy;` (`scene/resources/material.cpp:1224`); its glTF importer takes the base color
      map's offset and scale and no rotation (`modules/gltf/gltf_document.cpp`, `_set_texture_transform_uv1`).
  - **Rejected:** a transform compiled in only where a material has one, as Filament and glTFast, which costs a
    material nothing while it has none, and compiles each material sampling a texture again the first time its
    transform leaves the identity, a hitch where an animation starts, two programs a material. One transform for a
    material, as Bevy and Godot, cannot draw a file whose maps are transformed apart, as TextureTransformMultiTest's
    are.
- **2026-12-25, built: kama-graphics' pin at 0.9.1232, with `@kama/gpu` 0.1.1** (kama-graphics `443bb92`; the owner's
  entry above). Every manifest's `"kama"` minimum is `>=0.9.1232` and names `@kama/gpu` `^0.1.1`, and each lock moved
  that package alone.
  - **What 0.9.1232 asked of it:**
    - The library: `GLTF.scenes()` and `materials()` give their lists by value, as `cameras()` does, since a handle
      copied out of a `const` place is read-only (KR-531, 0.9.1156), so the `const ref` lists they gave let a program
      change nothing it reached (the built entry of step 1d's third part, probed 2026-12-16). `meshes()` keeps its
      `const ref` list, a `GLTFMesh` being a resource that is not copied, whose primitives give writable handles. The
      loader's `copied`, KY-85's workaround, is gone, 0.9.1157 having fixed it.
    - The tests program's 20 refusals: the helpers handing back a loaded file's handles take `ref GLTF`, and a few
      reads are `const` locals. One is kama's: 0.9.1232 refuses a named `Shared` of a contract stored with `give`
      through a `ref` method's place, as a give out of a field. 0.9.1126 and kama's `dev` at 0.9.1332 store it, so it is
      fixed upstream, not on the pin, filed as KAMA_GAPS KY-97 and worked around in the tests' `setStandIn`.
  - **Measured on 0.9.1232:**
    - natively in debug, 1,712 cases, none failed, on the 4090 and on lavapipe;
    - Chrome for Testing ran 1,782 in debug and in release, its 23 goldens matched on SwiftShader, and Firefox 160 ran
      1,757 in each, none failed;
    - the other 92 sample models as at `6546948`, 192 files, 60 DEPARTS and 132 SAME, `results92.txt` byte for byte;
    - kyoten's engine and its tests check OK against the tree, 190 units and 219.
  - **The cube's web code** is 225,630 B, 2,091 B more, all wasm, the JS the same, its record raised with the reason.
    `6546948`'s sources with gpu 0.1.1 measure 223,517 B on 0.9.1126 and 225,630 B on 0.9.1232, so the compiler is all
    of it. By function: clang inlines kama's code differently, most into `Cube.render` (98,778 B to 106,113 B raw), and
    0.9.1156's access checks of a `const` place add `kama_access_scan`'s 263 B and `kama_panic_own`.
- **2026-12-25, built: a material whose settings grow after a render draws them at the next** (kama-graphics `86f922f`;
  found reaching `KHR_texture_transform`, whose matrices grow a material's settings with each map). A material's
  settings' buffer was made at their first size and written again in place, so a `MeshStandardMaterial` drawn with no
  `aoMap` and given one after a render, its `aoMapIntensity` taking its settings from 48 bytes to 64, drew unoccluded
  at the next. A buffer of their size is made in its place where they grew or shrank, and its group with it. The case
  was red first: a white material under an ambient light of 2, its `aoMap` set after the render, draws at the next
  what the same material draws under that light times its occlusion, and the renderer reports nothing. 1,715 cases ran
  natively in debug, none failed, on the 4090 and on lavapipe. The cube's web code is 226,111 B, 481 B more, its
  record raised with the reason: `settingsBuffer`, new, 230 B before brotli, and `Renderer.materialGroup` 52 B more,
  against `443bb92` function by function.

  **Proved by mutation** (the Linux box's fourth session of 2026-12-25): 13 mutations of the settings' buffer made
  again, each run on the case it proves, 8 caught at once. Two misses were sharpened (kama-graphics `88f1d50`, tests
  alone): a program's own material that binds no texture, its settings grown from 16 bytes to 32 after a render, draws
  both colours at the next, where every case before had a texture, whose change made the group again anyway; then
  `remade` never set and the group not made again for its new buffer were each caught. Three are not caught, since
  each changes only the work a render does, never what it draws or reports: a buffer made again at every render, one
  made again only where the settings grew (a larger buffer left bound where they shrink), and the version not
  recorded, which writes the same bytes again. three.js r187 counts the active uniform buffers and their bytes in
  `info.memory` (`src/renderers/common/Info.js:113-114`, `:377-403`), which `RenderInfo` does not, and which would
  catch the second; whether it gains them is the owner's.
- **2026-12-25, built: a texture's transform, every library map drawn through it, and glTF's `KHR_texture_transform`
  read** (kama-graphics `b85c8b2`; the owner's entry above). Each part was read in three.js r187 at source:
  - **the texture:** `offset()`, `repeat()`, `center()` and `rotation()`, `matrixAutoUpdate()` and `matrix()`, each with
    its `…Mut()`, under r187's names and defaults (`src/textures/Texture.js:193-240`), each change moving its
    `version()`, and `updateMatrix()`, r187's `Matrix3.setUvTransform`;
  - **the shader:** each library map is sampled at its channel's coordinates times its texture's matrix, as r187's
    `getTransformedUV`, `return this._getMatrixUniform().mul( vec3( uvNode, 1 ) ).xy;` (`TextureNode.js:341-344`), a
    `mat3x3f` named `<map>Transform` in the material's settings just before the map, 48 bytes, each column padded as
    WGSL lays it out. `MaterialSettings.addMat3`, `NodeBuilder.uniformMat3` and `Vec3Node.xy()` are new. A program's
    own `texture(name:, at:)` samples at `at` alone, as r187's `setUpdateMatrix( uvNode === null )` (`:190`);
  - **the renderer:** a material's settings are read and written again whenever its group is not current, a texture
    having changed too, not only when its version moved, so a transform moved after a render draws at the next;
  - **the loader:** `KHR_texture_transform` is read where `extensionsUsed` lists it, as r187's `assignTexture` asks
    (`examples/jsm/loaders/GLTFLoader.js:3521-3560`), and set on the map's texture as its `extendTexture`
    (`:2091-2150`): `offset`, `scale` as `repeat`, `rotation`, and with a rotation glTF's T * R * S as the matrix,
    `matrixAutoUpdate` off; its `texCoord` the channel in place of the map's. A file that requires it is read. Each
    `Texture` the loader makes is one image, sampler, colour space, set and transform, so a transform that changes
    nothing keeps the map's, as r187's #21819 return keeps it, and another transform of one image is a `Texture` over
    its source, the departure already recorded where r187 clones a texture for each map. A transform the file does not
    list is read for nothing, as r187 reads none.

  **The drawn cases,** each compared with another draw, since a texture's first golden waits for the owner's answer on
  WARP: an offset of (0.5, 0) on `Repeat` moves the quarters of a four-texel texture; a repeat of (2, 2) draws byte for
  byte the quad whose UVs are scaled by 2; a rotation of 90 degrees about the centre on `ClampToEdge` turns the
  quarters; a matrix set by hand with `matrixAutoUpdate` off draws as its offset; and the identity, its offset moved
  after a render, draws moved at the next with nothing reported.

  **Settled building it, and reported:**
  - **`matrix()` is not written back by a render.** r187's renderer calls `texture.updateMatrix()` as each object is
    drawn, so its `matrix` follows the four fields. Here a render computes the matrix it draws from them, and
    `matrix()` holds what `updateMatrix()` or `matrixMut()` last wrote: `updateMatrix()` moves the texture's version,
    as every change does, so a render writing it would make every textured material's group again every frame.
  - **A malformed listed transform leaves its map undrawn,** an `offset` or `scale` not of two numbers, which
    `issues()` names by the validator's rules as before (the entry of 2026-12-22, "Name it now"), or a number past
    float32's range. The map stays in `notDrawn()` and the file is read. cgltf `85cd623` refuses such a file whole:
    its transform's `offset` and `scale` go through `cgltf_parse_json_float_array(…, 2)`, which returns
    `CGLTF_ERROR_JSON` where `tokens[i].size != size` (`cgltf.h:2844-2846`, `:3822`, `:3832`). r187 reads the array unchecked,
    `texture.offset.fromArray( transform.offset );` (`GLTFLoader.js:2113`), whose `this.y = array[ offset + 1 ];`
    (`src/math/Vector2.js:786`) is `undefined` for one number. A refusal here would break the three issue cases that
    hold the 2026-12-22 decision.
  - **The web's stack, found by Chrome for Testing's debug leg.** Each map held its transform's numbers inline, and the
    debug web build's three material readers' frames grew 21 KB, overflowing the 256 KiB stack under the tests, where
    natively the stack is 8 MiB. Each map now holds them behind one `Owned` pointer, and the readers' frames are 17.4 KB
    smaller than before: `GltfMaterialExtensionsJson.deserialize` 27,776 B to 20,976 B, `GltfMaterialJson`'s 24,896 B
    to 18,736 B and the list's 17,072 B to 12,672 B, read from each function's prologue. The new loader cases are a
    function of their own, so their frame and the texture cases' are never on the stack together. KY-22 is why nothing
    caught it sooner.
  - **The corpus:** GlamVelvetSofa, SheenChair, SheenCloth and TextureTransformMultiTest are read where they were
    refused. ClearCoatCarPaint and SheenWoodLeatherSofa are refused at their next required extension, and
    ScatterStrengthThin-Walled is read, departing at `IMAGE_FEATURES_UNSUPPORTED` as the other Scatter models do (the
    entry of 2026-12-21). What each of these leaves in `notDrawn()` is another row's: clearcoat, sheen, specular,
    transmission, normal maps, and two JPEGs. TextureTransformTest's nine maps are drawn, and it is vendored in the
    tests (CC0-1.0, by Microsoft).
  - **The counts,** on 0.9.1232:
    - 3, then 6, then 5 cases red first on stubs, the texture's API, the mat3 setting and the loader;
    - 1,734 cases natively in debug, none failed (1,715 before), on the 4090 and on lavapipe;
    - Chrome for Testing ran 1,804 cases in debug and in release, its 23 goldens matched on SwiftShader, and Firefox 160
      ran 1,779 in each, none failed;
    - the 92 corpus models gave 192 files, 139 SAME and 53 DEPARTS, where they gave 132 and 60;
    - kyoten's engine and its tests check OK against the tree, 190 units and 219;
    - CI on `b85c8b2` green on Linux, Windows and macOS (run 51871335584).
  - **Proved by mutation** (the Linux box's fourth session of 2026-12-25): 145 mutations of the texture, the shader's
    matrix setting, the renderer and the loader, each run on the case it proves, 136 caught at once. The nine misses
    were sharpened (kama-graphics `88f1d50`, tests alone, 1,738 cases natively in debug, none failed): a matrix about a
    centre of (0.25, 0.75), offset (0.5, 0.25), repeat (2, 3) and 30 degrees held to r187's `setUvTransform`, where
    about (0.5, 0.5) the centre's x for its y, or s for c in one term, gave the same matrix (five); an unlisted
    transform giving a `texCoord` of 1, drawn at the map's own set (one); a listed transform whose first offset number
    is past float32's range (one); and two maps of one image whose transforms differ by scale alone, and an offset of
    [-0, 0], each a `Texture` of its own (two). Each was then caught: 145 of 145.
  - **The cube's web code** is 226,474 B, 363 B more, its record raised with the reason. By function against
    `86f922f`: `MeshStandardMaterial.settings` 2,262 B more before brotli, writing each map's matrix with its cos and
    sin inlined, `declared` 1,193 B more, `mapUv` 903 B and `Vec3Node.xy` 407 B, new, and `scaled` 109 B more, where
    `uv` is inlined (314 B), `shade` is 274 B less and `materialGroup` 200 B less; the data section 176 B more.
- **2026-12-25, the owner: JPEG's three questions, as `@kama/image`'s IMG-4 started** (its decision 9; the entry of
  2026-12-22 on JPEG decided the decoder itself). Each peer was read at source: libjpeg-turbo `a09e168` and its tags
  3.1.0 (`20ade4d`), 3.1.4.1 and 3.2.2 (`1c00544`); Chromium `2f30725` (`jpeg_image_decoder.cc`) and its
  libjpeg_turbo `de14267`; Firefox `5915073` (`image/decoders/nsJPEGDecoder.cpp`, `media/libjpeg/`); Godot `1d0a6fe`
  (`modules/jpg/`); Bevy `e715d2d` (`bevy_image`, `bevy_asset`); three.js r187's `GLTFLoader` and `ImageBitmapLoader`;
  and glTF 2.0 at KhronosGroup/glTF `748284c`. The models' JPEGs were read too: the frame header of each of
  glTF-Sample-Assets' 298 JPEG textures, and every marker of the 315 distinct JPEGs of the sample models on disk.
  - **What the decoder reads: glTF's JPEGs now, the browsers' rest later** ("glTF's set now, rest later
    (Recommended)"). glTF allows SOF0, SOF1 and SOF2 alone, 8 bits, one component or three in YCbCr, and no DNL
    (`Specification.adoc`, § JPEG Support), and every one of the 298 is such a file: 158 baseline, 140 progressive, 277
    of three components and 21 grey, sampled 4:4:4 or 4:2:0, the largest MosquitoInAmber0.jpg at 4096 by 4096. Both
    browsers decode through libjpeg-turbo's 8-bit API, Chromium's 3.1.0 and Firefox's 3.1.4.1, each with arithmetic
    decoding compiled out (`D_ARITH_CODING_SUPPORTED` undefined in each `jconfig.h`), and that API refuses a lossy file
    of another precision than 8 (`jdapistd.c:344-345`), so neither draws an arithmetic or a 12-bit file. Both convert
    CMYK and YCCK (Chromium's `jpeg_image_decoder.cc:402-406`, Firefox's `nsJPEGDecoder.cpp:304-307`), and both build
    the lossless process (Chromium's `BUILD.gn` lists `src/jdlossls.c`, Firefox's `src/wrapper/moz.build` its
    `jdlossls-8.c`), which the 8-bit API reads at 2 to 8 bits (`jdapistd.c:334-341`). **Decided:** this row reads
    SOF0, SOF1 and SOF2 at 8 bits, of one component or three; CMYK, YCCK and lossless at 2 to 8 bits are
    `@kama/image`'s IMG-15, so the native leg reaches what the web draws; arithmetic coding and 12 bits are refused on
    every leg, as both browsers refuse them. Godot refuses a precision past 8 too (`image_loader_libjpeg_turbo.cpp:56`).
  - **A damaged file is refused, as a PNG is** ("Refuse, as PNG (Recommended)"; `@kama/image`'s decision 2).
    libjpeg-turbo warns on a bad Huffman code, a scan's data cut short and junk before a marker, and reads on
    (`jdhuff.c:368`, `:466`, `jdmarker.c:926`). Chromium counts those "Corrupt JPEG" warnings only to stop showing a
    progressive file's passes (`jpeg_image_decoder.cc:614-616`, `:787-803`), Firefox draws what libjpeg-turbo gives,
    and Godot keeps the image of any error that is not fatal, printing a warning (`image_loader_libjpeg_turbo.cpp:81-88`).
    None of the 315 draws a warning from libjpeg-turbo 3.1.4.1's `djpeg`. **Decided:** natively a damaged file is
    refused, naming what failed and at which byte, as a PNG is; `partial: true` gives libjpeg-turbo's picture of a file
    that ends early, byte for byte. The web draws a damaged scan, since the browser's decode cannot be told to refuse
    it: the two legs differ on damaged files alone. **Rejected:** libjpeg-turbo's picture by default, which would port
    its recovery exactly (its resync at a restart marker, its filling after a premature marker) and depart from
    decision 2 for JPEG.
  - **A decode is one request on every leg** ("One request, every leg (Recommended)"; `@kama/image`'s decision 5's
    request, checked once a frame). A program asks for a decode and checks it once a frame; natively the request is
    answered at its first check, and on the web by the browser a frame or more later. Bevy's asset loaders are
    asynchronous on every platform (`AssetLoader::load` returns a `ConditionalSendFuture`, `bevy_asset/src/loader.rs:43-48`),
    three.js r187 waits on `createImageBitmap`'s promise through `ImageBitmapLoader`, and Godot decodes synchronously
    everywhere (`modules/jpg/config.py`'s `can_build` true on every platform, its web build included). The native
    decoder is built first, behind the request; until the browser's path is, a JPEG map on the web stays undrawn, in
    `@kama/graphics`' `notDrawn()` as now, and the glTF loader taking a map whose image arrives after the load is
    GFX-2's, asked when it starts. **Rejected:** a decode that returns at once natively beside a request on the web, two
    paths for every program on both legs; kama's decoder on the web too, which reverses decision 5 for JPEG.
  - **Settled with them, as decided already:** an ICC profile and Exif data are kept as their bytes and never applied
    (`@kama/image`'s decision 1), as glTF requires ("If present, they MUST be ignored", and Exif "SHOULD be ignored");
    36 of the 315 carry a profile and 18 an Exif orientation, each 1, upright. three.js r187 departs here: its
    `GLTFLoader` hands images to `ImageBitmapLoader` with `{ premultiplyAlpha: 'none' }` alone
    (`ImageBitmapLoader.js:73`), so the browser's default `colorSpaceConversion` and `imageOrientation` apply; the web
    path asks the browser for the bytes as they are, each option checked in the pinned browsers when it is built. The
    tests are held to libjpeg-turbo 3.2.2 built without SIMD: 3.1.0, 3.1.4.1 and 3.2.2 gave the same bytes on each of
    319 files (the 315 and libjpeg-turbo's own test images, `-dct int`), and libjpeg-turbo's own tests expect the
    integer path's output alike with SIMD and without, only the floating-point DCT's differing (`CMakeLists.txt:1080-1083`).
    `DecodeLimits`' 512 MiB in all is not raised: a 4096 by 4096 JPEG is 64 MiB of RGBA.
- **2026-12-25, built: `@kama/image`'s JPEG decoder natively, IMG-4's steps 1 to 6** (kama-image `50ad99c`,
  `542b6ce`, `7c977da`, `1fac869`, `17cb86f`, `acf6b54` and `2f3b3ce`; the owner's entry above). Each step was written test-first
  and is held byte for byte to libjpeg-turbo 3.2.2 built without SIMD, its answers written by `tools/reference/jpeg.sh`
  and committed:
  - **the reference:** 47 fixtures, made by cjpeg from eight crafted images, some on scan scripts of their own
    (`tools/reference/scans/`), or derived from them by `derive-jpeg.mjs`: the standard's tables, the colour model's
    markers, fill bytes before restart markers, and a DQT between scans. libjpeg-turbo decodes each with no warning;
  - **the request:** `image::DecodeRequest`, polled as `@kama/gpu`'s requests are, `Ready` once and `Failed` with a new
    kind, `Taken`, after it. On the web it is refused as `Unsupported` until step 9, and the native decoder adds nothing
    to a web build;
  - **the decoder:** grey and three components, the colour model as `default_decompress_parms` guesses it, chroma at
    any whole factor upsampled as `jinit_upsampler` chooses, restart intervals, and sequential files of several scans
    and progressive files, with block smoothing. Each part ports a libjpeg-turbo function, named in the code;
  - **settled building it** (`AGENTS.image.md` § Decided, 9): the IDCT's arithmetic is a 64-bit host's; the standard
    Huffman tables are a sequential file's alone, as libjpeg-turbo installs none for a progressive one; within one
    scan's setup a table libjpeg-turbo refuses is refused before a warning it reads past; and block smoothing's quirk
    in an image's last iMCU row is kept. What libjpeg-turbo warns of and reads past is refused, as decided above, and
    step 7 holds each refusal with a fixture;
  - **the counts:** 2,956 cases natively in debug and release and on wasm under node in debug at step 6, none failed,
    and 2,964 natively in debug once its cases were sharpened. Each step was red first, its fixtures refused before
    it. Step 5's three mutations and step 6's two of the quantization latch were each caught, one once a fixture was
    added.
  - **Proved by mutation** (`.scratch/img-tools/muts-jpeg6.py`): 58 mutations of step 6's progressive passes, block
    smoothing and scan loop, 51 caught at once. Two fixtures on scan scripts of their own caught three more
    (`2f3b3ce`): luma's AC01 sent whole beside AC coefficients at Al 2, and a 64 by 48 file whose bands stay at Al 4
    and 3. Four are not caught, each recorded. `smoothing_ok` taking the coefficients past the first 9 is equivalent,
    since smoothing with all 9 known estimates nothing. The standard tables in a progressive file, an end-of-band run
    kept past a restart, and a correction bit applied where it is already set each differ only on a file cjpeg never
    writes, and step 7 holds them.
- **2026-12-26, the owner: under GFX-2's switch, a material holds no map and the loader names each** ("No map, loader
  names it (Recommended)"; asked as the switch started, the Linux box's, relayed from content-delivery-tool.md
  § Decided, 2026-12-25, question 47, (B), which left to GFX-2 how its maps are named under it). The question was
  what a material's map slot holds when the loader decodes no image: nothing, its maps named in the loader's own
  notices, or a texture with no image.
  - **Decided:** `GLTFLoader.loadTextures()`, true by default, beside `loadCameras()` and `loadLights()`. Off, no image
    is decoded and no `Texture` made, so no material holds a map, and `notDrawn()` names each map the library would
    have drawn at its pointer, saying its image was not decoded. The images' headers are still read and the file is
    checked alike.
  - **Why:** each peer read at source leaves the slot empty under its switch, and none keeps a texture with no image:

    | Peer | What a material's map holds under its switch |
    |---|---|
    | Godot `49759c5` | `HANDLE_BINARY_IMAGE_MODE_DISCARD_TEXTURES` stores an empty texture in the image's place, `p_state->images.push_back(Ref<Texture2D>());` (`modules/gltf/gltf_document.cpp:2200-2201`), which `_get_texture` hands the material (`:3079`), after decoding it |
    | Bevy `f9a0441` | `load_materials` empty makes no material: "If empty, the gltf materials will be skipped." (`crates/bevy_gltf/src/loader/mod.rs:249-252`, `:741-746`), its textures still decoded |
    | Babylon.js | `skipMaterials` makes no material and no texture (`glTFLoader.pure.ts:1196`, question 47's survey) |
    | three.js r187 | no switch; a texture that fails to load is logged, `console.error( 'THREE.GLTFLoader: Couldn\'t load texture', sourceURI )`, and its map is left unassigned, `if ( ! texture ) return null;` (`examples/jsm/loaders/GLTFLoader.js:3501`, `:3527`) |
  - **Rejected:** (B) a texture with no image, the material keeping each map, its sampler, colour space, channel and
    transform, its source holding no pixels. kyoten's reader would stay as it is, but the renderer would have to draw
    a texture with no pixels, skipping it or standing one in, through upload and mipmaps, which no peer does.
  - **What it changes:** in `@kama/graphics`, the switch, built next; in kyoten, at the bump that takes it,
    `ModelReader` turns it off, and its `mapsDropped`, which names each map a material holds, then names nothing,
    so it goes and its cases expect the library's lines.
- **2026-12-26, built: GFX-2's switch, `GLTFLoader.loadTextures()`** (kama-graphics `90cba3f`, on GFX-24's `bd164cd`;
  the owner's entry above).
  - **The loader:** `loadTextures()` and `loadTexturesMut()`, true by default. Off, `textureMaps` is not run, so no
    image is decoded and no `Texture` is made. The parser's new `loadableMaps` says, with no image decoded, which maps
    `textureMaps` would have made: each map `drawable()` holds whose texture's image is a PNG, as `imageIssues` read
    its type. `notDrawnOf` names those as before, at their pointers.
  - **`GLTFNotDrawn.reason()`, a `GLTFUndrawnReason`, `NotYet` or `NotLoaded`.** A `NotLoaded` map's `message()` is
    "glTF: <pointer>, <what>, is read but not drawn, its image not decoded (GLTFLoader.loadTextures() is off)", and
    its `feature()` is still `texture-maps`.
  - **Settled building it, and reported:** a map the library does not draw, a normal map, a JPEG's, one of no format,
    one through a transform the renderer cannot draw and one of a texture with no source, stays `NotYet` with the
    switch off, since turning it on would not draw it either. Only a map the loader would have made says its image
    was not decoded. A PNG that does not decode is `NotLoaded` too, since no decode finds it.
  - **The file is checked alike:** the images' headers are read, and every issue is the one the switch on gives, but
    the decode's `IMAGE_DATA_INVALID`.
  - **Tested:** 1,748 cases natively in debug on kama 0.9.1232, none failed, on the RTX 4090 and on lavapipe, six of
    them new, on one GLB:
    - its four images are a PNG, a JPEG, a PNG that does not decode and bytes of no format, beside one declared
      `image/webp`;
    - its materials are a lit one of every map, an unlit one, one for each other image, one through a one-number
      transform offset, one of a texture with no source, and two that give each pair of the four slots a PNG and a
      JPEG.

    The cases: the default and `loadTexturesMut`; with it on, each map held and the rest `NotYet`; off, no material
    holding a map; each map listed with its reason; a `NotLoaded` line and a `NotYet` line in words; and off, no
    `IMAGE_DATA_INVALID` and every other issue as with it on, `IMAGE_UNRECOGNIZED_FORMAT` and
    `TEXTURE_INVALID_IMAGE_MIME_TYPE` among them. On a stub whose switch and reason did nothing, 4 of the 6 failed.
  - **Measured:** the cube's web code is 226,474 B, as its record says, since the cube reads no glTF. The other 92
    sample models give 139 SAME and 53 DEPARTS, line for line as at `b85c8b2`. kyoten's engine and its tests check OK
    against the tree, 190 units and 219.
  - **Proved by mutation:** 25 were run, and 21 were caught at once. The other four were caught once the fixture was
    sharpened:
    - a texture with no source counted loadable, caught by the material of one;
    - an emissive map named by the metal-roughness slot's flag, and an occlusion map by the base colour's, caught by
      the two materials that give each pair of slots a PNG and a JPEG;
    - the texture type issues dropped, caught by the image declared `image/webp`.

    Writing the list found that `loadableMaps`' branch for an unlit material could not be reached, since `notDrawnOf`
    reads only an unlit material's base colour. It was taken out before the push.
  - **Reaches kyoten at its next bump.** It reached kama-graphics' `main` after the Windows box's bump to `bd164cd`
    (kyoten `9fa0d15`), so the bump that takes a later commit of the package takes it.
- **2026-12-26, the owner: a damaged JPEG's refusal names the entropy-coded segment that holds its fault** ("The
  segment holding it (Recommended)"; asked as `@kama/image`'s IMG-4 step 7 started, the Linux box's, and asked again
  after the owner's "is option 1 the production answer?", the peers read at source). Decision 9 refuses a damaged file
  "naming what failed and at which byte", and step 7 holds each damaged fixture to libjpeg-turbo. Both decoders read
  ahead. libjpeg-turbo's fast path buffers 512 bytes a block and reads a bad Huffman code as 0 with no warning
  (`jdhuff.h:240-241`, `jdhuff.c:767` and `:783-785`), and `@kama/image`'s bit reader fills to 48 bits. So a byte
  inside a scan's data says where a reader stood, not where the fault is.
  - **Decided:**
    - a fault inside a scan's coded data, a bad Huffman code among them, is named at the first byte of the
      entropy-coded segment that holds it: the byte after the scan's header, or after the restart marker before it.
      That is the unit a reader can resynchronise at, as the PNG decoder names the IDAT chunk;
    - a fault at a marker or at the file's end is named at its own byte: the marker that cuts a scan short, the first
      byte of junk before a marker, a restart marker out of turn, and the file's length.
  - **How the reference holds it:** libjpeg-turbo is fed a byte at a time, so it never takes its fast path
    (`bytes_in_buffer < BUFSIZE * blocks_in_MCU`, `jdhuff.c:783`) and warns of every bad code (`JWRN_HUFF_BAD_CODE`).
    Its read position at each warning sits inside the segment, since its bit reader never reads past a marker
    (`jdhuff.c:301`, "cannot advance past a marker"). A marker's byte comes from its `unread_marker`, junk's first
    byte from `discarded_bytes`, and the file's end from its length. No Huffman walker of the reference's own is
    needed, and the decoder's good path costs nothing.
  - **Why:** no decoder read at source names a byte for a bad code, each giving its kind alone:

    | Decoder | Its bad Huffman code |
    |---|---|
    | libjpeg-turbo 3.2.2 | `WARNMS(state->cinfo, JWRN_HUFF_BAD_CODE)` (`jdhuff.c:466`), no position, and on its fast path no warning at all |
    | stb_image | `return stbi__err("bad huffman code","Corrupt JPEG");` (`stb_image.h:2317`) |
    | zune-jpeg | `DecodeErrors::FormatStatic("Bad Huffman Code Corrupt JPEG")` (`zune-jpeg/src/bitstream.rs:92`) |
    | wuffs | a status string, `"#jpeg: bad SOS marker"` among them (`wuffs-unsupported-snapshot.c:56418`), no position |
    | `@kama/image`'s PNG | a bad zlib stream refused as `Data` at the IDAT chunk, `at: -1, chunk: IDAT` (`src/png/decode.kama:237-250`) |
  - **Rejected:** (B) the fault's own byte, the byte holding a bad code's first bit, more precise than any peer gives:
    mapping a bit back to the file across stuffed `0xFF 00` bytes takes code in the decoder, and the reference would
    need a Huffman walker of its own to hold it. (C) The kind alone, as the peers report it, the byte the decoder's own
    word with nothing holding it.
- **2026-12-26, built: IMG-4's step 7, its first part: a damaged file held to libjpeg-turbo's first warning and its
  byte** (kama-image `dcb5487`; the owner's entry above).
  - **The reference** (`tools/reference/expected-jpeg.c`) reads every file through a source that hands libjpeg-turbo
    one byte a call, so it never takes its fast path and warns of every bad code. The 47 sound fixtures' rows are byte
    for byte as before. A fixture named `damaged-*` is recorded as its first warning or refusal, by message code, with
    the byte found from where libjpeg-turbo stood:
    - for a bad code, the segment holding the byte last read;
    - for a marker cutting a scan short, or a restart marker out of turn, the marker's 0xFF;
    - for the file's end, its length.

    A warning with no rule yet fails the run, until its rule is written with its fixture.
  - **Two readings of each fixture.** `derive-jpeg.mjs`' damage edits each print where they put the fault, and
    `check-damage.mjs` holds the reference's byte to that, so the rule is checked against the edit that made the
    damage. The edits:
    - `ones@S.N`, 64 bits of 1 in a segment's middle;
    - `ones-end@S.N`, 32 bits of 1 two bytes before a segment's end, where libjpeg-turbo has read the marker after it
      when it warns;
    - `cut-scan`;
    - `eoi-in-scan`;
    - `rst-swap`.
  - **Eight damaged fixtures:**
    - a bad code in a restart interval, in one after fill bytes, and in an interval's last bytes;
    - a bad code in a whole 4:2:0 scan, and in a progressive file's AC scan;
    - a file cut in its scan;
    - a scan cut short by an EOI;
    - two restart markers swapped.

    Each is held natively to its kind and its byte, with `keepGrey` and without. On the web every JPEG is refused as
    `Unsupported` until step 9.
  - **The decoder:** `BitReader.segment()`, the first byte of the segment being read, set at the scan's start and after
    each restart marker. A fault in coded data is now refused there, not at the reader's look-ahead. The other faults
    were already named at their own bytes.
  - **Tested:** the three bad-code fixtures were red first, refused at 484, 868 and 407 where libjpeg-turbo's are at
    456, 623 and 387. 2,997 cases run natively in debug and release and on wasm under node in debug, none failed.
  - **Proved by mutation** (`.scratch/img-tools/muts-jpeg7a.py`, results in `results/2026-12-26/`):
    - 15 of the decoder, each caught. A restart's segment taken past its marker with fill bytes uncounted is caught by
      the fill fixture alone.
    - 8 of the reference, held by check-damage, 7 caught at once. The eighth, the segment holding the next byte read,
      differs only where libjpeg-turbo has read the marker after the fault. It was caught once the `ones-end` fixture
      put a bad code there; a build printing `unread_marker` at the warning chose that fixture's placement.
  - **Found on the way, for 7b:** libjpeg-turbo passes silently over junk before a restart marker once its bit reader
    has read the marker. `process_restart` adds the bit buffer's whole bytes to `discarded_bytes`, but
    `read_restart_marker` calls `next_marker`, which warns, only when no marker is read yet (`jdhuff.c:519` and
    `:523`, `jdmarker.c:1142-1145`). Step 5 decided that the decoder refuses a whole byte left before a restart marker "where
    libjpeg-turbo warns", and the decoder still refuses it here, where libjpeg-turbo gives no warning. Whether it keeps
    refusing, and how the reference then finds the byte, is the owner's to decide when 7b reaches it.
- **2026-12-26, the owner: what libjpeg-turbo warns of with the picture whole is read past** ("Read past
  (Recommended)" and "Read as 0,63,0,0 (Recommended)"; asked as `@kama/image`'s IMG-4 step 7b started, the Linux box's,
  the peers read at source and the junk measured on a real camera's photo). Decision 9 refuses what libjpeg-turbo
  warns on and reads past. Step 7a found that libjpeg-turbo says nothing of some junk before a restart marker (its
  entry above, "Found on the way"), and step 7b's list met a second warning of the same shape. Neither is damage: the
  bytes carry nothing, and the picture is exactly the file's.
  - **Decided:**
    - bytes after a segment's coded data, before a restart marker or before the marker that ends a scan, are read
      past, as libjpeg-turbo reads them past;
    - a sequential scan's Ss, Se, Ah and Al are read as 0, 63, 0 and 0 whatever they hold, as libjpeg-turbo reads
      them.

    Junk between two of a file's segments is still refused, at its first byte, as is the rest of what decision 9
    refuses.
  - **Junk before a marker comes from real encoders.** The XNO P10, a children's camera, writes it on every photo
    (zune-image #261, from GNOME glycin #140, "JPEG: XNO-P10 image decoded with sawtooth pattern"). Its
    `PHO00007.JPG`, 1280 by 960 at 4:2:2 with a restart every 320 MCUs, measured with a probe on the reference's
    libjpeg-turbo, read a byte at a time:
    - 28 of its 29 restart segments end in 1 to 15 bytes of `0x55`, each restart marker at an offset ≡ 5 (mod 16), a
      hardware encoder writing 16-byte words;
    - libjpeg-turbo warns of 24 of them. It counts the other 4 (1, 4, 2 and 3 bytes) with no warning, and adds each
      to the next warning: "9 extraneous bytes before marker 0xd1" is that segment's 8 and the 1 before it;
    - a 2-byte run is warned of at one marker and silent at another.

    GitHub's issues quote libjpeg-turbo's warning 25 to 31 times for each restart marker, most from camera hardware
    (UVC webcams, RealSense, Azure Kinect, libuvc-rs #21: "the example still displays exactly as it should"), and 165
    times before EOI (`0xd9`), from image datasets (TensorFlow Datasets, Turi Create).
  - **libjpeg-turbo's warning cannot be the rule.** Its bit buffer reads up to `MIN_GET_BITS` ahead, `BIT_BUF_SIZE -
    7`: 57 bits on a 64-bit host, 25 on a 32-bit one (`jdhuff.h:80-93`, `jdhuff.c:282`). `process_restart` adds the
    whole bytes the buffer holds to `discarded_bytes` (`jdhuff.c:519`, `jdphuff.c:239`), but only `next_marker` warns,
    and `read_restart_marker` calls it only where the bit reader has not read the marker yet (`jdmarker.c:1142-1145`),
    so the count waits for the next warning (`jdmarker.c:925-927`). At a scan's end the bytes the buffer took are never
    counted: on this step's fixtures, 20 bytes before EOI are warned of as 19, 9 before a DHT as 3, and 6 before EOI
    not at all. Whether a file warns depends on where its bit buffer stood, and on the host's word size.
  - **What each reader does with junk before a restart marker** (each read at source):

    | Reader | Junk before a restart marker |
    |---|---|
    | libjpeg-turbo 3.2.2 (`1c00544`), and Chromium and Firefox through it | read past; a warning or none, as above |
    | zune-jpeg (zune-image `e9776f1`) | read past, with a `warn!` of "Extraneous bytes before marker", "this matches libjpeg-turbo behaviour and allows us to decode images in [#261]" (`mcu_prog.rs:1343-1372`); never refused, strict mode or not |
    | wuffs (`f2828ab`) | read past, any length, no word: `skip_past_the_next_restart_marker` skips every byte below 0xFF (`decode_jpeg.wuffs:1881-1890`) |
    | stb_image 2.34 (`2186693`) | a short run read past; a long one ends the scan with the rest of the picture left blank, "if it's NOT a restart, then just bail, so we get corrupt data rather than no data" (`stb_image.h:3038-3042`), and the decode succeeds |
    | `@kama/image` until now | refused as `Data`, at the marker's 0xFF |
  - **A sequential scan's Ss, Se, Ah and Al.** libjpeg-turbo: "This ought to be an error condition, but we make it a
    warning because there are some baseline files out there with all zeroes in these bytes" (`jdhuff.c:86-92`,
    `JWRN_NOT_SEQUENTIAL`), a warning GitHub's issues quote 151 times. wuffs skips the three bytes, "libjpeg treats
    otherwise as a warning (JWRN_NOT_SEQUENTIAL), not an error" (`decode_jpeg.wuffs:1530-1538`). stb_image refuses an
    Ss, Ah or Al other than 0 and sets Se to 63 (`stb_image.h:3304-3307`), so the files of all zeroes load. zune-jpeg
    checks each against its range alone (`headers.rs:525-547`). node-canvas refuses such a file
    (Automattic/node-canvas #1235, "loadImage fails", open since 2018).
  - **Where the line falls.** Decision 9 still refuses damage, which leaves the picture in doubt. A bogus progression,
    which a real encoder writes too, is that: mozjpeg #211's files make "DC ... look glitchy". These two warnings are
    about bytes the picture does not read.
  - **Rejected:**
    - refusing junk at its first byte, the standard's reading (libjpeg-turbo's `next_marker`: "it will not occur in a
      valid file"), and the PNG decoder's own strictness ("The stream must end where the image does",
      `src/png/decode.kama:241`). It refuses the XNO P10's every photo natively while every browser draws it, and the
      reference could not find the bytes libjpeg-turbo's buffer took at a scan's end;
    - refusing where libjpeg-turbo warns, which depends on its bit buffer and the host;
    - keeping the SOS check, which refuses baseline files libjpeg-turbo itself says are out there.
- **2026-12-26, built: IMG-4's step 7b, its first part: bytes after coded data, and a sequential scan's Ss, Se, Ah and
  Al, read past** (kama-image `8b0116c`; the owner's entry above).
  - **Fixtures.** `derive-jpeg.mjs` gains three edits: `pad@S.N:K`, K bytes of `0x55` after a segment's coded data
    (N `end` for a scan's last), `pad-ff@S.N:K` with a stuffed `0xFF 0x00` in it, and `sos@S:A.B.C`. With them come
    fifteen sound fixtures, held to libjpeg-turbo's samples byte for byte, `keepGrey` and without:
    - pads of 1, 2, 7, 8 and 15 bytes before a restart marker, six in one scan, one holding `0xFF 0x00`, and one before
      fill bytes;
    - pads before EOI, of a sequential file and a progressive one, and between a progressive file's scans;
    - pads in a progressive file's DC, AC and AC refinement scans;
    - Ss, Se, Ah and Al all zeroes, other values, and a later scan's.

    libjpeg-turbo is silent on some (1, 2, the stuffed pad, the one before fill bytes, and 6 before EOI) and warns on
    the others.
  - **The reference** reads past both warnings in every file. It takes `JWRN_NOT_SEQUENTIAL`, and
    `JWRN_EXTRANEOUS_DATA` where its marker is one the file's walk reaches with nothing before it but fill bytes or
    coded data. A count kept from a restart surfaced at an SOS after a DHT in one fixture, so a table or scan header
    after a segment counts. Junk between segments stops the walk, and still fails a sound file (checked on a crafted
    one).
  - **The decoder:** `BitReader.restart` reads past whole bytes before the marker through `finish()`, as a scan's end
    already did, and the sequential scan's SOS check goes.
  - **Tested:** 48 cases red first, of the 12 fixtures a restart or the SOS check refused; the 3 before a scan's end
    were green at once and were proved by mutation. 3,057 cases run natively in debug and release and on wasm under
    node in debug and release, and the sweep's 197 files in both native builds, none failed.
  - **Proved by mutation** (`.scratch/img-tools/muts-jpeg7b1.py`, results in `results/2026-12-26/`):
    - 10 of the decoder, each caught: step 5's refusal back; a pad refused only in the look-ahead, or only past it; the
      bits kept across a restart; a pad refused at a scan's end; the SOS check back for Ss, for Se, and for Ah and Al;
      and one fill byte skipped;
    - 4 of the reference, each caught by `jpeg.sh` failing.
- **2026-12-26, built: IMG-4's step 7b, its second part: three refusals held to libjpeg-turbo at their bytes**
  (kama-image `53a7258`). The decoder already refused an Adobe transform past 1, a bogus progression and a missing
  Huffman table. Step 7b's list asked for each to be held to libjpeg-turbo, as step 7a held the faults in coded data.
  - **Fixtures.** `derive-jpeg.mjs` gains the damage edits `adobe-2`, `drop-scan@S`, `bogus@S:A.B.C`, `no-dht` and
    `no-table@S.I:V`, and the sound edits `tables@S.I:V` and `adobe@S:T`. There are eleven damaged fixtures:
    - an Adobe transform of 2, and one before the first scan with a good one after it;
    - an AC scan before its component's first DC scan, and a refinement's Ah other than the Al last sent;
    - a progressive file with no DHT;
    - a sequential scan's DC table and AC table undefined, a progressive AC scan's, and a first DC scan's third
      component's;
    - a selector past the four tables, sequential and progressive.

    And three sound ones: a DC refinement's selectors naming no table ("DC refinement needs no table",
    `jdphuff.c:165`), an Adobe transform of 2 after the first scan, and two Adobe markers before it, the last read.
  - **The reference** names `JWRN_ADOBE_XFORM` at the transform's byte of the last Adobe APP14 before the first scan,
    which `default_decompress_parms` reads once, at the first SOS. It names `JWRN_BOGUS_PROGRESSION` at the scan's Ss,
    and `JERR_NO_HUFF_TABLE` at the selectors of the first component lacking a table its scan needs, as `start_pass`
    makes each. `check-damage` holds all 19 damaged fixtures to their edits.
  - **Tested:** 6 cases red first, the three warnings given no kind yet. 3,113 cases, none failed, natively in debug and
    release and on wasm in both, and the sweep's 197 files.
  - **Proved by mutation** (`.scratch/img-tools/muts-jpeg7b2.py` to `muts-jpeg7b5.py`, `runmuts-target.py` holding
    each to its own fixture):
    - 25 of the decoder, all caught. The sequential DC table's check was first missed, because its fixture's selectors
      (0x22) also named an undefined AC table, which refused at the same byte; it is caught since the fixture names DC
      2 alone (0x21). The four selector bounds trap in `has()` on the only fixtures with a selector past 3.
    - 9 of the reference: 8 caught, and one shown equivalent. That one is a DC refinement's Ah in the missing-table
      rule: `start_pass_phuff_decoder` makes no table for a DC refinement (`jdphuff.c:165-168`), so the error never
      fires in one.
  - **Found:** the reference's Adobe rule must read only the markers before the first scan. It had been dropped
    because no fixture could tell, and the fixture with one marker before the first scan and one after it now holds
    it.
- **2026-12-26, built: IMG-4's step 7b, its last part: an end-of-band run past a restart marker, and a band's first AC
  scan sent twice** (kama-image `73c98e2`). cjpeg writes neither, so `derive-jpeg.mjs` gains a writer of AC scans
  (G.1.2.2, G.1.2.3).
  - **The writer** codes each restart interval's coefficients, end-of-band runs and correction bits with a table of
    the symbols they use. The table goes in AC slot 3, which cjpeg never uses, with its DHT before the scan. Each 0xFF
    is stuffed, and each interval is padded and ended by its restart marker. It writes only over a first AC scan of
    one component sent whole, so no refinement after it reads coefficients it changed. It refuses a file whose later
    scans name slot 3.
  - **Five fixtures**, on the first-AC scan script:
    - that script with a restart every 3 blocks;
    - on that, its luma AC01 scan written again (`eob-past@1:7`), each interval in turn one end-of-band run of 7
      blocks or a 1 in every block;
    - the band sent twice (`ac-again`), 1 in every block on the plain file and −3 with restarts;
    - the band sent at Al 0, again at Al 1 and then refined (`twice-refined`).

    libjpeg-turbo reads each with no warning. Its `jpeg_read_coefficients` gives each block's AC01 as written:
    0 0 0 | 1 1 1 | 0 0 0 … where `process_restart` ended each run, the original's coefficients with 1 or −3 where it
    held 0, and 1 1 2 1 in turn, the refinement finding the first send's odd coefficients' bit set and leaving them.
  - **Tested:** each red first, unlisted as reached, then green: 3,133 cases, none failed, on the same four legs, and
    the sweep.
  - **Proved by mutation** (`muts-jpeg7b6.py`, `muts-jpeg7b7.py`): four mutations, each missed before these fixtures
    and each caught by its own fixture now. They carry an end-of-band run past a restart, OR a first AC scan's
    coefficient into the one before, clear a first AC scan's band first, and add a correction bit where the bit at Al
    is already set.
  - **Step 7b is done.** Step 7's rest, as FIRST-SLICE § The Linux box's Next lists it: 7c, `partial: true`; 7d,
    `DecodeLimits` held from the frame header; and 7e, the flip-and-cut sweep over every fixture, which reaches a
    JPEG's header alone now.
- **2026-12-26, the owner: a JPEG cut between two scans gives the scans before the cut, and `isPartial()` is true where
  any of the picture is missing** ("Scans before the cut (Recommended)" and "True if anything is missing
  (Recommended)"; asked as `@kama/image`'s IMG-4 step 7c started, the Linux box's, the peers read at source). Decision 9
  has `partial: true` give "libjpeg-turbo's picture of a file that ends early, byte for byte". A cut inside a scan's
  coded data follows that. Two things it does not answer came up as 7c was laid out.
  - **Decided:**
    - a file that ends inside a segment between two scans, a table, a scan's header or any other, gives the picture of
      the scans before it. The unfinished segment is not read. It is held to libjpeg-turbo on the file ended at that
      segment's 0xFF. A file that ends before its first scan's header is whole is refused, as a PNG is that ends
      before any image data;
    - `isPartial()` is true where a scan was cut short, where a component was never sent, or where a progressive
      file's coefficients are not all known in full. It is false where the end marker alone is lost, as a PNG's is
      where `IEND` alone is.
  - **Why libjpeg-turbo's own answer is not the rule there.** Its stock sources put a fake EOI at the file's end
    (`fill_input_buffer` and `fill_mem_input_buffer`, `jdatasrc.c`), and its marker reader takes those bytes, FF D9 FF
    D9, as the unfinished segment's own. Read from its source, a DHT cut in its counts sums past 256
    (`JERR_BAD_HUFF_TABLE`), a DRI or an SOS cut in its length has a wrong one (`JERR_BAD_LENGTH`), and a progressive
    SOS cut in its last three bytes has an impossible progression (`JERR_BAD_PROGRESSION`). Each refuses a file whose
    scans before the cut are whole. A DHT cut in its symbols is read with made-up ones and the picture given. So the
    answer turns on which byte the cut lands on. Measured on the reference's libjpeg-turbo, it refuses 228 of the 365
    cuts inside a segment between the ten scans of `ycc420-33x29-progressive.jpg` (152 for a Huffman table, 27 for a
    length, 13 for a component, 36 for a progression), and 48 of the 232 of `ycc420-33x29-sequential-each.jpg`, where
    it draws 4 more from a scan header made of its fake EOI. In a photo those segments are a few hundred bytes in all.
  - **What each reader does with a cut between two scans** (each read at source):

    | Reader | A file that ends between two scans |
    |---|---|
    | Chromium (`jpeg_image_decoder.cc:634-642`), Firefox (`nsJPEGDecoder.cpp`) | the source suspends, with no fake EOI, and they "force output of the last full scan", once every component's DC is seen. Chromium then marks the decode failed when all the data has come (`:1335-1339`); what its page then shows was not read |
    | wuffs (`f2828ab`) | on any error it applies the IDCT to what it holds and gives the picture, with "#truncated input" (`decode_jpeg.wuffs:945-985`) |
    | zune-jpeg (zune-image `e9776f1`), not strict | logs the error and finishes with the scans it has (`handle_progressive_inter_scan_error`, `mcu_prog.rs:794-816`); strict, refused |
    | libjpeg-turbo 3.2.2 (`1c00544`), its stock sources | usually refused, as above |
    | stb_image 2.34 (`2186693`) | refused (`stbi__decode_jpeg_image`, `stb_image.h:3486-3522`) |
  - **Rejected:** refusing where libjpeg-turbo's stock source does, which takes from a viewer a picture that was there;
    and `isPartial()` true wherever the end marker is lost, which would call a whole picture partial, where a PNG's
    does not.
- **2026-12-26, built: IMG-4's step 7c, a JPEG that ends early read with `partial: true`** (kama-image `a039504`).
  Every cut of every sound fixture gives libjpeg-turbo's picture byte for byte, and `isPartial()` as the owner's entry
  above has it.
  - **What the decoder now does as `jdhuff.c`, `jdphuff.c` and `jdcoefct.c` do at the fake EOI:** the MCU the bits run
    out in is read to its end from zeros, and each one after it left as it is (`insufficient_data`); an interval begun
    at the file's end has its DC predictions and end-of-band run reset (`process_restart`); and block smoothing below
    the last iMCU row reached reads the precision each component had before its own last scan
    (`prev_coef_bits_latch`). A bad code read from the zeros past the end is no fault of the file's.
  - **Held by a digest a fixture** over every cut from its first scan's first data byte, five bytes a cut, the
    picture's CRC-32 and whether any is missing, which the reference reads from libjpeg-turbo's own state. `--cuts`
    prints each cut's line on both sides. 71 of 3,557 cases were red first; 3,589 pass.
  - **Proved by mutation:** 38, 37 caught. Four were missed at first, and two fixtures and seven cases of what may not
    follow a scan, which nothing held, now catch them. The last is equivalent: a restart marker out of turn, read past
    with `partial`, is refused by the next MCU at the same byte.
- **2026-12-26, built: IMG-4's step 7d, a JPEG's limit** (kama-image `7cd3d1d`). What six kinds of file need was worked
  out by hand; each decodes within it and is refused a byte under, at its frame header, and a frame header of 65,500 by
  65,500, the most libjpeg-turbo reads, is refused within the default 512 MiB.
  - The count is kept in 64 bits, which a frame that size passes 32 of. **Unproved by a run:** no leg is a 32-bit native
    host.
  - It was held to what a process allocates, by a malloc hook on a 1999 by 1501 file: within 26 KB of it, the decoder's
    tables, the same for any file. PNG's leave out 43 KB. SPEC.md said "in all" and now says what is left out, and that
    `maxChunkBytes` and `maxAncillaryChunks` bound a PNG alone. 12 mutations, all caught.
- **2026-12-26, built: IMG-4's step 7e, the sweep, each flip held to libjpeg-turbo** (kama-image `e1cf2d7`), which
  completes step 7.
  - **The plan was a sweep that looks for a trap, and a run beside libjpeg-turbo outside the gate.** The first
    mutations showed that not enough: 12 of 25, each a refusal of a header the decoder makes, passed the whole gate. So
    libjpeg-turbo's answer to each of the 729,208 flips is in the committed table, a digest a fixture, and the gate's
    sweep holds it, in debug and release. `tools/reference/flips.sh` shows which flip a digest differs by. 28
    mutations, all caught, 15 of them by the sweep alone.
  - **What the first run beside libjpeg-turbo found,** no picture different where both read a file:
    - a marker that cuts a scan short was named at the first fill byte before it, now at its own 0xFF;
    - the reference was built with arithmetic coding, which both browsers build libjpeg-turbo without. It is built as
      theirs now, which passes a DAC segment over whatever it holds, as the decoder does. No row changed;
    - a JFIF of another major version is warned of and read, as the decoder reads it.
  - **One place the decoder is stricter, the owner not asked:** bytes after a restart marker past a scan's last MCU.
    libjpeg-turbo warns and reads on; stb_image refuses them; the decoder refuses them as junk between two segments.
    Two kinds of file have them. In one, the scan holds more restart intervals than its frame, and the picture is whole.
    In the other, a table's marker was damaged into a restart marker, and reading on loses the table with no other
    warning. The two cannot be told apart. 7b's answer names "the marker that ends a scan", which a restart marker is
    not, so its rule on junk holds until the owner says otherwise.
  - **The gate is faster:** the sweep runs in a part for each processor and the gate adds the parts up. 54 s here, where
    it took 113 s with half the decodes.
- **2026-12-26, the owner: a JPEG on the web, IMG-4's step 9: its four questions** (asked as the step started, the Linux
  box's, the browsers and the peers read at source: Chromium `8e16fc372d15`, Firefox `9addff35c7f3`, WebKit
  `5aa2b0cf5a9f`, Brave `ae3cd857c10b`, MapLibre GL JS `337ebb0049c3`, Flutter `df2f99c347cf`, and the HTML spec as of
  the day).
  - **The pixels come back through a `VideoFrame`, and no other way** ("VideoFrame only (Recommended)", asked again
    after "is this only for tests? is videoframe slower? shoudl we offer both? or is option 1 th production answer?").
    `createImageBitmap` decodes, `new VideoFrame(bitmap)` holds the picture and `copyTo` reads it. Where a browser gives
    a page no `VideoFrame`, the request is `Unsupported`, never a picture that may be altered.
    - **Why not a 2D canvas and `getImageData`,** which emscripten's preload plugins and Squoosh use: browsers change
      what it reads, against fingerprinting. Brave flips the low bit of some samples unless its protection is off
      (`brave_session_cache.cc`'s `PerturbPixels`). Firefox adds noise in private windows and under Strict protection
      (`nsRFPService::RandomizePixels`, `RFPTargetsDefault.inc`'s `CanvasRandomization`), and gives a placeholder with
      `privacy.resistFingerprinting`. WebKit adds noise under its own policy (`CanvasNoiseInjection.cpp`). MapLibre's
      terrain was drawn wrong by it in Safari's private browsing, and it reads through a `VideoFrame` where a test of
      the canvas finds it altered (its #3185).
    - **Corrected the same day:** the question said Firefox's noise is in its default protections. It is in private
      windows and under Strict alone; an ordinary window's list (`RFPTargetsDefaultBaseline.inc`) holds
      `EfficientCanvasRandomization`, which `getImageData` does not act on, as its source reads. The reason stands on
      the rest.
    - **What it asks of a browser:** Chrome 94, Firefox 130 or Safari 16.4 (MDN's compatibility data), each older than
      the browser's WebGPU.
    - **Its time,** from Chromium's source: a frame wraps the bitmap's memory with no copy (`video_util.cc`'s
      `CreateFromSkImage`) and `copyTo` is one pass. Not measured when it was asked. Measured the same day in the
      pinned browsers, headless on this box, medians at 512², 2048² and 4096²: Chrome 0.60, 10.2 and 42.9 ms, where
      its canvas takes 0.76, 13.0 and 49.1; Firefox 1.25, 14.0 and 42.0 ms, where its canvas takes 2.02, 14.3 and
      44.0. That is read in the frame's own byte order, kama swapping red and blue: asked for RGBA, Firefox takes 2.58,
      27.0 and 85.0 ms.
    - **Rejected:** both, the canvas where no `VideoFrame` is, two paths for browsers with no WebGPU; `ImageDecoder`,
      which Safari has only since 27.3 and Chromium answers in the file's own YUV planes. **Left to GFX-2,** as decided
      on 2026-11-14: the browser's picture copied straight to the GPU, with no read back.
  - **kama checks the file before the browser is asked** ("kama checks first (Recommended)"). The native decoder's own
    code reads the markers, tables and scan headers to the end marker, so a cut or malformed file is refused for the
    same reason at the same byte on every leg, and a bad code inside a scan's data alone is the browser's. With
    `partial`, the browser is given the file with its missing end marker added, and `isPartial()` is true wherever the
    end was missing, since a browser does not say how far it got.
    - **Why:** left to themselves they disagree. Chromium fails a JPEG whose data has all come and does not finish
      (`jpeg_image_decoder.cc`'s `Decode`, `SetFailed`), and `createImageBitmap` then rejects; Firefox's source draws
      what it has. Neither says what was wrong.
    - **Rejected:** the browser's verdict alone, as three.js and Flutter take it.
  - **With `partial`, a cut file's picture on the web is the browser's** ("Browser's picture (Recommended)", asked once
    the probe had measured it, and again after "is option 1 the production answer?"). Every pixel outside the MCU the
    file breaks off in is libjpeg-turbo's, and that MCU's may differ. A cut file the browser refuses is `Truncated` at
    the file's length, as it is without `partial`.
    - **Measured** on the 73 sound fixtures' 38,314 cuts, each given its end marker: 1,010 differ in Chrome 157 and
      1,176 in Firefox 160, each inside one MCU, and the two agree wherever both draw. The cause is libjpeg-turbo's
      assembly, whose 16-bit arithmetic overflows on the garbage a cut leaves where its C does not: built with it, it
      gives the browsers' picture on every one, and with it switched off the reference's. Chrome refuses 3,338 more,
      every one in the five fixtures that are sequential in several scans, since it counts such a file's components as
      seen only once all its input is read and stops at the first corrupt-data warning (`jpeg_image_decoder.cc`'s
      `all_components_seen`).
    - **Why:** three.js (`ImageBitmapLoader.js`) and PlayCanvas (`img.js`) take the browser's picture, and its refusal
      as an error, with no decoder to fall back on. What is in that MCU is garbage on every leg.
    - **Rejected:** kama's own decoder on the web for cut files, as Godot carries libjpeg-turbo there and draws one
      with a warning: 8.1 KB after brotli beside the check, on every page that decodes a JPEG; and refusing every cut
      file on the web. **Corrected once built:** the question said up to 16.7 KB, which counted the marker parser the
      check needs all the same.
  - **Bytes after a restart marker past a scan's last MCU are read past in a file of one scan, and refused in a file of
    several** ("Read past if one scan (Recommended)"; step 7e's open question, above). RFC 2435 § 3.1.9 tells of them:
    "Some existing hardware codecs generate extra lines at the bottom of a video frame", and an Arecont IP camera's
    owner of files "full of restart markers" with garbage after the last (libjpeg-turbo #157). libjpeg-turbo, both
    browsers, wuffs and zune-jpeg read past them; stb_image refuses them. In a file of one scan nothing after it can
    change the picture. In a file of several the bytes may be a table whose marker was damaged, and the loss would be
    silent.
    - **Rejected:** always read past, as libjpeg-turbo does, for that silent loss; and refused as before, where the web
      draws the file.
  - **`@kama/image`'s browser legs run on Linux's runner** ("Linux for this package (Recommended)"), an exception to
    web-and-native.md § Decided, 2026-12-08's question 14, recorded there.
  - **Settled with them, as decided already** (`@kama/image`'s decisions 1 and 9): an Exif orientation and an ICC
    profile are never applied. The options cannot say so everywhere: `imageOrientation: "none"` is not in the HTML spec,
    whose values are "from-image" and "flipY"; Chromium counts it a deprecation, and WebKit takes it and applies the
    orientation all the same (`ImageBitmapOptions.h`'s `resolvedImageOrientation`). So the browser is given the file
    without those segments, only a JFIF's and an Adobe marker's kept, which its colour model reads.
  - **What else the probe found,** the seam's to hold: the 73 sound fixtures are libjpeg-turbo's bytes in both browsers,
    and a file with an orientation and a wide-gamut profile is too once their segments are out. Firefox refuses a file
    handed over in parts whose first holds fewer than its three first bytes, which its type sniffing reads, so the copy
    is one buffer. Chrome's `VideoFrame` refuses a picture with a side past 32,767, which is then read in pieces, exact.
- **2026-12-26, built: IMG-4's step 9, a JPEG on the web** (kama-image `e13b62e`, `7d85c65`, `8bbae73` and `c48f984`),
  which completes IMG-4. The same `image::jpeg::request` answers on every leg, a frame or more later on the web.
  - **The check** (`src/jpeg/detail/check.kama`) reads a file by the native decoder's own parser, moved to
    `markers.kama` with the native answers unchanged. On node its answer to each of the fixtures' 772,432 flips is held
    to the native decoder's by the gate: none disagrees.
  - **The seam** (`js/imageseam.js`) knows no format: it takes a file's bytes and a media type, so WebP's and AVIF's
    decode on the web can use it. It reads a frame in the frame's own order, for Firefox's time (above) and because
    Safari's `copyTo` takes no `format` (MDN's compatibility data).
  - **What the browser is handed is a copy** with no Exif, ICC profile, comment or other metadata, nothing after its
    EOI, such as a phone's second picture, and an EOI put after a cut file.
  - **Its cases** run on a page in the pinned Chrome for Testing and Firefox, debug and release, 879 in each: every
    sound fixture libjpeg-turbo's byte for byte, every damaged one, 128 cuts held pixel by pixel, a picture 32,769
    across and one as far down, stand-ins for browsers unlike these, and that every bitmap, frame and picture is given
    up. With the web's request answering as before the step, 392 of the 471 written by then failed.
  - **Its size,** a page that decodes one JPEG, `--release`, wasm and JS after brotli: 26.2 KB, 10.6 KB more than one
    whose every JPEG is refused; kama's own decoder in its place would be 6.2 KB more. A page that decodes PNG alone is
    the same bytes as before (`@kama/image`'s RESEARCH § 7).
  - **Proved by mutation** (`.scratch/img-tools/`, results in `results/2026-12-26c/`): 128, on a baseline that passes:
    86 of the seam, the check and the request, 26 of the shared parser and 16 of the bytes past a restart marker. 126
    are caught, four of them only once a case or the guard below was added, and two are equivalent: what `nextMarker`
    passes over of a stuffed or a last 0xFF, its next step passes over all the same.
  - **Found by one:** nothing held the page's write into kama's memory to the image's own buffer, so a seam that kept a
    row too many wrote past it and every case passed. The buffer's size is handed over now, and a picture of another
    size stops the program.
  - **Not run: Safari,** which has no headless mode and decodes with Apple's own library, so its pixels may differ by a
    little. It takes a short block of the owner's time on the Mac.
  - **Left to GFX-2:** `@kama/graphics` drawing a glTF's JPEG maps, and the browser's picture copied straight to the
    GPU.
- **2026-12-26, the owner: what a loaded glTF gives while its JPEG maps are decoded, and what a mesh draws until then**
  (asked as GFX-2 started drawing them, the Linux box's). The problem is the web's: the browser decodes a JPEG and
  answers a frame or more later, where `GLTFLoader.load()` and `parse()` give a finished model in one call, every PNG
  decoded inside it.
  - **The model at once, its JPEGs following** ("option 1 sounds good to me so far... did you check the peers or going
    by memory?", then the plan holding it approved once the peers were answered from source). `load()` and `parse()`
    keep their shape. The pixels arrive over the next frames, and the model says how many images are still on their way,
    for a loading screen or for a program that adds a model to its scene only once whole.
    - **Why:** a program polls once a frame already, and kama has no promises. A program that wants nothing before the
      whole waits for the count to reach 0, where a request in `load()`'s place would give every program a loop, one
      loading PNGs alone and one natively among them, and change every caller.
    - **Rejected:** a request polled until the whole model is ready.
  - **A mesh draws nothing until its maps are in** ("Nothing until its maps are in (Recommended)"), then appears whole,
    counted in `RenderInfo`'s `skipped` and `misses` as one whose pipelines compile is, so a loading screen that waits
    for no misses waits for both. It is kyoten's own rule for a layer or an entity that says so
    (content-delivery-tool.md § Decided, 2026-12-19, question 14).
    - **Rejected:** its material's colour alone until the texture arrives, which flashes white, a textured model's base
      colour mostly being white, and which no peer read does.
  - **The peers,** each read at source on 2026-12-26: Filament `e617d5e`, Bevy `58afec7`, Babylon.js `4da6161`,
    PlayCanvas `c76b6ff`, three.js r187 and glTFast `fdb5805`.

    | Peer | What the load gives | A mesh whose texture is not in |
    |---|---|---|
    | Filament | the asset at once: `asyncBeginLoad`, then `asyncUpdateLoad` "periodically" until `asyncGetLoadProgress` is 1 (`ResourceLoader.h`); `loadResources` blocks instead | its viewer adds each object as its textures are ready (`popRenderables`, `ViewerGui.cpp:443-449`; `DependencyGraph.h`) |
    | Bevy | an image file beside a .gltf is a load of its own (`loader/mod.rs:1993-2005`), one in a .glb or a data uri decoded in the model's (`:1020-1055`) | skipped until its material is prepared: `RetryNextUpdate` (`as_bind_group.rs:587`), then `continue` (`material.rs:1091`, `:1280`) |
    | Babylon.js | nothing until every texture is in: each texture's promise is its material's, its primitive's and the scene's (`glTFLoader.pure.ts:2310`, `:1204`, `:592`) | not drawn: `isReadyForSubMesh` false returns (`mesh.pure.ts:4134`) |
    | three.js | nothing until every image is in, one that fails left out (`GLTFLoader.js:3349-3397`) | `TextureLoader` alone returns a texture before its image, drawn as an empty 1x1 one (`Textures.js:458`, `createDefaultTexture`) |
    | PlayCanvas | nothing until every texture is in (`glb-parser.js:1310`) | none: its materials are made after |
    | glTFast | nothing until every texture is in (`GltfImport.cs:2379`, `LoadingDone` set after `Prepare`) | none |

    Four of the six wait, each on a promise or a `Task`; the two that hand the model over are the two that poll or
    schedule by the frame.
  - **Settled with them, and reported to the owner in the plan:**
    - **The decode is held by the `TextureSource`,** which the renderer asks once a render before it draws with it. A
      program that keeps the scene and drops the `GLTF` still gets its textures, where a request the `GLTF` held would
      go with it, and a program makes a JPEG texture of its own the same way. Filament's caller must call
      `asyncUpdateLoad` itself.
    - **It is held through a contract, not as `@kama/image`'s `DecodeRequest`,** so a test hands in one that answers
      when told, natively too, where a `DecodeRequest` always answers at once, and a page that loads no JPEG links none
      of the browser's decode.
    - **`parse` asks each request once,** so natively, and on the web for a file kama's own check refuses, a JPEG is
      what a PNG is: a map, or `IMAGE_DATA_INVALID` at its image and no map.
    - **A JPEG the browser refuses after that** draws as the material without that map would, a white texel in its
      place, since every map the library draws multiplies, and is named once.
    - **A mesh's pipelines are asked for while its images are on their way,** so the two waits overlap; whatever its
      `whileCompiling()`, which is about pipelines alone, it is skipped until the images are in.
- **2026-12-27, built: a glTF's JPEG maps drawn, GFX-2** (the two answers above; kama-graphics `2a8739e`, `3b6b507`,
  `ac3a8f1`, `cf0365f`, `43b1139` and `4f1b090`, on kama-image 0.1.2, `b21e443`). Every map the loader draws of a PNG
  it draws of a JPEG too, on every leg.
  - **A texture's image can be on its way:** `TextureSource.awaiting(request:)` takes any `ImageRequest`, a contract of
    one method, `poll()`, and `TextureSource.decoding(request:)` takes `@kama/image`'s. `isPending()`, `poll()` and
    `failure()` say where it stands. The renderer asks each source once a render, however many materials sample it, and
    every map of a material in the same render, so one is never waited for after another.
  - **Its mesh meanwhile** asks for its own pipelines and, under `General`, for its general form until its own are
    ready. It counts in `skipped` and `misses`, unless the device refused its pipelines, since no image would have it
    drawn then.
  - **`GLTF.imagesPending()`** asks for each image still on its way and says how many are left: 0 natively, unless the
    loader was handed threads to decode on ([frame-phases.md](frame-phases.md) § Decided, 2026-12-27).
  - **A failed image** draws as no map does, byte for byte. It is named once by each that reports, where the entry above
    says once: the renderer in `takeErrors()`, and the loader in `issues()` when `imagesPending()` finds it. A program
    that dropped the `GLTF` has the renderer's alone.
  - **The sample models:** of the 92 run by hand, 19 have 97 more maps drawn than on `8522e94`, and none has fewer. The
    tally is 139 SAME and 53 DEPARTS, line for line as before, so each JPEG a map samples decodes.
  - **Tested:** 27 cases more natively and one more again on the web, where alone an image can fail after its file is
    read: 1,775 natively on the 4090, 1,821 in the pinned Firefox and 1,846 in the pinned Chrome for Testing on
    SwiftShader, its 23 goldens matched, debug and release, none failed. A JPEG's quad is held to the same quad built by
    hand, byte for byte, so no golden of a texture is written.
  - **Proved by mutation** (`.scratch/kg-tools/`, results in `results/2026-12-27/`): 56, on baselines that pass, 33 of
    the texture and the renderer and 23 of the loader, those only the web shows run in Firefox. 54 are caught, one of
    them, a failure reported each render, only once a second material sampled the failed image. The two left read the
    refusal of one of a material's two pipelines and not the other's. No case tells them apart: the two share a shader
    module and a vertex stage, and at each count of varyings the 4090 refuses it refuses both.
  - **Its size:** `examples/cube`'s web code goes from 226,474 B to 227,915 B, the renderer's waiting, 103 B of it
    `@kama/image` 0.1.2's: the cube loads no glTF.
  - **The native load, measured.** ABeautifulGame's JPEGs take 1.55 s at `--release` and 20 s in debug on the Linux box,
    one after another inside `parse`, with 499 MB at the peak. *(Corrected 2026-12-27: `parse` decodes the 23 a drawn map
    samples, 96 million texels, not the model's 33, 138 million, whose other ten are normal maps. libjpeg-turbo 2.1.5,
    through Pillow, takes 0.62 s for those 23 and 0.99 s for all 33, where this entry said 1.11 s for the same files.)* A kyoten game waits for none of it: its models are read on the loader thread, their images not
    decoded (content-delivery-tool.md § Decided, 2026-12-26, question 47's switch and c6). A program that calls `load()`
    on its main thread waits for all of it.
    - **Decided the same day, the owner:** it decodes off the calling thread natively ("decoding on a separate thread
      makes sense to me when possible"), behind the same request, so that nothing above changes. Whose threads, with
      what each costs a frame, is [frame-phases.md](frame-phases.md) question 11, decided there. As it was asked: Filament does (`StbProvider.cpp:130-144` at `e617d5e`, a job an image), and Bevy decodes a
      model's images side by side on its `IoTaskPool` before the model is handed over (`loader/mod.rs`, not on wasm).
      The recommendation was to leave it until kyoten draws a model's maps (step 14). **Built the same day** in both
      packages, opt-in, that entry says how: this model's `parse` returns after 52 ms, its images in at 507.
  - **For kyoten:** nothing changes at its next bump but its lock, which takes `@kama/image` from the registry, so 0.1.3
    is published first (0.1.2 never was).
- **2026-12-27, the owner: what a KTX2 decodes to, and how much of the format IMG-5 reads** (asked as the row started,
  on the Linux box, the peers read at source first; `@kama/image`'s decision 11).
  - **It decodes to a type of its own, `TextureData`** ("Its own type (Recommended)"): its GPU format, its size with
    depth, layers and faces, and each level's bytes, so code that needs pixels cannot be handed blocks, and a later
    DDS reader gives the same type. three.js keeps the two apart too (`KTX2Loader.js`, `_createTextureFrom`: a
    `CompressedTexture` where a PNG gives a `Texture`). Bevy and Godot hold both in one `Image`, whose pixel functions
    then fail as the program runs: Bevy's `get_color_at` and its kin give `UnsupportedTextureFormat`
    (`bevy_image/src/image.rs`), and Godot's `resize`, `crop`, `flip_y`, `fill` and a dozen more refuse a compressed
    image ("Cannot resize in compressed image formats.", `core/io/image.cpp:1273`). Filament keeps no such type: its
    reader uploads each level as it is transcoded (`Ktx2Reader.cpp`). **Rejected:** `Image` grown to hold block formats,
    levels, layers and faces, since `convert`, the sample views and the PNG encoder would each have to refuse one.
  - **It reads glTF's two kinds, ETC1S and UASTC, flat 2D** ("glTF's now, rest a row (Recommended)"), as JPEG's row read
    glTF's set (IMG-15). All 38 KTX2 textures of glTF-Sample-Assets' FlightHelmet, StainedGlassLamp and
    AnisotropyBarnLamp are one or the other: 11 ETC1S with BasisLZ and 27 UASTC with Zstandard, every side a multiple of
    4. Cube maps, arrays, 3D textures and formats stored as they are become `@kama/image`'s IMG-17, beside GFX-3's cube
    maps and HDR lighting, which first draw them; `TextureData` has room for them from the start. This narrows the
    2026-12-22 entry above, which had a KTX2 of a plain format read by this row.
  - **The pin moves from `c9891ef` to `6d1d5f2`** (approved with the session's plan). The commit decided on 2026-12-22
    can read past a table's end on a crafted ETC1S file; Basis Universal's fix of 2026-12-24 ("Transcoder: fix
    out-of-bounds read in ETC1S Huffman decoding") changes `basisu_transcoder_internal.h` alone, 23 lines added and 4
    removed, and valid files decode as before. No v3.0 is released.
  - **Settled with them, for the owner to object to: the GPU format a file becomes.** UASTC becomes ASTC 4x4 where the
    device has it, else BC7; ETC1S becomes ETC2, RGB or with alpha RGBA, else BC7: Khronos' KTX Developer Guide's order
    ("ASTC 4x4 should be the default choice when ASTC LDR support is available", "transcoding it to ETC formats is
    always preferred") and three.js' (`KTX2Loader.js`, `FORMAT_OPTIONS`). WebGPU guarantees an adapter BC, or both ETC2
    and ASTC (gpuweb, `index.bs` § Adapter Capability Guarantees), so BC1, BC3 and ETC2 from UASTC are never reached.
    RGBA8 is left for a device with neither, and for a size that is not a multiple of 4, which WebGPU makes no
    compressed texture of. The mip levels are the file's own, as three.js has them (`generateMipmaps = false`).
- **2026-12-27, the owner: on the web a KTX2 is transcoded in a Web Worker** ("A Web Worker (Recommended)"; IMG-5, asked
  with what each costs, measured first; `@kama/image`'s decision 12). Natively it runs on the program's threads, as
  decided for any decode (the entry on decode jobs above).
  - **Why.** A page has one thread, which also draws. Transcoding there holds it up to 162 ms for one 2048 by 2048
    texture. In a worker the page's longest pause was 10 ms.
  - **Measured** on the Linux box, the transcoder at `6d1d5f2` built `-O3` as kama builds a release, the 38 KTX2 textures of
    FlightHelmet, StainedGlassLamp and AnisotropyBarnLamp, to BC7:

    | FlightHelmet's 15 textures | Chrome for Testing 157 | Firefox 160 |
    |---|---|---|
    | on the page | 1,212 ms, the longest texture 127 ms | 949 ms, 120 ms |
    | 1 worker, its start included | 741 ms | 821 ms |
    | 2 workers | 425 ms | 591 ms |
    | 4 workers | 398 ms | 482 ms |

    - A worker starts in 12 to 44 ms, and gave the page's own bytes for all 38. Two take most of the gain, so there are
      at most two, made as they are needed and ended a second after the last texture, as Babylon.js' pool ends its own.
    - Natively, one thread, all 38: 60 ms of Zstandard, then 301 ms to ASTC and 41 ms to ETC2, or 731 ms to BC7.
  - **Nothing more is downloaded.** The worker compiles the page's own wasm again, from the browser's cache, and calls the
    transcoder in it by itself. three.js, Babylon.js and Filament's viewer download a transcoder of their own.
  - **What it costs.** `@kama/image` starts a worker on the web, where it had started no thread anywhere; a second wasm
    memory while textures load; and a page whose security policy allows no worker made from a `blob:` transcodes on its own
    thread, one texture each time it polls, with the pauses.
  - **The peers.** three.js runs a pool of 4 (`WorkerPool.js:13`), Babylon.js half the logical processors up to 4
    (`khronosTextureContainer2.ts:273`), and Filament, built without threads, one whole texture each `updateQueue()`
    (`Ktx2Provider.cpp:110-113`).
  - **Rejected: a piece of the work each frame on the page.** At 4 ms a frame FlightHelmet appears after 3 to 5 s, and an
    ETC1S level cannot be split without rewriting the transcoder's own loop, so a 2048 by 2048 colour texture still holds
    the page 20 to 40 ms and a 4096 by 4096 one 80 ms or more.
  - **What the transcoder costs a program,** measured with it:
    - **A page that reads KTX2: 97 KB after brotli,** 19 of it Zstandard, 30 UASTC and 48 ETC1S. ETC1S to ASTC, which no
      device needs (the 2026-12-27 entry above), is compiled out, 31 KB. `-Oz` would save 15 KB and take 1.6 times as long
      to BC7, so it is `-O3`.
    - **A page that reads only PNG: nothing,** its wasm and JS the same size to the byte.
    - **Its build: 0.6 s more in debug and 1.6 s in a web release.**
    - **At its first use: 26 ms on the web and 10 natively.** As Basis Universal ships it that is 90 and 37, for the HDR
      and XUASTC tables, whose switches do not compile at this commit when turned off; five `#if` guards, kept as a patch
      beside the vendored source, make them.
- **2026-12-27, the owner: who tells a KTX2 which format the GPU takes** ("Both: told, else first draw (Recommended)";
  `@kama/graphics`' GFX-2, asked before its KTX2 code). A KTX2 is transcoded to a format of the device that draws it, and
  a program usually loads its models before its renderer's GPU has answered.
  - **Decided.** `GLTFLoader.detectSupport(renderer:)`, three.js' name, tells the loader what a renderer's GPU takes, and a
    file's KTX2 textures are then transcoded from the load on, on the threads `setWorkers` gave it. Where it was not
    called, or the GPU had not answered, a texture keeps its file until the first renderer that draws it, which has it
    transcoded for its own device. So a model with KTX2 textures draws with nothing set up, and one told of its renderer
    has them sooner.
  - **What it costs:** two paths to hold; and `GLTF.imagesPending()` leaves out a texture no renderer has asked for, since
    a loading screen that waited on it and drew nothing would wait for ever.
  - **The peers start at the load, knowing the GPU by then.** three.js' `KTX2Loader` throws "Missing initialization with
    `.detectSupport( renderer )`" (`KTX2Loader.js:392`), and its `GLTFLoader` falls back to the texture's PNG or JPEG where
    it was given none, or throws where the file requires the extension (`GLTFLoader.js:1528-1541`). Bevy makes its glTF
    loader in its plugin's `finish`, after the render device, from `CompressedImageFormatSupport`. Godot's KTX reader asks
    the rendering server, which is there from the start (`texture_loader_ktx.cpp:319-339`).
  - **Rejected.** *Told always*, three.js' way: a program would wait for its GPU before it loads, and one that forgot would
    draw no map. *The first draw always*: a mesh first seen as the camera turns would appear up to half a second late,
    425 ms for FlightHelmet's 15 textures in Chrome, with nothing a program could do about it but draw it early.
- **2026-12-27, built: glTF's KTX2 textures transcoded, IMG-5** (the first two entries of this day above; kama-image
  `1a49acf` to `b686ae4`, its 0.1.4). `image::ktx2::decode`, `request` and `requestOn` give a `TextureData`.
  - **Byte for byte Basis Universal's own reader's and libktx's,** each kind to each format, on files `ktx create` made.
    Every offset and size is checked in kama before the C++ reads one, and 631,863 damaged files decoded, every
    single-bit flip and cut of each, with no trap. Fuzzed under the address and undefined-behaviour sanitizers it read
    UASTC's blocks at an address that was no multiple of 4, as a file inside a GLB is; that is fixed, and nothing more was
    found.
  - **On the web a worker runs the page's own wasm again,** as decided. Where a page can make none, its own thread
    transcodes one file a turn.
  - **Its gate:** 4,552 cases natively, 4,331 and 148 under node, 879 and 226 on a page in both pinned browsers, debug
    and release, and the native and node cases on its floor compiler. **89 mutations:** 80 caught at once, 5 by cases
    added for them, 1 that showed a check made twice, which was dropped, and 3 that change nothing a caller sees.
  - **A fault its own tests could not see, found by the cube's web size.** A program that could ask for a KTX2 and never
    does carried the whole transcoder: the cube, which has no texture file at all, grew 46,254 B after brotli. The JS
    named the transcoder in its `__deps`, which emscripten keeps wherever the call is compiled. The program now hands
    the page the function's address, so the linker drops both together (`b686ae4`), and the gate holds a program that
    never asks beside one that imports none: 85,015 B apart before, 1,204 B since.
  - **On ARM its BC7 differed in 11 cases,** found by its first CI run on macOS (kama-image 52205917134, on `b686ae4`).
    The compiler there fuses a multiply and an add into one rounding, which x86-64's default does not, so the
    transcoder's encoder chose other blocks. The same 11 came out with the same values here once fusing was turned on.
    `328352f` builds the C++ with `-ffp-contract=off`, so every machine writes the same bytes. **0.1.4 is released**
    (`cc62a74`, tagged `v0.1.4`), the owner's Mac having run the whole gate on ARM, and is in the registry.
- **2026-12-27, built: glTF's KTX2 textures drawn, GFX-2** (this day's three answers above; kama-graphics `3a3bc8f`, on
  `@kama/image` 0.1.4). A material's map is drawn from the KTX2 its texture's
  `KHR_texture_basisu` names, and a file that requires the extension loads, where it was refused. FlightHelmet,
  StainedGlassLamp and AnisotropyBarnLamp are drawn from their KTX2 files on every leg here: natively on the 4090 in
  BC7, in both pinned browsers, and on SwiftShader in ASTC and ETC2.
  - **What a program sees.** `GLTFLoader.detectSupport(renderer:)`, and nothing to call for a file to draw. A
    `TextureSource` holds an `Image` or a `TextureData`, each level uploaded as it is, and `Renderer.textureOptions()`
    says what the GPU takes. A cube map, an array or a 3D texture, blocks the device does not take, a size that is not a
    multiple of 4 and rows to be flipped are each refused in words, their meshes not drawn.
  - **Measured on the Linux box**, `--release`, the three models at 768 by 768, from `load()` to every texture drawn, the
    median of nine runs, each way of loading first in three of them:

    | | PNG and JPEG | KTX2, the loader told | KTX2, not told |
    |---|---|---|---|
    | FlightHelmet, native | 851 ms | 411 ms | 394 ms |
    | StainedGlassLamp, native | 773 ms | 202 ms | 204 ms |
    | AnisotropyBarnLamp, native | 233 ms | 132 ms | 133 ms |
    | FlightHelmet, Chrome for Testing 157 | 1,184 ms | 468 ms | 469 ms |
    | FlightHelmet, Firefox 160 | 1,299 ms | 474 ms | 491 ms |

    - **Told or not, the time is the same where the model is drawn at once.** Telling the loader helps what is first drawn
      later: its textures are ready by then.
    - `load()` itself holds a page 103 ms in Chrome where the PNGs held it 1,000, and 70 where they held it 1,149 in
      Firefox. Natively this program gave the loader no threads, so a told load transcodes on its own, 328 ms of
      FlightHelmet's 411; `setWorkers` moves that off it.
    - The browsers' first three runs of the nine shared the machine with another project's gate and took up to three
      times as long, so their medians read a little high. The runs are in `.scratch/ktx-draw/out/`.
    - Beside the same model drawn from PNG and JPEG, FLIP's mean is 0.0105 for FlightHelmet, 0.0073 for StainedGlassLamp
      and 0.0047 for AnisotropyBarnLamp, and within 0.001 of each on SwiftShader. They look the same by eye.
  - **The other 92** are 139 SAME and 53 DEPARTS, the same tally: the three KTX2 models went from refused to loaded, and
    depart only as decided on 2026-12-20, since glTF-Validator reads no `KHR_texture_basisu`.
  - **The cube's web code goes from 228,247 B to 231,261 B,** what any program that draws a texture carries, since what a
    source holds is known only as it runs. The record says where each part is.
  - **Tested:** 62 cases more natively, 1,845, 1,890 in Firefox and 1,930 in Chrome for Testing on SwiftShader, its 23
    goldens matched, debug and release. SwiftShader takes all five formats, so its leg draws each at each of its mip
    levels; the 4090 and lavapipe take BC alone.
  - **Proved by mutation** (`.scratch/kg-tools/`, `ktx2muts.py` and `ktx2webmuts.py`): 78, of the texture, the renderer,
    the loader and the gate's own bound. 62 were caught at once, 14 by cases added or sharpened for them, and 2 showed
    the loader checking twice what refuses the file earlier, so the second check is gone.
  - **The gate gives a browser run the time its build took beside its 300 s.** `kama run` builds the page again first, and
    a debug web build of the tests is about 250 s here, one C file after another (KAMA_GAPS KY-102).
  - **For kyoten:** nothing changes until its next bump. Its engine and its tests check OK on both new trees.
  - **Built and run on kama 0.9.1370 too** (kama-graphics `482d423`, 2026-12-28), where it gave 34 errors, which kept
    0.2.0 out of the registry, publishing checking a package first. kama has since narrowed what an operator may do to
    an operand it only reads, so the shader nodes' 31 two-operand operators take their operands by value, and unary
    minus goes through a pointer, for want of a form that does (KAMA_GAPS KY-103). A scene, a group, a mesh, a camera or
    a light added to itself, refused before as a cycle, now ended the program there, kama trapping a shared value read
    while a call writes it. Each asks first, held by a case and six mutations, all caught.
    - The cube is 232,471 B, 1,210 more, since the new form copies each value a shading formula names. On 0.9.1370 the
      same source is 238,426 B, 5,955 more again, kama's own doing and to be looked into at the bump.
    - **The gate passed whole on the pin:** 1,846 cases natively, 1,891 in Firefox and 1,931 in Chrome for Testing, its
      23 goldens matched, debug and release. On 0.9.1370 it failed on two things alone: the cube's size, whose record is
      the pin's, and Chrome's debug run, stopped by its time limit while another project loaded the machine. Run again
      under a longer one, that leg passed its 1,931 cases and 23 goldens, 47 s in the browser after a build of 373.
- **2026-12-28, the owner: where a mesh's tangents come from when it has none** ("Both (Recommended)"; asked as GFX-2
  reached the normal map, the last map glTF defines that was not drawn). A normal map holds small tilts of the surface,
  and drawing one takes the directions its texture's u and v run in across the surface at each point, the tangent and
  the bitangent. A file may store the tangent at each vertex or leave it out: of the 44 Khronos sample models with a
  normal map kept on this machine, 22 have meshes with none, up to ABeautifulGame's 574,528 triangles.
  - **Decided:** both ways, each where it belongs.
    - **A loaded glTF** gets MikkTSpace tangents at load, for each primitive whose material draws a normal map and which
      has a `NORMAL` and no `TANGENT`, from the coordinate set its normal map reads. That is what glTF says: "When
      tangents are not specified and the material has a normal texture, the tangent vectors are calculated using the
      default MikkTSpace algorithms with the vertex positions, normals (specified or generated as mentioned above), and
      texture coordinates associated with the normal texture" (`Specification.adoc:1824`).
    - **A program's own geometry** with no `tangent` is drawn by three.js r187's estimate, worked out at each pixel from
      how its position and its map's coordinates change across the screen, so a normal map always draws. A program that
      wants MikkTSpace's calls for them, as three.js's `computeMikkTSpaceTangents` is called for.
  - What it costs: load time, 16 bytes a vertex, the vertices split where two faces need different tangents, and a small
    vendored library. Which one, the reference `mikktspace.c` or meshoptimizer's compatible mode, is measured first.
  - What the peers do with no tangents in the file, each read at source:
    - **MikkTSpace at load.** Khronos' Sample Renderer `e7d11c9`: "Generate tangents with Mikktspace which needs normals
      and texcoords as inputs for triangles" (`source/gltf/primitive.js:385`). Bevy `f9a0441`: "Missing vertex tangents
      for {}, computing them using the mikktspace algorithm" (`crates/bevy_gltf/src/loader/mod.rs:910`), where the
      material needs them. Godot `1d0a6fe`, `meshes/ensure_tangents`, on by default: "generate vertex tangents using
      Mikktspace if the input meshes don't have tangent data" (`doc/classes/ResourceImporterScene.xml:63-64`), which it
      now does through meshoptimizer's generator (`scene/resources/surface_tool.cpp:1102`).
    - **Estimated in the shader.** three.js r187 (`src/nodes/accessors/TangentUtils.js`), its MikkTSpace helper called
      by a program; Babylon.js `c1e4ce0` (`bumpFragmentMainFunctions.fx`, `cotangent_frame`); PlayCanvas `c76b6ff`
      (`wgsl/chunks/lit/frag/TBN.js`, `TBN_DERIVATIVES`). All three are one method, thetenthplanet.de/archives/1180.
    - **Lengyel's average over a vertex's triangles.** Filament `e617d5e`: "We considered mikktspace (which thankfully
      has a zlib-style license) but it would require re-indexing (i.e. welding) and is therefore a bit heavyweight"
      (`libs/geometry/src/SurfaceOrientation.cpp:225`). It offers MikkTSpace to a program that asks, "NOTE: Android,
      iOS, Web are not supported" (`libs/gltfio/include/gltfio/AssetLoader.h:46`).
    - **Unity** offers it in its model importer, `ModelImporterTangents.CalculateMikk`: "This algorithm is used by many
      3D modeling packages, normal mapping tools and graphics engines"; which way is its default was not confirmed.
      glTFast `fdb5805` calls Unity's `RecalculateTangents` (`MeshGenerator.cs:524-526`), whose method was not found
      stated.
    - **Unreal** was not read.
  - **Settled with it:**
    - **With tangents, the frame is MikkTSpace's own at each pixel:** the interpolated normal and tangent used as they
      are, the bitangent their cross product there, and only the result made of length 1. Khronos' renderer:
      "MikkTSpace, which glTF prescribes for tangents, requires normal maps to be decoded with the interpolated basis as
      it is, without normalizing each vector" and "normalizing the vectors separately skews the result wherever vertex
      normals diverge across a face, such as on smooth-shaded edges" (`material_info.glsl:180-184`). Bevy and Filament
      do the same. r187 normalizes each and passes the bitangent from the vertices, so this departs from it.
    - **The estimate reads the map's own coordinates,** its channel's through its texture's transform, as r187's WebGL
      renderer does (`normal_fragment_begin.glsl.js`, `vNormalMapUv`). r187's node renderer reads set 0 as it is
      whatever the map reads (`TangentUtils.js`, `const uv = getUV();`), which turns a map on another set wrong.
    - **A mirrored mesh's bitangent is turned with it,** as Bevy, "Multiplying by the sign of the determinant of the 3x3
      model matrix accounts for situations such as negative scaling" (`mesh_functions.wesl:112-114`).
  - **Rejected:** the estimate alone, as three.js, Babylon.js and PlayCanvas, no load time and no memory: it departs
    from what glTF says, and one tangent a triangle can show a baked map's faces and its seams. MikkTSpace alone, as
    Bevy: a program's own geometry would draw no normal map until it asked for tangents.
  - **Not in it:** object-space normal maps, `bumpMap` and a clearcoat's normal map, which stay on their FEATURES rows.
  - **2026-12-28, the owner: meshoptimizer makes them** ("yes, go ahead with meshoptimizer", having asked whether the
    licence was why: it is not, one is zlib and the other MIT). Its generator, `meshopt_generateTangents` of 1.3 in its
    MikkTSpace mode (`meshopt_TangentCompatible`, "same weighting and fallbacks"), against `mikktspace.c`, the
    algorithm's reference, both measured on this machine on the sample models that need them:

    | | `mikktspace.c` | meshoptimizer 1.3 |
    |---|---|---|
    | ABeautifulGame, 574,528 triangles, native | 1,050 ms | 46 ms |
    | the same in wasm, under node | 2,317 ms | 145 ms |
    | ToyCar, native | 133 ms | 14 ms |
    | 32,000 triangles round one vertex, native | 35 s | 0.44 s |
    | its web code after brotli, over a bare allocator | about 13.7 KB | about 6.8 KB |

    - **Why:** the code runs while a game loads. ABeautifulGame's meshes load in about 23 ms without it, so the
      reference is a stall that wants the loader's worker threads, and its largest primitive alone takes 365 ms there.
    - **What it gives up:** the reference is right by definition, and has been used for far longer; this function has
      been stable API only since 1.3 (2026-09-25). It is within 0.05° of the reference at every corner of a triangle
      with area in position and in coordinates, but for 5 corners on slivers, some far off, where an 8-bit normal map's
      own step is about 0.45°. A case holds a mirrored, curved grid to the reference's own numbers, so a later version
      that drifts fails.
    - **Triangles that draw nothing are left out,** those with two corners at one point: meshoptimizer takes 6.4 s over
      16,000 triangles at one point, its one slow case found.
    - The peers: Khronos' Sample Renderer (`libs/mikktspace.js`), Bevy (`bevy_mikktspace`) and three.js' helper
      (`mikktspace.module.js`) call MikkTSpace libraries; Godot calls meshoptimizer's in its other mode, which its
      header says is of better quality and does not match MikkTSpace.
    - **Were tangents made as a game is built,** where time does not matter, the reference would be the choice. No such
      step is planned.
  - **Built, the loader's half** (kama-graphics `536bf7a`, 2026-12-28): a glTF's normal textures are drawn, with their
    `scale`, and a primitive given none has its tangents made as the file loads. `computeMikkTSpaceTangents(geometry:,
    uv:, negateSign:)` is public, as three.js's helper is, for a program's own geometry. Settled as it was built:
    - **A primitive with no normals** is given its faces' own first, no vertex shared, and then tangents, its file's own
      left unread, as glTF says ("The provided tangents are ignored in this case").
    - **Tangents are made from the texture coordinate set the normal map reads.** Primitives of one geometry whose maps
      read one set share it still, and one whose map reads another set is given a geometry of its own.
    - **A vertex is split only where its triangles' tangents differ,** and every attribute goes with it.
    - **A texture whose rows are not flipped, as glTF's, is read green up over a geometry with no tangents too.** r187's
      own loader turns the scale's sign for that (`GLTFLoader.js:3642-3646`), so there the same texture on a program's
      own geometry is lit upside down. Here the material works it from the texture.
    - **meshoptimizer 1.3's generator is vendored,** the 3 files it takes, by `tools/vendor-meshoptimizer.sh`, whose
      `--check` holds them to the release. Its names are compiled under this package's own, so a program that links its
      own meshoptimizer has no clash. Its MIT notice is in `THIRD-PARTY-NOTICES.md`.
    - A page that loads no glTF carries none of it: the cube's web code is 240,416 B, under the drawing half's 240,428.
    - **Seen:** Khronos' NormalTangentTest, which gives no tangents, and NormalTangentMirrorTest, which gives its own,
      under three coloured lights, front and back: every normal-mapped dome is lit as the real one beside it. Chrome for
      Testing and Firefox draw both to the byte as the native build.
    - The other 92 sample models: all 199 of their `/normalTexture` pointers leave `notDrawn()`, nothing else in it
      changes, and their tally stays 139 SAME and 53 DEPARTS, line for line.
    - Held by 1,962 cases natively, 2,009 in Firefox and 2,049 in Chrome for Testing, debug and release. All 43
      mutations are caught, six of them once cases were added or sharpened.
  - **Built, the drawing half** (kama-graphics `83d3def`, `d5802d4` and `b9fd14f`, 2026-12-28): `MeshStandardMaterial`'s
    `normalMap`, `normalScale` and `normalNode`, `normalMap()` for a program's own nodes, and a geometry's `tangent`
    drawn, bound after its texture coordinate sets, so WGSL that reads none is what it was byte for byte. With it r187's
    geometric roughness, put off since GFX-1 until a geometry's normals could vary (§ Decided, its physical model),
    which glTF's have since GFX-2's first part. Settled as it was built:
    - **A texture's transform turns the normal with its image,** as Khronos' renderer (`material_info.glsl`,
      `getTangentFrame`), where r187 does not. Khronos measures the turn at each pixel; here it is worked once on the
      CPU from the matrix, exact where the coordinates are laid with no stretch. An estimated frame needs none, since
      it is read from the coordinates already moved.
    - **Tangents without normals are not read,** as glTF says, and the map is drawn by the estimate. A surface shaded
      flat keeps its mesh's tangents with its face's normal, as r187.
    - **`normalNode` is in world space,** as this renderer lights, where r187's is in view space.
    - **On a back face the whole frame is negated** by tangents, as r187 and Khronos' renderer; by the estimate its
      tangents alone, its normal facing the camera already.
    - **The geometric roughness is 0 on a flat face but for rounding,** where the physical model's decision says 0. A
      face's three equal normals do not interpolate to exactly equal values from one pixel to the next. On SwiftShader
      that moved two texels of `examples/cube`'s golden by one level of 255, both on the border between two levels, and
      with 0.0000001 taken from the term every texel is the golden's again. r187 works the same formula, so nothing is
      taken from it, and the cube's x86-64 golden is redrawn (kama-graphics `de1efc9`). The tests' 23 goldens hold. The
      cube's goldens for WARP and for Apple silicon cannot be drawn on this machine: CI's Windows and macOS legs say
      whether theirs moved, each printing the frame to write if it did.
    - The cube's web code is 784 B more for the roughness and 4,322 B for the normal map, 240,428 B in all: a material
      carries it whether or not it has the map, since a map is set as the program runs.
    - Held by a square whose normals and tangents turn and are of no one length, each centre texel to the frame worked
      in float64 at the exact point its ray meets. All 50 mutations are caught, two after the cases were sharpened: a
      normal that turns inward, and coordinates whose v changes the faster. 1,939 cases natively and 2,024 in Chrome
      for Testing, debug and release.
- **2026-12-28, the owner: the renderer says what it holds on the GPU, each kind by its count and its bytes** ("Per kind
  (Recommended)"; the point left by the mutations of 2026-12-25). `info()` says what the last render did, so what is
  held is unseen: a leak, or a buffer made again each frame, which is how one of `86f922f`'s mutations went uncaught.
  - **Decided:** r187's `info.memory`, under its names (`src/renderers/common/Info.js`): the vertex attributes, the
    index attributes, the storage buffers, the uniform buffers, the textures, the readback buffers and the programs,
    each a count and its bytes; the geometries and the render targets, a count each; and the total of the bytes. A kind
    this library makes none of yet, r187's indirect buffers, joins when it does.
  - **In a call of its own,** `renderer.memory()`, beside `info()`: `RenderInfo` describes one render, and memory is
    what is held now. Nothing that makes a `RenderInfo` changes.
  - **Counted by the library, from what it asks the GPU for,** so it is the same on the web and natively: a browser
    reports nothing. A size is what was asked for, each mip level and each compressed block, where r187 takes 1.333 of
    the first level for mips and 1 byte for a compressed texture. What a driver adds is not in it.
  - What the peers do, each read at source:
    - three.js r187, as above. Its older WebGL renderer counts geometries and textures alone.
    - Godot `1d0a6fe` gives three totals in bytes, `RENDERING_INFO_TEXTURE_MEM_USED`,
      `RENDERING_INFO_BUFFER_MEM_USED` and `RENDERING_INFO_VIDEO_MEM_USED`
      (`doc/classes/RenderingServer.xml:6290-6298`), from its allocator.
    - Bevy `f9a0441` has plugins a program adds: `mesh_allocator_slabs`, `mesh_allocator_slabs_size` and
      `mesh_allocator_allocations`, and a count for each other kind of asset
      (`crates/bevy_render/src/diagnostic/`).
    - wgpu v29.0.1 counts each object it makes and the bytes of its buffers and textures (`wgpu-types/src/counters.rs`),
      where it is built with its `counters` feature, and never in a browser.
    - Unity's page of counters could not be read, and Unreal was not.
  - **Rejected:** three totals, as Godot: less to keep, and they do not say which kind grows. Waiting for FEATURES' GPU
    time per pass and statistics row, of which this is a part.
  - **Built** (kama-graphics `bc22670`, `664c904` and `a3d21e8`, 2026-12-28): `renderer.memory()` gives a `MemoryInfo`,
    its sizes signed, so the difference of two is one. Settled as it was built:
    - **Whatever holds a buffer or a texture keeps what it added beside it,** and gives it back as it is dropped, since
      a geometry, a material or a target is let go with no word to the renderer. What two renderers on one device both
      draw is uploaded once, and counted by the one that uploaded it.
    - **A program's size is its WGSL's,** in bytes: no API tells what a pipeline takes.
    - **What it does not show:** a buffer dropped and made again in its place each frame, since what is held is the same
      before and after. That was one of this entry's two reasons, and it does not answer it. A growing count is what it
      shows.
    - The cube's web code is 2,851 B more. The window's frame at a new size runs natively on Windows alone.
    - Of 33 mutations 31 are caught, three of them after the cases were sharpened, the last by the window's textures
      held to the byte on the web; the other two change nothing a count of what is held can see.
- **2026-12-28, the owner: GFX-2's third part, the scale, and its order** ("Bounds, then culling (Recommended)"; asked
  as the Linux box's next session began, the first of the two questions FIRST-SLICE's Next held for the owner). A flat
  scene's instances are each drawn by a draw of their own, in their slots' order, with nothing left out, sorted or
  merged: 10,000 instances of one box are 20,000 draws, 11 to 12 ms a frame, about 10 of it the CPU's (2026-12-03,
  GFX-21's part 5).
  - **Decided:** the Linux box begins step 15's half in the packages now, beside the Windows box's part 4 and step 14,
    in this order:
    1. a geometry's bounds, then frustum culling on the CPU;
    2. automatic instancing, the draws sorted and a geometry and a material in common drawn as one, with
       `InstancedMesh`;
    3. `@kama/gpu`'s GPU-6 and GPU-7, recommended as one release, asked when it is reached;
    4. GPU time per pass and the renderer's statistics;
    5. `BatchedMesh` and render bundles.
  - **Why:** the first two need `@kama/graphics` alone. kama-graphics' CI takes `@kama/gpu` from the registry, so a
    commit built on GPU-6 or GPU-7 is red there until the owner publishes from the Mac, and both rows in one release
    are one publish. The first two also follow the order a frame runs in, what is gathered, then left out, then sorted,
    then merged, so each step's cases stand on the one before.
  - **What it gives up:** instancing is what moves the measured number, and it comes second. Culling leaves that probe
    as it is, all 10,000 boxes being in view. What bundles and `BatchedMesh` save is measured once instancing has
    merged what repeats.
  - **Set aside:** instancing first; GPU time per pass first, the measurement before what it measures; bundles and
    `BatchedMesh` first.
  - **Begun** (2026-12-29): the claim is kama-graphics `7c80a6c`, pushed once the CI run before it had ended, and the
    first piece is built, the two entries below.
- **2026-12-28, the owner: what a view tests to tell whether an instance is in view** ("sounds like option 1 but we may
  need to test this out later to make sure it is the optimal option?", option 1 being the world box and then the mesh's
  own; asked before any code, GFX-2's third part). To leave out what a camera cannot see, a renderer tests a simple
  shape round each mesh against the six planes of the camera's view. A looser shape is cheaper to test and draws more
  that is out of view. A wall 50 m long and 0.2 m thick shows the three: a sphere round it is 50 m across; a box lined
  up with the world's axes is tight while the wall runs along one and about 35 m by 35 m once it is turned 45°; and the
  mesh's own box, turned with it, stays 50 m by 0.2 m.
  - **Decided:** two tests in turn, on the CPU.
    1. **A box lined up with the world's axes, kept for each instance** in an array of its own, made again when the
       instance moves or its geometry's bounds change, and tested for every instance.
    2. **The mesh's own box turned by the instance's matrix,** tested for those the first leaves.
  - **The shape is the renderer's own:** no API names it, so it changes with no break. **Both tests are measured as
    they are built,** at 10⁴ and 10⁵ instances, and the second stays only if it saves more than it costs (the owner's
    "we may need to test this out").
  - **Why the first:** it is how the engines read run the test. The test reads 24 bytes an instance, where a test
    worked from each instance's matrix reads its 192-byte record and the geometry behind it.
    - Godot `b729a56` keeps `InstanceBounds`, six numbers an instance: "Efficiently store instance bounds. Because
      bounds checking is performed first, keep it separated from data." Its test: "This is not a full SAT check and the
      possibility of false positives exist, but the tradeoff vs performance is still very good"
      (`servers/rendering/renderer_scene_cull.h:202-220`). The box is made when the instance is updated,
      `p_instance->transformed_aabb = new_aabb` (`renderer_scene_cull.cpp:1736-1737`).
    - Filament `e617d5e` keeps each renderable's `WORLD_AABB_CENTER` and `WORLD_AABB_EXTENT` in arrays, the extent
      `abs(shaderWorldRotation) * aabb.halfExtent` (`filament/src/details/Scene.cpp:279-280, 323-329`), and its culler
      tests several at once against the six planes (`filament/src/Culler.cpp:44-178`).
    - Unity's `Renderer.bounds` is "the axis-aligned bounding box fully enclosing the object in world space"
      (docs.unity.com, 6000.7's script reference).
  - **Why the second:** an instance the first test leaves costs two draws, about 1 µs of the CPU by this library's own
    measurement, and the second test is estimated at tens of nanoseconds, to be measured. It is also the shape the
    rungs above test, so a scene draws the same on every rung: Bevy `0c53517`'s compute pass reads each mesh's
    `aabb_center` and `aabb_half_extents` and its matrix, "Do an OBB-based frustum cull"
    (`crates/bevy_pbr/src/render/mesh_preprocess.wesl:204-209`), with no sphere.
  - **The two together are this library's:** the first is Godot's and Filament's, the second Bevy's, and no engine
    read does both on the CPU.
  - **What was first recommended, and why not:** the sphere and then the mesh's own box, nothing kept for an instance,
    as Bevy's CPU path, which makes the sphere from the box and the matrix each frame, "Do quick sphere-based frustum
    culling", then "Do aabb-based frustum culling" (`crates/bevy_camera/src/visibility/mod.rs:832-845`). The owner
    asked: "what is the state of the art best production answer? ... Is A the best answer?" It is not, as it was put:
    it reads every instance's whole record each frame for each view, where the engines above test an array kept for
    the purpose.
  - **Rejected:**
    - the world box alone, as Godot, Filament and Unity: the simplest, and proven. A long mesh turned off the axes is
      drawn while out of view. It is what remains if the second test does not pay;
    - the sphere alone, as three.js r187 `7e89746`: the geometry's sphere moved by the object's matrix, its radius
      times the largest of the matrix's three scales (`src/math/Frustum.js:146-164`, `src/math/Sphere.js:264-267`).
  - **The sphere is not used to cull.** A geometry offers one beside its box all the same, as three.js's does, for a
    program to read.
  - **The rungs above stay as planned** (the owner: "are we planning on offering the GPU solution in the future as
    well?"). Area 4's ladder of 2026-11-11 holds: two-phase occlusion on a depth pyramid in compute, then frustum
    culling in compute, then frustum culling on the CPU. This is the last, the one every device takes, and what it
    measures is what the two above are measured against. They come with the GPU-driven draws (`@kama/graphics`' GFX-7
    and GFX-11).
  - **Settled with it, for the owner to object to:**
    - **Each instance has a switch, on by default,** `frustumCulled`, three.js's name: "When set to `true`, the 3D
      object is honored by view frustum culling" (`src/core/Object3D.js:310-315`). Bevy has `NoFrustumCulling`, Godot
      `instance_set_ignore_culling`, and Filament `culling(bool)`, "Controls frustum culling, true by default"
      (`filament/include/filament/RenderableManager.h:388-393`).
    - **An instance out of view is uploaded and compiled all the same,** so turning the camera stalls nothing.
    - **The far plane is tested where a view has one.** A view made `withInfiniteFar` has five planes.
    - **A view tests in its own cell's space,** as its shader's world space is, so an instance far from the origin is
      left out as exactly as one near it.
  - **Unreal was not read:** its source is not public.
  - **Built** (kama-graphics `24747ce`, 2026-12-29), the first test alone, the second measured and left out. Each view
    leaves out, of its depth prepass and its shaded pass, each instance whose kept box is wholly outside one of its
    camera's planes. `Instance.setFrustumCulled(on:)`, a mesh's `frustumCulled()` and `frustumCulledMut()`, and
    `info().culled`.
    - **Measured** on the Linux box's RTX 4090, natively at `--release`, one view into a 256 by 192 target, boxes of
      12 triangles under `MeshBasicMaterial` scattered over a square at one density, the least of 40 frames
      (`.scratch/cullprobe/` there):

      | A frame | 10⁴ instances | 10⁵ instances |
      |---|---|---|
      | before culling, wherever the camera looks | 4.9 ms | 56.5 ms |
      | all in view | 4.9 ms | 59.2 ms |
      | a sixth in view | 2.2 ms | 22.5 ms |
      | none in view | 1.6 ms | 16.6 ms |

      The test is 7 to 9 ns an instance a view, 0.075 ms at 10⁴ and 0.76 to 0.99 ms at 10⁵, and 2 ns for an instance
      whose `frustumCulled` is off. A `place` is 29 ns where it was 17, for the box it keeps. A frame with all in view
      and every switch off was 58.0 ms in the run that gave 59.2 ms, so a test that leaves nothing out costs about
      1 ms in 58.
    - **The second test does not pay, and is left out by the rule above.** Built and measured beside the first:
      - it cost 0.025 ms at 10⁴ and 0.16 to 0.25 ms at 10⁵, on every instance and not only those that cross a plane,
        since each plane's test must then also say whether the box crosses it;
      - with a sixth in view it left out 10 and 23 more unit boxes turned at random, of 10⁴ and of 10⁵, and 22 and 101
        more boxes 8 long and 0.2 thick at a random yaw;
      - an instance drawn costs 0.42 µs of a frame here, 41.7 ms over 10⁵, so the 101 were worth 0.04 ms against
        0.18 ms.

      What is built is Godot's, Filament's and Unity's test, the world box alone, the alternative this entry kept for
      "if the second test does not pay". A long mesh turned off the axes is drawn while the box around it reaches into
      view.
    - **What that measurement does not hold: the GPU's share.** An instance wrongly drawn runs its vertex stage twice.
      The second test breaks even where that and the CPU's 0.42 µs come to 1.8 to 6.7 µs an instance, which a mesh of
      thousands of vertices may reach and a box of 12 triangles does not. It is measured again once GPU time per pass
      is built, this part's fourth piece, on meshes of real size. No API names the shape, so it returns with no break.
    - **Measured again with the GPU's own times** (2026-12-31, `.scratch/cullprobe2/` on the Linux box, a quiet machine, 30
      frames by turns, two runs within 0.01 ms of each other): the same frame with the instances the second test would
      leave out, and without them. Boxes 0.2 thick at a random yaw, a sixth in view:

      | Instances | Long | Drawn | of them out of view | GPU ms saved, at 3,072 triangles | 10,800 | 40,368 |
      |---|---|---|---|---|---|---|
      | 10⁴ | 8 | 2,214 | 44 | 0.01 of 0.52 | 0.03 of 1.53 | 0.11 of 5.66 |
      | 10⁵ | 8 | 21,071 | 99 | 0.02 of 4.30 | 0.08 of 14.18 | 0.24 of 53.49 |
      | 10⁵ | 40 | 22,571 | 546 | 0.11 of 4.61 | 0.37 of 15.17 | 1.39 of 57.31 |

      It costs the CPU 0.025 ms at 10⁴ and 0.16 to 0.25 at 10⁵. So under 10,000 triangles a mesh it never pays. At 10⁴ it
      breaks even near 10,800 and saves four times its cost at 40,368; at 10⁵ it pays only for the longest boxes, of
      10,800 and more, in frames that already take the GPU 15 ms and up. It never saves more than 2.5 % of the GPU's
      frame. **Recommended, for the owner:** left out on the CPU, and tested in the second rung, where the GPU tests each
      instance's own box, as Bevy's does.
    - **The kept box against none** (the owner's "we may need to test this out"): the geometry's own box turned by the
      matrix, tested on every instance with nothing kept, took 14 to 17 ns an instance a view and left out exactly
      what the two tests together did. Against the kept box's 7 to 9 ns and its 12 ns a `place`, it wins only where
      every instance moves every frame and one view draws them, by about 4 ns an instance. With a second view, as a
      shadow's, or a third of the instances still, the kept box wins.
    - **What is left with nothing drawn:** 16.6 ms at 10⁵ with none in view, 11.5 ms of it gathering each instance's
      draw every frame, 110 ns an instance; and with all in view 23 ms more for the draws. Both are the next piece's,
      instancing.
    - **Settled as it was built, for the owner to object to:**
      - **Culling removes no pixel.** The kept box is worked in float64 and rounded outward, its reach grown by what
        its middle lost to rounding; the planes are taken from the view-projection in float64; and a box that only
        touches a plane is drawn. There is no margin: a box the least a float32 can say outside a plane is left out.
      - **`culled` counts an instance a view would have drawn.** One skipped while its pipelines compile stays in
        `skipped` and `misses`, in view or not, so a program waiting for no miss waits for what is out of view too.
      - **Never left out:** an instance whose `frustumCulled` is off; one whose geometry has no bounds; one whose
        geometry's own box holds nothing, its `min` past its `max` on an axis, or is not finite; and one whose matrix
        is not finite.
      - **A geometry's bounds are read as a render gathers its scene,** by a version the geometry counts, so an edit
        costs one instance's box and an unchanged scene none.
      - **Six planes always.** A view with an infinite far plane has a far row no point is outside, so it is tested
        like the rest and leaves nothing out.
    - **Held by** 34 cases, 25 of the first 30 red on stubs first: each plane, the box as it is placed, cells apart,
      two views, a view's rectangle and its aspect, the switch, the bounds as they change, an oracle of 400 placements
      worked in float64, 200 boxes that cross the near plane by 2⁻³⁰, and a frame of thirteen boxes byte for byte the
      frame drawn with culling off. Of 57 mutations 57 are caught, one of them once a case it asked for was written,
      an instance given another geometry whose bounds are as many edits old. Two more took out a check that a box is
      finite and changed nothing, a comparison with no number being false, so those checks were taken out. The cube's
      web code is 2,639 B more.
- **2026-12-28, the owner: a geometry's bounds are kept right by the library** ("is option 1 the production answer?
  sounds good from what I can tell so far", option 1 being automatic; it is, as below). A geometry's bounds are made
  from its positions. Where a program changes the positions and the bounds stay as they were, a mesh is left out while
  it is in view, with no error.
  - **Decided:** a geometry's bounds are made the first time something asks for them, and made again after its
    positions change, which the geometry already counts. A program may set its own, which then stay until it clears
    them, for a material that moves the vertices in its shader.
  - What the peers do, each read at source:
    - **Kept right by the engine.** Bevy `0c53517`: `calculate_bounds` "Computes and adds an [`Aabb`] component to
      entities with a [`Mesh3d`] component and without a [`NoFrustumCulling`] component", and makes it again where the
      mesh changed, `Or<(AssetChanged<Mesh3d>, Changed<Mesh3d>)>`; `NoAutoAabb` keeps a program's own: "Add this
      component to an entity to prevent its `AABB` from being automatically recomputed"
      (`crates/bevy_camera/src/visibility/mod.rs:551-600`). Godot `b729a56` reads the mesh's box from its storage
      whenever the instance is updated, `mesh_get_aabb`, or the instance's `custom_aabb` where it has one, grown by its
      `extra_margin` (`servers/rendering/renderer_scene_cull.cpp:2029-2090`).
    - **Left to the program after an edit.** three.js r187: "The bounding box is not computed by the engine; it must be
      computed by your app. You may need to recompute the bounding box if the geometry vertices are modified", and of
      the sphere, "The engine automatically computes the bounding sphere when it is needed, e.g., for ray casting or
      view frustum culling. You may need to recompute the bounding sphere if the geometry vertices are modified"
      (`src/core/BufferGeometry.js:639-641, 714-716`). Unity's `Mesh.RecalculateBounds`: "After modifying vertices you
      should call this function to ensure the bounding volume is correct", though assigning `triangles` "automatically
      recalculates the bounding volume". Unity's renderer takes a program's own: "You can override the default bounding
      box by setting your own world space bounding box. This is mostly useful when the renderer uses a shader that does
      custom vertex deformations".
    - **The program's alone.** Filament `e617d5e`: "This is an object-space AABB used for frustum culling. For skinning
      and morphing, this should encompass all possible vertex positions. It is mandatory unless culling is disabled for
      the renderable" (`filament/include/filament/RenderableManager.h:314-322`).
  - **Why:** every property pair of this library marks its owner changed, so bounds that lag their positions cannot be
    written. The other way fails with no word: a mesh that is not there.
  - **Rejected:** made once and made again only when the program asks, as three.js and Unity.
  - **Settled with it, for the owner to object to:**
    - **A glTF geometry's bounds are made from its positions as loaded,** not from the file's `min` and `max`, which a
      file may have wrong: the loader already names one that does, `ACCESSOR_MIN_MISMATCH` and
      `ACCESSOR_MAX_MISMATCH`. The loaders read take the file's: three.js r187's `computeBounds`,
      `const min = accessor.min` (`examples/jsm/loaders/GLTFLoader.js:4825-4826`); Bevy's `position_bounds`, "The
      primitive's `POSITION` bounds in the units of its loaded positions", through gltf-rs's `bounding_box()`, which
      was not read (`crates/bevy_gltf/src/vertex_attributes.rs:424-443`); and Filament's gltfio, "Per the spec, glTF
      models must have valid mix / max annotations for position attributes. If desired, clients can call
      \"recomputeBoundingBoxes()\"" (`libs/gltfio/src/AssetLoader.cpp:1046-1056`).
    - **A program's own bounds are the geometry's,** as three.js's are. A margin for one instance, as Godot's
      `extra_cull_margin`, joins when a program asks.
    - **The names are three.js's,** `boundingBox()` and `boundingSphere()`.
  - **Built** (kama-graphics `ce1c9cc`, 2026-12-29): `Box3` and `Sphere`, a `BufferGeometry`'s `boundingBox()` and
    `boundingSphere()`, `setBoundingBox(box:)` and `clearBoundingBox()`. Settled as it was built:
    - **They are made when the positions are set, not the first time something asks,** as the decision above has it.
      A read is then a `const` one, which a renderer's gather and a loader's caller both are; a load on a worker pays
      for them there, and a frame never does; and they outlast the positions' arrays once those are let go (GFX-23).
      Unity makes its own so: assigning `triangles` "automatically recalculates the bounding volume".
    - **The sphere is centred in the box and reaches the farthest position,** as three.js r187's: "first, find the
      center of the bounding sphere", the box's, then "try to find a boundingSphere with a radius smaller than the
      boundingSphere of the boundingBox: sqrt(3) smaller in the best case" (`src/core/BufferGeometry.js:741-772`). Its
      radius is never rounded below the distance it stands for. Over a program's own box it is that box's, out to
      its corners.
    - **None** with no positions, with none in them, and where a position is not a finite number.
    - **`clone()` carries a program's own box.**
    - 25 cases with no GPU, 19 of them red on stubs first. Of 17 mutations 17 are caught. The cube's web code is
      846 B more.
- **2026-12-29, the owner: how a merged draw finds its instances** ("A list of numbers (Recommended)"; GFX-2's third
  part's second piece, automatic instancing, asked before any code with the two entries below). The draws are sorted by
  pipeline, then material, then mesh, and what shares a mesh and a material is one draw (the owner, 2026-11-11, area 2's
  item 4). One draw covers a run of consecutive instance indices, while the instances that share a mesh sit anywhere in
  the scene's records, and each view shows another part of them.
  - **Decided:** each view writes a list of its visible instances' numbers, 4 bytes each, a run for each draw, and the
    vertex stage looks its record up through it, `objects[shown[instance_index]]`. The records stay where they are.
  - **Why:** at 10⁵ instances in view a list is 0.4 MB a view a frame, where the records copied in draw order are
    19.2 MB. A pass that culls on the GPU writes a list too, so the shader and the records stay as they are when it
    comes. It costs one more read a vertex.
  - What the peers do:
    - **A list of indices.** Unity's BatchRendererGroup: `visibleInstances` is "The indices of visible instances to
      render", and a draw's `visibleOffset` "The index of the element in BatchCullingOutputDrawCommands.visibleInstances
      that matches the first instance in this draw command" (docs.unity.com, 6000.0's script reference). Unreal:
      primitive data is "placed in a scene-wide primitive data buffer called GPUScene and indexed in the shader using
      PrimitiveID", and "PrimitiveId comes from a instance-frequency vertex input stream" (its Mesh Drawing Pipeline
      page, 5.9). three.js r187's `BatchedMesh` writes `indirectArray[ multiDrawCount ] = item.index` for each instance
      in view, every render (`src/objects/BatchedMesh.js:1616-1789`).
    - **The records copied in draw order.** Godot `b729a56` on the CPU, `curr_gpu_ptr[p_render_list][i + p_offset] =
      instance_data` for each element of its sorted list (`render_forward_clustered.cpp:817-895`). Filament `e617d5e`
      on the CPU for what it merged, `stagingData[i] = uboData[instancedIndices[i]]`
      (`filament/src/RenderPass.cpp:360-372`). Bevy `0c53517` in compute: a work item for each instance in a view, its
      `input_index` and its output's, into "A storage area for the buffer data that the GPU compute shader is expected
      to write to" (`crates/bevy_render/src/batching/gpu_preprocessing.rs:278-287, 784-797`).
  - **Rejected:** the records copied; the records kept in draw order, which one view's culling breaks.
  - **Settled with it, for the owner to object to:** the list is a storage buffer in group 0, not an instance-rate vertex
    stream as Unreal's: WebGPU offers 8 vertex buffers by default, and a mesh with normals, colours, four texture
    coordinate sets and tangents fills them.
  - **Built** (kama-graphics `9072790`, 2026-12-29): group 0's binding 5, a storage buffer of the numbers of the records
    a view shows, 4 bytes each, one for each view, made for 64 and doubled as it grows, and counted in
    `Renderer.memory()`. The vertex stage begins `let object = shown[instance];`, and every node that read `object`
    reads it as it did. Every frame is byte for byte what it was.
- **2026-12-29, the owner: the groups a scene draws by are kept from frame to frame** ("Keep them (Recommended)").
  - **Decided:** the instances that draw together are a group, kept by the scene. An instance changes group only when its
    geometry, its material, its mirror or its way while compiling changes, so a frame's work grows with the groups and
    with what is in view, and not with every instance.
  - **Why:** a render gathers every instance's draw again today, 110 ns each and 11.5 ms at 10⁵, with nothing changed
    (2026-12-28's built entry on what a view tests).
  - What the peers do:
    - **Kept.** Bevy: "Each bin contains the entity IDs of instances of that mesh", `prepare_for_new_frame` clears only
      the batch sets and the unbatchable bins' buffer indices, and an entity's bin key is retained "so that, when the
      entity changes, the methods that remove items from bins can quickly find the bin each entity was located in"
      (`crates/bevy_render/src/render_phase/mod.rs:113-166, 1403-1409`). Unreal's cached mesh draw commands: "Drawing
      with these is very efficient, as we simply need to select the appropriate pre-built commands each frame", and
      "Any data that a Mesh Pass Processor reads in AddMeshBatch is a dependency of the cached mesh draw commands".
    - **Built again and sorted every frame.** Godot and Filament, then merged where equal draws are neighbours, which in
      Filament "relies somewhat on luck that \"repeat draws\" are found consecutively"
      (`filament/src/RenderPass.cpp:284-294`), and is off by default. three.js refills its list every render and merges
      nothing itself.
    - Unity's page on its GPU Resident Drawer does not say what it keeps.
  - **What it costs:** a change the groups miss would draw something stale, so each kind of change has a case of its own.
  - **Rejected:** built again and sorted every frame: simpler, with nothing to go stale, and a cost for every instance
    of a scene that stands still.
  - **Settled with it, for the owner to object to:**
    - **The groups are the scene's,** shared by every renderer that draws it, and each renderer keeps its own pipelines
      for them, as it keeps them for each instance today.
    - **The order is the same on every run:** a material and a geometry are numbered as the scene first meets them, and
      the pipeline is the material's own, never its general form's or the stand-in's, so nothing reorders while it
      compiles. Two surfaces at exactly one depth may then show the other of the two than they did, the order having
      been the one the instances were made in.
    - **Materials that differ in their values alone still draw apart,** a bind group each, until a device offers an
      array of textures (area 2's item 4).
  - **Built** (kama-graphics `1cb0a9f`, 2026-12-29). A flat scene keeps its groups by where a geometry's buffers and a
    material's GPU half are, by the mirroring, by the way while compiling, and by whether an instance has a colour of
    its own; a record leaves its group the moment one of them changes and joins its next at the following render. Each
    renderer keeps a pipeline for each group and the order they are drawn in, sorted again only when a group ended or a
    pipeline changed. `info().calls` counts draws, `objects`, `culled`, `skipped`, `general` and `standIn` instances,
    and `triangles` is an `int64`. Settled as it was built:
    - **A flipbook's geometry,** a program's own that hands over other buffers from one frame to the next, moves its
      instances to the group of what it hands over now, found by one comparison a group a render.
    - **A number is let go with the last group that uses it,** so a material no instance draws any more is met anew when
      one does: the order depends on what the scene did, never on an address.
    - **An ended group's place is used again.** No case can see it, since what is lost without it is memory and time:
      over 1,200 frames that each moved all of 2,000 instances to another group, a render took 2.06 ms and the program
      195 MB, and with the reuse taken out 6.26 ms and 728 MB (`.scratch/growth/`).
    - **Measured** by `examples/instances` on the Linux box's RTX 4090, natively at `--release`, the least of 40 frames
      ([research/graphics.md](../research/graphics.md) § 12 holds every line): 100,000 of one box in view take 0.86 ms
      of CPU where they took 59.14, in 2 draws where there were 200,000; 100 boxes and 10 materials, 2.17 ms where
      73.65, in 2,000; and 10,000 that share nothing, where nothing merges, 15.22 ms where 20.86, so a scene instancing
      cannot help is no slower. A box of 3,072 triangles, 614 million a frame, is done on the GPU in 21.39 ms where it
      took 87.02.
    - **What is left on the CPU is what moves.** 100,000 instances placed again every frame take 20.53 ms, where they
      took 80.66, and three fifths of the program's time is each record packed a byte at a time, 192 `add`s an instance,
      found with `perf`. It was so before this work, under the draws. Packing a record whole is recommended before the
      next rung, the owner's to place in the order: a pass that culls on the GPU does not remove it.
    - The cube's web code is 6,322 B more, named function by function in its record.
- **2026-12-29, the owner: an `InstancedMesh`'s instances are full instances of the scene** ("Full instances
  (Recommended)"), as an engine's `Instance`s are, its matrices relative to its node.
  - **Why:** each is left out of a view on its own, so a forest that reaches behind the camera draws the trees in front;
    one mirrored on its own is wound as it should be, where one draw has one winding; and each has its motion. It is the
    convenience over automatic instancing that area 2's item 4 has it as.
  - **What it costs:** 192 bytes each on the GPU, where a matrix is 64, and moving the node places every instance again,
    estimated at 6 ms for 10⁵ when it was asked, to be measured.
  - What the peers do:
    - **Each culled on its own.** Unreal: "ISMs does not have the static hierarchy and so has to cull and LOD each
      instance on the GPU" (its Instanced Static Mesh page, 5.9). Bevy has no such type, every instance an entity.
    - **One object.** three.js r187, whose bounds a program computes again itself; Godot's `MultiMesh`, "every single
      instance will always render (they are spatially indexed as one, for the whole object)"
      (`doc/classes/MultiMesh.xml:9`); Filament, "All instances are culled using the same bounding box" (`RenderableManager.h:614-653`); and Unity's
      `Graphics.RenderMeshInstanced`, "Unity uses the bounds to cull and sort all the instances of this Mesh as a single
      entity".
  - **Rejected:** one object holding its matrices, as three.js: 64 bytes each and one write to move them all, drawn whole
    where any of it is in view, with a vertex stage of its own to keep.
  - **Settled with it, for the owner to object to:** a colour for each, as three.js's `instanceColor` and Godot's
    `use_colors` give, multiplying the material's, in the record's 12 unused bytes, and only a group that has one
    compiles for it; no `needsUpdate` and no call for its bounds; and an index past its count changes nothing and is
    reported.
  - **Built** (kama-graphics `0cd5baf`, 2026-12-29): `InstancedMesh.make(geometry:, material:, count:)`, `setMatrixAt`
    and `getMatrixAt`, `count` and `setCount`, and a mesh's `whileCompiling` and `frustumCulled`. A render places the
    instances set since the last one, or all of them when the node or one above it moved. A lowered count keeps the
    matrices past it, so raising it again draws them where they were. An index past the count is `false` and is printed
    once a mesh until its count is set again.
    - **Moving the node of 100,000 costs 28.61 ms of CPU a frame, not the 6 ms estimated when it was asked.** The
      estimate was for placing them alone, and the packing of the records above is most of the rest. An `InstancedMesh`
      that stands still costs what `one` does, 0.83 ms, and one with a single matrix set each frame 0.83 ms.
  - **A colour for each instance is built** (kama-graphics `834c44b`, 2026-12-29): `InstancedMesh.setColorAt` and
    `getColorAt`, `Instance.setColor` and `color`, and the node `instanceColor()`, in the 12 bytes the record left
    unread after its normal matrix's columns, so a record stays 192 bytes. A material is compiled for instances with
    colours apart, and the WGSL of one whose instances have none is byte for byte what it was. An `InstancedMesh`'s
    first colour makes the others white, so all are still one draw. Over a geometry's vertex colours the two are
    multiplied, as three.js r187 does. The cube's web code is 1,477 B more, since a colour is set at run time and every
    material can take one.
  - **Held by** 102 new cases on every leg, a merged scene's frames byte for byte those of the same scene with a copy of
    each geometry and material for each instance, through 24 rounds of random changes. Of 95 mutations 91 are caught,
    two changed nothing and their code is gone, and two cost time or memory alone, the reuse above and whether an
    `InstancedMesh` has handed each instance its geometry and material, which spares 1.1 ms a render at 100,000.
- **2026-12-29, the owner: instancing is to be the state of the art, reached a rung at a time** ("I want us to be state
  of the art with instancing... I've seen many approaches and we will probably need to do more R&D as we go with this";
  their approval of the plan the rungs were in). Each rung is measured by one tracked benchmark, `@kama/graphics`'
  `examples/instances`, before the next is chosen.
  1. **Now:** the three entries above, on the CPU.
  2. **Culling in compute,** writing the same list and one indirect draw a group, on `@kama/gpu`'s GPU-6 and GPU-7. **It
     moves up from GFX-7** into GFX-2's third part, after those two and before `BatchedMesh` and render bundles, which it
     may leave nothing to save.
  3. **Occlusion,** two passes over a depth pyramid.
  4. **Detail levels,** each instance's picked in the same pass.
  5. **Millions:** a compact instance, and clumps of instances culled before the instances in them, when a scene needs it
     (grass, GFX-13).
  6. **Natively,** one multi-draw over an array of textures, then clusters of triangles (GFX-11).
  - **Why the second moves up:** Bevy 0.16's own table gives its web build GPU transforms and neither GPU culling nor
    multi-draw (bevy.org/news/bevy-0-16), so culling in compute there is past it. Unity tests each object against depth
    of this frame and the last on the GPU (its GPU occlusion culling page, 6000.0).
  - **Why detail levels are a rung and not an extra:** a three.js r186 benchmark of 100,000 plants ran at 20 fps on
    WebGL and WebGPU alike, 606 million triangles a frame (discourse.threejs.org, topic 95719, 2026-10-22). Past a point
    the triangles are the cost, not the draws.
  - **To check when the second is reached:** an indirect draw whose first instance is not 0 needs WebGPU's optional
    `indirect-first-instance`, which MDN does not mark as in every browser; the specification's words were not read.
    Without it, each group's run of the list is bound at an offset.
  - **Checked** (2026-12-30; the sources and their commits are in `.scratch/peers/indirect-2026-12-30/` on the Linux
    box). **Every browser has it, so the second rung may count on it, with the CPU's culling where a device does not:**
    - *The specification:* without the feature, a draw whose `firstInstance` is not zero "will be treated as a no-op",
      so what is lost is a group that silently is not drawn, never an error (gpuweb `375fd01`, `spec/index.bs:13522`).
    - *Chrome,* by Dawn's source at `522bc7a`: always on Direct3D 12 and Metal, and on Vulkan where the device has
      `drawIndirectFirstInstance`. *Safari,* by WebKit's at `b57d5ec`: always. *Firefox:* its source at `17b72f4` maps
      it to wgpu's, and MDN's data still says it does not have it.
    - *Asked of the adapters here,* the pinned Chrome for Testing 157 and Firefox 160 on the RTX 4090 both offer
      `indirect-first-instance` and `timestamp-query`.
    - *A device without it:* Bevy culls on the GPU only where the device has `INDIRECT_FIRST_INSTANCE`, and otherwise
      steps down (`gpu_preprocessing.rs:1632-1668` at `0c53517`). A run bound at an offset is then not needed: a list
      the CPU writes draws the same frame, and is built.
  - **Read for GPU-6, a pass's GPU time:** timestamps are written at a pass's beginning and end, `timestampWrites`, on
    both legs. A browser must reduce their precision, isolated page or not, and a negative difference may come and "can
    safely be discarded" (`spec/index.bs:14886-14905`). A time is known only some frames after its render:
    - *three.js r187:* `trackTimestamp`, off by default; a promise the program awaits resolves the queries and gives the
      total, each pass's kept by name beside it (`WebGPUTimestampQueryPool.js:96-250`).
    - *Unity 6.3:* `FrameTimingManager` "provides results with a set delay of four frames", the whole frame's time, and
      the Profiler has the detail (Manual, Frame timing manager introduction).
    - *Bevy `0c53517`:* `RenderDiagnosticsPlugin`, added by the program, each pass's time by its name in the store all
      its diagnostics are read from (`bevy_render/src/diagnostic/mod.rs`).
    - *Godot `b729a56`:* asked for a viewport, `viewport_set_measure_render_time`, and read as the last frame's; its
      docs warn that a GPU with little to do lowers its clock, so a capped frame reads slower
      (`doc/classes/RenderingServer.xml:4172`).
  - **Read for the second rung, when a scene is culled on the GPU:** Bevy's is "automatically enabled on supported
    hardware", a component on a camera turning it off, which "generally reduces rendering performance"
    (`bevy_render/src/view/mod.rs:911-927`). Unity's GPU Resident Drawer is a setting a project turns on, an object
    leaving it by a component, and its occlusion culling a second one: "If occlusion culling doesn't have a big effect
    on your scene, rendering time might increase" (Manual, Enable GPU occlusion culling in URP).
  - **Read for what is counted once the GPU culls** (2026-12-31; the sources and their commits are in
    `.scratch/peers/counts-2026-12-31/` on the Linux box). Each that says what the GPU left out says it apart from what
    the CPU counted:
    - *Unity* (its Graphics repository at `09e812d`) keeps both for each view, `visibleInstancesOnCPU` beside
      `visibleInstancesOnGPU` and `visiblePrimitivesOnCPU` beside `visiblePrimitivesOnGPU`, the GPU's counted by its
      culling shader and read back later (`GPUResidentDrawerDebug.cs:523-533`, `AsyncGPUReadback.Request` at
      `InstanceCuller.cs:1956`). They are its debugger's and its profiler's, and no program's to read.
    - *Godot* `b729a56` leaves such a draw out of its count: "This does not include primitives rendered via indirect draw
      calls" (`render_forward_clustered.cpp:1146`).
    - *three.js r187* counts what the CPU knows, `instanceCount * ( count / 3 )`, whatever an indirect draw's buffer
      holds (`Info.js`, `update`). *PlayCanvas* `c76b6ff` counts triangles in a debug build alone, by what its draw
      commands say.
    - *Bevy* asks the GPU for its pipeline statistics, `clipper_primitives_out` among them, read back with its times, and
      "On other platforms (Metal, WebGPU, WebGL2) only CPU time will be recorded" (`bevy_render/src/diagnostic/mod.rs`).
      WebGPU's queries are `occlusion` and `timestamp` alone (`spec/index.bs:14856` at gpuweb `375fd01`), so on the web the
      culling shader has to count.
  - **The questions these bring,** the first and the last answered since:
    1. how a program reads a pass's GPU time, being known only some frames later. *Answered* (2026-12-31, below): the
       newest frame the GPU has finished, by its render's number;
    2. what `info()`'s `culled` and `triangles` say once only the GPU knows them;
    3. whether a scene is culled on the GPU always or past a size, which is measured first: 100,000 instances cost the
       CPU 0.9 ms a view;
    4. whether `@kama/gpu` offers multi-draw, which wgpu-native has and the specification does not (Dawn has a feature
       of its own for it). *Answered* (2026-12-30, below): natively, with its GPU-10.
- **2026-12-30, the owner: a record is packed whole before the track's second rung** ("you can start the next session
  with your rec"). A flat scene packs each changed record of 192 bytes a byte at a time, 62 % of the program's time in a
  frame where all 100,000 instances move (research/graphics.md § 12). Culling in compute does not remove it, since a
  moved instance's record goes up either way, so it comes before `@kama/gpu`'s GPU-6 and GPU-7. The rest of the order
  stands. How it is written is the piece's first question.
- **2026-12-30, the owner: a scene keeps each record as the GPU reads it, and no other copy of its matrices** ("if B is
  the better and faster option I say yes on your rec"). The piece's first question, asked with both ways built and
  timed.
  - **Decided:** a record is one typed value, `ObjectRecord`, laid out as WGSL's `Object`, and a flat scene's array of
    them is where an instance's world matrix, its previous one, its normal matrix, its colour, its cell and its flags
    are kept. Placing an instance writes them there, a render packs nothing, and the array goes up as it lies.
  - **A correction to how the question was first put** (FIRST-SLICE, the 2026-12-29 session): kama has a way from an
    array of another type to a `ConstView<uint8>`, and had it on the pin. `@generate(BytesViewable)` proves a plain
    value holds no padding, and a view of an array of such values gives `bytes()`, the same memory with no copy (kama's
    SPEC § The bytes of a plain value; its `tests/bytes_view_arrays.kama`). So no C function, no change to
    `@kama/gpu`'s `writeBuffer` and no unsafe cast is needed. What it lacks is the proof on std::math's own types, so
    the record holds a matrix as 16 floats (KAMA_GAPS KY-108).
  - What the peers do:
    - **The record is the copy kept.** Bevy `0c53517`: a mesh's previous transform is read back out of the buffer that
      goes up, `current_input_buffer.get_unchecked(current_uniform_index).world_from_local`, and the new record set in
      its place, `current_input_buffer.set(current_uniform_index, self.mesh_input_uniform)`
      (`crates/bevy_pbr/src/render/mesh.rs:1602-1611`). three.js r187's `InstancedMesh` keeps its matrices in
      `instanceMatrix`, a `Float32Array` of 16 for each that goes up (`src/objects/InstancedMesh.js:57`).
    - **A record filled again every frame.** Godot `b729a56`: an `InstanceData` made from each element's own transform
      and stored whole, `curr_gpu_ptr[p_render_list][i + p_offset] = instance_data`
      (`render_forward_clustered.cpp:844-895`).
    - None of the three writes a record a byte at a time.
  - **Measured,** 100,000 instances all moving, ms of CPU a frame, the least of 24 frames over 2 or 3 runs taken in
    turn, the calls that place them included, which this moves work into; natively on the Linux box's RTX 4090, and on
    the page in the pinned browsers:

    | | Before | (A) both kept | (B) the record alone |
    |---|---|---|---|
    | natively, `moving` | 23.81 | 7.45 | 6.11 |
    | natively, `node` | 23.95 | 8.38 | 6.31 |
    | Chrome for Testing, `moving` | 33.47 | 7.49 | 6.56 |
    | Chrome for Testing, `node` | 33.44 | 8.77 | 7.27 |
    | Firefox, `moving` | 40.56 | 14.30 | 12.64 |
    | Firefox, `node` | 42.56 | 14.54 | 13.88 |

    An instance's arrays take 205 bytes, where they took 369. A scene that stands still costs what it did, but for one:
    10,000 instances that share nothing, all in view, take 2 to 5 % more, 0.3 to 0.8 ms of about 16, by this change and
    not GFX-27, each timed alone. What it is was not traced (research/graphics.md § 12).
  - **Rejected:** (A), the scene's separate arrays kept and each changed record made whole from them at the render, 1 to
    2 ms slower at 100,000 and holding every matrix twice.
  - **Settled as it was built:** a record's cell and its mirroring are kept a second time, in small arrays beside it. A
    render reads the cell of every instance and the mirroring of every group, moved or not, and reading them out of
    records 192 bytes apart cost 0.6 ms a frame in a scene of 10,000 that share nothing.
  - **Built** in `@kama/graphics` (`334758c`, and `f077dff` for the cases its mutations asked for): `ObjectRecord` in
    `src/object_record.kama`, and `putRecord`, `one`, `packed`, `worlds`, `befores` and `normals` gone from
    `src/scene.kama`. The shaders, the scatter's layout and every golden are as they were.
    - **Test-first:** 13 cases hold a record's 192 bytes to the byte packer it replaces, kept in the test: at the
      identity, mirrored, coloured, moved, in the farthest cells, and 200 of random numbers.
    - **Mutations:** 33. 31 were run first and 29 caught. The two missed were in code this did not change: an instance
      moved in two frames running, whose previous matrix is the first's, and one made in a dropped one's record, at the
      identity until it is placed. Each has a case now, and so has one made in a mirrored one's record; the two were
      caught on them, and so were two more of the same place.
    - **The whole gate passes** on the pin, 0.9.1232, before GFX-27 was laid under it: 2,145 cases natively, 2,192 in
      Firefox and 2,232 in Chrome for Testing, debug and release, every golden held and none redrawn. On kama's newest,
      0.9.1402 (`f32c4511`), every case passes the same, and the cube's web code is 7,515 B over the pin's record.
      **Laid over GFX-27 (`887f7e6`), it passes on the pin again:** 2,170 cases natively, 2,217 in Firefox and 2,257 in
      Chrome for Testing, debug and release.
    - **GFX-27's own debug page ran past its 256 KiB stack in Firefox,** by 928 bytes, reading a glTF file's textures,
      and failed so on CI's macOS job. The tests' cases that need no GPU ran inside the constructor of `Check`, whose
      debug frame is 107 KB, a place for each run it holds. `f73510b` runs them first, in a function of their own; the
      library is as it was.
    - The cube's web code is 250,756 B, 707 B less. In kyoten, whose games held instancing and GFX-27 already
      (`bfd40a6`), and the Mac's sounds after them (`d3f1490`), the hello cube's is 454,295 B, 1,222 less, and fps's
      1,366,806 B, 2,229 less. kyoten took it with GFX-28 (`68a266f`), whose curve gives some of that back.
- **2026-12-30, the owner: textures, step 14's four questions** (KYR-10; the 112th session). Of question 61 they asked
  first "is option A the production answer? what do others do?", and chose it on the answer below; of 62, 63 and 64 each
  option (A), as recommended.
  1. **Question 61, (A): a model's pictures are decoded by the platform, when they are first drawn.** The `Model`
     carries each picture's file as it is, still compressed, with how each texture samples it.
     - **Why:** one slow picture holds up no other file. On the web the browser decodes a JPEG, while a PNG is decoded
       on the page. A KTX2's format is the GPU's to say, which the renderer knows and the loader thread does not. A
       file's bytes are small and plain, so they cross from the loader thread, where no handle may be shared. And the
       background threads (KYR-100) stay with the platform, so the set no longer has to reach the loader thread, which
       that row had left open.
     - **The peers,** read at source on 2026-12-30:

       | Peer | A model's pictures at run time | Like |
       |---|---|---|
       | Filament `4ba9a34` | gltfio hands each picture's bytes to a `TextureProvider` (`ResourceLoader.cpp`, `pushTexture`), which decodes on the engine's job system and uploads as each is in (`StbProvider.cpp`, `Ktx2Provider.cpp`) | (A) |
       | PlayCanvas `c76b6ff` | each is a texture asset of its own, its bytes handed over (`glb-parser.js`, `createImages`), decoded by `createImageBitmap` (`texture/img.js`) | (A) |
       | Babylon.js `5ea8ffc` | the loader gives the texture the bytes, and it loads them (`glTFLoader.pure.ts`, `_createTextureAsync`) | (A) |
       | three.js `88a99ef` | the loader asks `ImageBitmapLoader` for each (`GLTFLoader.js`, `loadImageSource`); a KTX2 goes to web workers once `detectSupport(renderer)` was called (`KTX2Loader.js`) | between |
       | Bevy `dcba428` | decoded inside the model's load, on `IoTaskPool` natively and one after another on the web (`crates/bevy_gltf/src/loader/mod.rs:441-492`), the GPU's compressed formats handed to the loader once the renderer has them (`lib.rs`, `finish`) | (B) |
       | Godot `b729a56`, a glTF read in a running game | decoded as the file is parsed (`modules/gltf/gltf_document.cpp`, `_parse_images`) | (B) |
       | glTFast `fdb5805` | in its import (`GltfImport.cs`); on which thread was not confirmed | (B) |

     - **The other half is the build's.** Godot's importer stores a texture compressed for the GPU, "the default and
       most common compression mode" for 3D by its docs, or as Basis Universal; Unity has a GPU format chosen for each
       platform. Unreal was not confirmed. So a shipped game has little left to decode. A picture made a KTX2 at build
       takes the path (A) builds, and is KYR-102.
     - **Rejected:** (B), decoded on the loader thread into the `Model`: a 2048 by 2048 map is held as 16 MB of pixels,
       each file after it waits, and a KTX2 would have a model's read wait for the GPU, as Bevy's loader is told of it.
  2. **Question 62, (A): six fields, named after `Material`'s own:** `colorTexture`, `normalTexture`,
     `roughnessTexture`, `metallicTexture`, `occlusionTexture` and `emissiveTexture`, each an `Asset<Texture>` written
     as its file's path. They take the place of the one `texture` of the first cut (2026-11-07, item 7).
     - **Each reads its own channel,** as `@kama/graphics`' maps do: roughness the green, metallic the blue and
       occlusion the red. So a set of grey files works, and so does glTF's packed file named in all three.
     - **A map whose number the record does not write is drawn as painted:** `roughness` and `metallic` are then 1, and
       `emissive` white. Each multiplies its map, so `metallic`'s default of 0 would leave a metallic map undrawn, and
       `roughness`'s 0.5 would halve one, neither with a word.
     - **What it costs:** a handle is 4 bytes, so 24 an entity that has a `Material`.
     - **The peers' names,** read at source on 2026-12-30:

       | Peer | Its maps |
       |---|---|
       | Bevy | `base_color_texture`, `metallic_roughness_texture`, `normal_map_texture`, `occlusion_texture`, `emissive_texture` |
       | Godot | `albedo_texture`, `metallic_texture`, `roughness_texture`, `normal_texture`, `ao_texture`, `emission_texture`, `orm_texture` |
       | Unity, URP's Lit | `_BaseMap`, `_MetallicGlossMap`, `_BumpMap`, `_OcclusionMap`, `_EmissionMap` |
       | PlayCanvas | `diffuseMap`, `metalnessMap`, `glossMap`, `normalMap`, `aoMap`, `emissiveMap` |
       | three.js | `map`, `metalnessMap`, `roughnessMap`, `normalMap`, `aoMap`, `emissiveMap` |

     - **Rejected:** (B) glTF's five, roughness and metallic in one packed file, since a set of separate files would be
       packed by hand first; (C) the colour alone, which leaves a wall made in records no relief.
  3. **Question 63, (A): how a texture is laid and sampled is written on the `Material`:** `textureScale` and
     `textureOffset`, `textureWrap`, `Repeat` by default, and `textureFilter`, `Linear` by default or `Nearest`.
     - **One place to look,** and no new kind of record. A material's maps are laid together. A model's own maps keep
       what their file says of each.
     - **The colour space is the field's to say,** sRGB for the colour and the emissive and none for the rest, so no
       record can write it wrong.
     - **The peers:**

       | Peer | Tiling | Wrap and filter | Wraps by default |
       |---|---|---|---|
       | Godot | the material, `uv1_scale` and `uv1_offset` | the material, `texture_repeat` and `texture_filter` | repeated |
       | Bevy | the material, `uv_transform` | the image's load settings | clamped |
       | Unity | the material, `_BaseMap_ST` | the image's import settings | not read |
       | PlayCanvas | the material, each map its own | the texture asset | not read |
       | three.js | the texture | the texture | clamped |
       | Babylon.js | the texture | the texture | not read |

     - **Rejected:** (B) a named texture record, as `sounds` are, a record more before any picture is used; (C) a file
       of settings beside each image, a second place to look for how a wall is drawn.
  4. **Question 64, (A): fps's textures are made by its kit's own Blender script** (`art/scripts/yard_kit.py`), original
     and the same on each run. **Rejected:** (B) CC0 photographs, each file's licence read and kept; (C) generated by
     AI, a provenance row each. Either may still be chosen for a later asset.
  - **Told to the owner with them:** `@kama/graphics` draws no alpha yet, so a cut-out or a see-through material is
    drawn solid, and says so. It is KYR-103, after fps's first weapon.
  - **Built: a model's own pictures drawn** (question 61, and KYR-100; the 112th session), on `@kama/graphics`'
    GFX-27, a `GLTFLoader` that leaves each picture in its file.
    - **The `Model` holds each picture's file and how each texture reads one** (`ModelPicture`, `ModelTexture`), and
      each primitive its maps by their place there, so one picture two materials share is held and decoded once.
    - **`platform::Pictures` is a contract,** and `DecodedPictures` keeps it on `@kama/graphics`' `WorkerThreads`. The
      generated code hands one to the platform only in a game that reads models or names a texture, so any other links
      no decoder.
    - **A mesh is drawn once every picture its material reads is in,** and a frame written to a file waits for them all.
    - **One that does not decode is said once, with its file and its own name,** and is drawn as one white texel, so
      what it paints shows its material's own numbers.
    - **It is said by the last frame too.** A written frame waits for its pictures, so one can be found bad after that
      frame's list was applied: the platform asks again once the frame is drawn. The `meshed` fixture's case found it.
    - **Its pixels are let go once the GPU holds them,** as a model's vertices are.
    - **A file with a normal map and no tangents says so as it is read,** in glTF's own words, and has them made
      (MikkTSpace). Blender writes them with its exporter's `export_tangents`, which is off by default.
  - **Built: textures written in records** (questions 62 and 63; the same session).
    - **`Texture` is an asset kind of the frame tier,** `png jpg jpeg ktx2`, which holds its file and decodes nothing. A
      file is known by its first bytes, so one of another kind is refused as it is read.
    - **It leaves the simulation as a model does** (delivery question 52): `AssetLifetime<K>`, which was
      `ModelLifetime`, hands each file to the platform once something is painted with it, and keeps none, unless the
      game's own code reads textures. One the platform lacks later is read again.
    - **`textureWrap` is `Repeat`, `Clamp` or `Mirror`.** The question named the first alone. `Clamp` draws the edge's
      own texels past it, and `Mirror` draws every other repeat turned about.
    - **"As painted" is applied where records are read** (`content::asPainted`), so a `Material` made in code holds what
      the code wrote. A number written by any layer counts, and for a placement one its prefab writes.
    - **What it costs:** a `Material` is 92 bytes where it was 44. The six handles are the 24 told with question 62, and
      question 63's settings are 24 more, which the question's cost did not say.
  - **Built: fps textured** (question 64; the same session). `yard_kit.py` paints ten pictures, 512 texels square, from
    noise it makes itself, and two runs are byte-identical.
    - **Six are inside the kit's file:** concrete, boards and grain, each grey and multiplied by its material's colour,
      so one picture serves every tone, two normal maps, and how rough paint and steel are. **Four are beside it,** for
      the floor and the blue crate, the engine's own boxes, which the yard's records paint.
    - **The pieces' shapes did not move,** by their bounds and triangle counts, so the player collides with them as
      before.

- **2026-12-30, the owner: Blender's AgX stays the default for now, Khronos's Neutral joins it as a choice, and the
  default is chosen once there are more environments to judge by** (the 112th session, after the FPS demo was shown them
  under five curves: "I think I would need to see it in more situations to judge... I actually like the look of the
  neutral a bit more from these... but I feel like that may be deceiving. It seems like we should be ok to keep it...
  maybe even as the default for now so we should roadmap choosing one when we have more environments to judge. I like
  having more options to compare").
  - **It settles the first publish's open question** (2026-11-17, question 2): `@kama/graphics` stays published with AgX
    on its credit alone. **Neither request for a licence has been sent.** The two drafts wait on this machine, the
    owner's to post (`.scratch/s34/agx/licence-request.md`, `licence-request-sobotka.md`). The package's notices said
    that the author had been asked and that nothing was published before the answer; both were untrue, and are corrected
    (kama-graphics `2665f14`).
  - **Read again at source, 2026-12-30:** EaryChow/AgX_LUT_Gen, EaryChow/AgX, sobotka/AgX and
    sobotka/SB2383-Configuration-Generation still state no licence. three.js and Godot offer AgX and default to no curve
    (`NoToneMapping`, `TONE_MAPPER_LINEAR`). Godot's shader says it is "based off of the script" that makes Blender's
    table, and Filament's, which three.js's comes from, that its matrices are "taken from Blender's implementation",
    naming EaryChow's file.
  - **What was compared:** the demo's view as it is, and with 4 and 16 times the light, and nine colours over 12 stops,
    under Blender's AgX, three.js's AgX, Neutral, ACES and no curve, worked outside the engine from the demo's own
    linear light and held to the engine's frames for the three it has. The sheets and their scripts are in
    `.scratch/s112/agx/` on this machine.
    - **Neutral** keeps a strong colour strong and its darks darker, and a pale wall goes flat white sooner. **Blender's
      AgX** is softer, and the same wall keeps its detail in strong light.
    - **The owner's doubt is right:** nothing in the demo is brighter than 0.53, with no sky, no shadows and no bright
      lamp, so what a curve is for, bringing strong light into range, hardly shows in it. Khronos made Neutral for a
      well-exposed product under grey light.
  - **Neutral is a choice on every camera** (`"toneMapping": "Neutral"`), on `@kama/graphics`' GFX-28 (`d821986`).
  - **The default is KYR-104's,** a row of its own. Changing it is a word in the library's cameras and one in kyoten's
    `Camera`; what changes with it is each game that names no curve.
- **2026-12-30, the owner: queries, indirect draws and render bundles in `@kama/gpu`,** the five answers its GPU-6 and
  GPU-7 were built on, for the track's second rung (2026-12-29, above). Each was recommended.
  1. **One release** holds both rows, so the owner publishes once from the Mac. It was to be 0.2.0, and is **0.1.2**
     (2026-12-31): a program on 0.1.1 needs no change, and what asks for `^0.1.1` takes it as it is, where 0.2.0 would
     have every consumer's range edited, and the engine unbuildable on it until `@kama/graphics` published too
     (KAMA_GAPS KY-109). By Cargo's convention a 0.x version's middle number is for what breaks.
  2. **Multi-draw, and a timestamp inside a pass, come later,** with `@kama/gpu`'s GPU-10, as native device features.
     WebGPU has neither. It answers the track's fourth question, whether `@kama/gpu` offers multi-draw: natively, then.
  3. **One `QuerySet` type,** made with its kind, as WebGPU, webgpu.h and Rust's wgpu have it. A set of the wrong kind is
     a validation error at `finish()`. *Set aside:* a type for each kind, which the compiler would hold and no peer has.
  4. **kama-graphics `b17a7a4`** was pushed.
  5. **A render bundle WebGPU refuses, natively: "Try it out first (Recommended)".** wgpu-native v29 ends the program on
     one, as it is begun and as it is finished. Of 57 bundles tried in C, 38 ended it. So the package records each in a
     pass that never runs, and makes the bundle only if wgpu takes that.
     - *What it costs:* 0.02 ms for a bundle of ten draws and 1.4 for one of 20,000, once each, where a bare one takes
       0.001 and 0.74, and about 1 KB kept for each until the program ends. Executing one costs nothing more. In a browser
       there is no trial.
     - *Set aside:* the package replaying a bundle's commands itself, which loses what a bundle is for; checking some 25
       rules itself; and waiting for wgpu 31, which reports both errors. wgpu-native's PR #659, opened the same day,
       moves to it, and the trial goes with that release.
  - **Built** in `@kama/gpu` (`ed8bf80`, `5b235db`, `54892f5`, and `a89850c` for the fault below), 133 of webgpu.h's 207
    functions where it was 106. Its AGENTS.gpu.md, items 21 to 23, has what was measured and why each is as it is. What a
    renderer built on it must know:
    - **A pass's GPU time is in nanoseconds on every leg.** Chrome rounds each time to 100 microseconds. Natively on Vulkan
      wgpu before 31 can read a pass as taking almost no time on a GPU busy with other work, so many frames are read,
      never one.
    - **Making a set of timestamps natively writes each once,** since resolving one never written hangs an NVIDIA GPU: 0.15
      ms for 2 and about 100 for 4,096. A renderer makes its set once.
    - **An indirect draw whose first instance is not 0 draws nothing without `IndirectFirstInstance`,** and nothing says so,
      so the device must be asked for it.
    - **In Firefox 160 no bundle may be executed in a pass that holds depth or stencil read-only** (its bug 2093100).
    - **A bundle is for draws that stay as they are,** made when they change and never each frame.
  - **Found on the way, and fixed:** natively a render pass whose second colour attachment is a depth view ended the program,
    in the published 0.1.1 too.
- **2026-12-31, the owner: how a program reads what a frame cost the GPU** ("Newest finished frame (Recommended)", "Each
  pass, in order (Recommended)", and "I assume those are production answers"; GFX-2's third part, its fourth piece, and
  the first of the track's questions of 2026-12-30). A frame's GPU time is known only some frames after its render, a
  number of frames nobody promises, so `info()`, which is of the render just made, cannot hold it.
  1. **The newest frame the GPU has finished, with its render's number,** read at any time. Any number of readers read it,
     a stats overlay, dynamic resolution and the benchmark at once, and nothing is taken from another, so it needs no
     limit. Its one weakness is a frame skipped where two finish between two reads. A program that wants a history keeps
     one, the number saying which are new.
     - *Set aside:* a history of the last frames, which needs a size, and whose readers each work out what is new; and a
       request the program waits on, which every reader has to keep going and which still arrives late.
  2. **Each pass in the order it ran,** its kind and its view, and the frame's total. Two views of a split screen stay
     apart, and a pass added later is one entry more and no new field.
     - *Set aside:* one sum a kind, as `memory()` has, which merges the views and changes its type with every new pass.
  - **The peers,** read at source on 2026-12-31 (`.scratch/peers/gpu-time-2026-12-31/` on the Linux box), beside those of
    2026-12-30 (the track, "Read for GPU-6"):

    | Who | Reads | Holds |
    |---|---|---|
    | PlayCanvas `c76b6ff` | the newest, `frameTime` and `passTimings`, and `renderVersion`, the frame they are of: "usually a few frames behind the device, and not every frame reports" (`gpu-profiler.js:162-173`) | each pass in order, and sums by name |
    | Godot `b729a56` | the last frame's, a viewport's | one number |
    | Babylon `5ea8ffc` | a counter each result is added to, one frame measured at a time (`webgpuTimestampQuery.ts:80-104`) | one number, and a counter a render target |
    | Filament `a1fca7f` | `getFrameInfoHistory(historySize = 1)`, at most `getMaxFrameHistorySize()`, each with its `frameId` (`Renderer.h:92-131`) | one number a frame |
    | Unity 6.3 | "a set delay of four frames" | one number a frame |
    | three.js r187 | a promise, `resolveTimestampsAsync` | each pass by name, and the last frame's sum |
    | Bevy `0c53517` | a store of named diagnostics | each pass by its path |
  - **Settled with them, for the owner to object to:**
    - **Off by default,** as in three.js, Godot, Bevy, PlayCanvas and Babylon, and turned on and off at any time, under
      three.js's name, `trackTimestamp`. Turned off there is no time to read at once, and a frame still on its way never
      comes back as one, as PlayCanvas drops what an earlier session asked.
    - **The total is a span, from the first pass's beginning to the last one's end, and never a sum.** PlayCanvas's reason:
      on tile-based GPUs, "Apple Silicon is one well known example", a pass's vertices run beside the last one's
      fragments, so a sum "massively overestimates the real frame cost" (`webgpu-query-set.js:119-136`). Unity's is a span
      too. Three.js adds up.
    - **An end before its beginning is 0,** as PlayCanvas clamps it: WebGPU says it may happen. **A pass whose two times are
      both 0 was never written,** and is out of the total: Babylon found that Metal leaves out an empty compute pass and
      writes neither (`webgpuTimestampQuery.ts:140-142`).
    - **A renderer that asks for its own GPU asks for timestamps wherever the adapter has them,** so the switch works at any
      time. Natively that costs a device nothing more: wgpu 29 makes its shader that turns ticks into nanoseconds by the
      instance's flag and the clock's period, whether or not the device has the feature
      (`wgpu-core/src/timestamp_normalization/mod.rs`, `TimestampNormalizer::new`). A device without them says so once, as
      it is turned on, and draws every frame as before.
  - **Built** (kama-graphics `789147f`, 2026-12-31, on `@kama/gpu` 0.1.2): `trackTimestampMut()`, `supportsTimestamp()` and
    `gpuTimes()`, a `GpuTimes` of `render()`, `nanos()` and `passes()`; and `info()` gains `render`. The passes are the
    records' scatter; a view's depth prepass, shaded pass, tone-mapped resolve and output pass; the window's fill; and a
    window read's pass onto it. `clear(target:)` is no render and is not timed.
    - **What reading the sources changed.** A set of queries is used again each frame, and WebGPU's `resolveQuerySet`
      hands back "the value of querySet at queryIndex", so a pass that writes no time hands back the frame before's, not
      the 0 Babylon saw in a fresh set, and would stretch the total over both frames. So a pass is out of the total
      where either time is 0, where both are what its queries held after the frame before, or where either has every bit
      set, Metal's `MTLCounterErrorValue`, "a sentinel value for an entry in a counter sample buffer that indicates the
      entry's data is invalid" (Apple's Metal reference). WebGPU asks for as much: "Applications must handle arbitrary
      timestamp results" (its § Timestamp Query). No GPU here leaves a pass out, so the case drives the timer alone and
      never begins a pass it was told of.
    - **Queries come in sets of 64,** 32 passes, one more made when a frame first needs it, so there is no most a frame
      may have, and none is made again. Natively making a set writes each of its queries once, about 100 ms for the
      4,096 WebGPU allows. Each frame on its way has a read-back buffer of its own, used again, counted in `memory()`.
    - **Turned off, the timer is let go whole,** its sets, its buffers and the frames on their way with it.
    - **On the web a player's Chrome rounds each time to 100 microseconds;** the pinned runs do not. Chromium turns the
      rounding on at its safe level alone (`webgpu_decoder_impl.cc:1558` at 157.0.8103.50), and `--enable-unsafe-webgpu`,
      which those runs pass, is not that level. Firefox 160 gave times finer than that too.
    - **What it costs a frame:** nothing while it is off, the middle difference from `d821986` over 33 views 0.00 ms, six
      runs of each by turns, and about 0.01 ms of the CPU while it is on (research/graphics.md § 12, 2026-12-31, with
      what each scene takes the GPU). On a page a run of a few hundred frames
      is needed, as an idle GPU lowers its clock.
    - **Natively a Mac has none for now.** `@kama/gpu` 0.1.2 as published (`069f1a9`) offers no timestamps there, since wgpu
      reads them before the GPU has written them (its #11237; kama-gpu's AGENTS.gpu.md item 24, GPU-22): on kyoten's Mac Mini
      42 of 100 passes read 0. `supportsTimestamp()` is false there and every frame is drawn as before, held here by
      the native tests on a `@kama/gpu` that hides them, 2,189 cases. Chrome's times on a Mac are right. Firefox's
      WebGPU is wgpu's, so there a pass can take 0 or a wrong time, and its leg on macOS is held to that by name
      (`--raced-times`, kama-graphics `2d332e1`), so the day Firefox waits the case fails and the flag goes.
    - **Its web code is 4,032 B of the cube's 255,227,** 800 of them `@kama/gpu` 0.1.2's own, so 3,232 for the times. It is
      in every program that draws, as a program turns it on as it runs.
    - **Held by** 58 cases, 3 of them in the window, and 87 mutations, 6 of them run in a browser, each caught, two once a
      case was sharpened. One case had three frames on their way at once, and on a fast GPU had one, since a renderer
      reads what has come as it renders, so it now drives the timer alone; and nothing tried a render with no pass to
      time, then off.
- **2027-01-01, the owner: what the audit against three.js r188 changes** ("yes to all three", to the three questions as
  recommended; research/graphics.md § 13 is the audit). Each is `@kama/graphics`' work, and waits for KYR-107.
  - **Ambient light reflects, as three.js r188's does.** The package was held to r187, under which a metal lit by ambient
    light alone is black; r188's gives back what it reflects. Both releases were drawn here and agree with their formulas
    within 0.002 (§ 13's table). What it takes:
    - `PhysicalLightingModel.indirect`'s specular part: the scene's ambient irradiance over π, times the lobe's single and
      multiple scattering at the surface's own reflectance, r188's `indirectRadiance` under an `AmbientLight`;
    - its occlusion, r188's `multiBounceOcclusion` of the diffuse part and of the specular part's own occlusion.

    An even light is the same from every side, so no image is needed, and an environment's joins it with GFX-3. **It moves
    pictures:** the goldens that hold a lit surface under ambient light, and kyoten's, whose default makeup sets an ambient
    light of 0.5, so the hello cube's and the FPS demo's are expected to. Each is looked at before it is written again.
    `MeshBasicMaterial` is the same in both releases. New work is matched to r188 from here on.
  - **Each thing the audit found in no row gets one in FEATURES.md,** 15 of them, planned. Unseen, they would have stayed
    missing under rows that say built.
  - **What every three.js program uses first comes before the culling in compute and before the product viewer,** as a
    slice of its own. None of it waited on another: it was in no slice.
  - **Settled with them, for the owner to object to:**
    - the slice's example is a `gallery`: every shape, moving, one of several materials and one blended;
    - its order: the ambient light; `visible` and the node helpers; the shapes; several materials a mesh; blending, with
      GFX-2's transparency; the shader functions and the slots; a geometry changed in place; then what the cube's rows
      left in no slice, ACES and Reinhard, SMAA and FXAA, and bump maps;
    - Gaussian splats, WebP and AVIF images, and copies between textures are rows a program asks for, in no slice.
  - **Built: ambient light reflected and occluded as r188 has it** (kama-graphics `3d51e85` and `a479fc4`, 2027-01-01,
    on the branch `gfx-30`, off `gpu-11-linux`): GFX-30's first part, in `PhysicalLightingModel.indirect`, so in every `MeshStandardMaterial`.
    - **What a surface reflects:** the radiance times what a dielectric's lobe and a metal's reflect, mixed by the metalness,
      r188's `EnvironmentBRDF_MultiScattering` now one shader function for both. A metal under ambient light alone, black
      before, shows its colour.
    - **Its occlusion:** the diffused part's through `multiBounceOcclusion`, and the reflected part's own, by its angle and
      roughness, through the same. So a light surface darkens less in its crevices than a dark one.
    - **What a model is handed gained two members,** and a program's own model that reads neither is unchanged:
      `IndirectInputs.radiance(direction:, roughness:)`, the light arriving along a direction, which for an ambient light is
      the same from every side, so an environment's image and a hemisphere light join there; and `occluded()`.
      `reflectedDirection` and `environmentBrdfMultiScattering` are public, for such a model to use them.
    - **Two things differ from r188, each where its formula gives no answer a surface can have:**
      - the average reflectance is held at 1. The two are the same up to a colour of 1. Past it r188's sum of bounces runs
        away: a rough metal facing the camera reflects 15.45 times the light at a colour of 1.5, without end near 1.55, and
        −2.48 times it at 2. Held, it gives 1.5 and 2.0;
      - the specular occlusion raises no number below 0 to a power, which WGSL does not define. An `aoMapIntensity` above 1
        makes one.
    - **The occlusion's arithmetic is left out where a material gives none.** r188 writes it always, and it comes to between
      1 and 1.0001.
    - **Seven pictures moved and no other:** `light-ambient`, `light-units`, `material-standard`, `material-unlit`'s lit
      box, `exposure`, `nodes-override` and the cube's, each looked at. SwiftShader's are written; WARP's and the cube's
      arm64 one wait for the Windows box and the Mac (FIRST-SLICE § Where it stands' Next, item 4), so until then those
      goldens are red there, and the cube's native run on Linux, which is compared with WARP's.
    - **What it costs:** 2,947 B of the cube's web code, 265,192 B to 268,139 B on one machine, in every program with a
      `MeshStandardMaterial`, its occlusion's functions among it. On the RTX 4090, a lit box filling 8192 by 8192 with no
      multisampling: the shaded pass took 0.657 ms where it took 0.588, and 0.784 where it took 0.599 with an occlusion,
      so about 0.009 and 0.023 ms of a 4K frame. At 4K with 4x the two took the same, 0.12 ms, the samples' writing hiding
      it. `examples/instances` was to be timed and draws unlit materials alone, which this leaves as they were.
    - **Held by** a float64 reference that agrees with what r188 itself drew here on 13 surfaces within 0.0002, and the
      drawn cases on it, 17 red before the change; and 45 mutations, each caught, three once a case was added (`a479fc4`):
      - a reflectance at grazing other than 1, which the library never asks for and a program may;
      - an occluded black surface, never darkened below its occlusion;
      - the number raised to a power held at 0, held in the WGSL: a power of a number below 0 is undefined, and no GPU here
        shows it in a picture.
    - **Checked:** natively on the 4090 and lavapipe, and in the pinned Chrome for Testing and Firefox, debug and release;
      on kama 0.10.0 (`13895f30`) natively; and the 92 sample models, 139 SAME and 53 DEPARTS as before.
- **2027-01-02, the owner: how a program goes through a model, and what `userData` holds** (each asked "is that the
  production answer?", told yes with its limits, and approved with the session's plan; then, of what a kind's loop hands
  out, "is that the production grade kama solution?", told no, and "The handle, as a stopgap"). GFX-30's second part,
  in `@kama/graphics`.
  - **Going through a tree is a loop under three.js's names,** `foreach (… in model.traverse())`, where three.js takes a
    callback, and a loop for each kind hands a node out as that kind. Unity's `GetComponentsInChildren<T>`, Godot's
    `find_children`, Babylon's `getChildMeshes` and a Bevy query each find nodes by kind so.
    - **What a kind's loop hands out is a handle used as the mesh it is, and it is a stopgap:** `foreach (FoundMut<Mesh> m
      in model.meshesMut())`, and `Found<Mesh>` from `meshes()`. It keeps its node alive, may be kept past the loop, and goes
      where a function takes a `ref Mesh`. Inside is a raw pointer to the mesh, the library's own.
    - **What replaces it is a `Shared<Mesh>`,** which C++'s `dynamic_pointer_cast` and Rust's `Rc::downcast` give of a base's
      handle. kama cannot make one of a `Shared<Object3D>`, and what it has scheduled, KR-314, answers a borrow, so the
      handle is asked for beside it (KY-14). Then each loop names `Shared<Mesh>` in place of `FoundMut<Mesh>`, a breaking change
      the compiler points at.
    - **Passed over:** the plan's `foreach (ref Mesh m in model.meshesMut())`, which kama refuses, as a loop lends a `ref` only
      over what has a place of its own. Two lines do it, `MeshList all = model.meshesMut();` and then the loop
      (`.scratch/gfx30b/lend/lend.kama`), and need no change later, but a mesh found so cannot be kept, as a program does that
      finds one at load and moves it each frame. And waiting for kama, which has no date.
  - **`userData` holds a JSON value,** std's `JsonValue`, filled from a glTF file's `extras`, as three.js's and Godot's do.
    **Typed data is kept in the program's own table, by the node's `id`,** never used again, as Bevy and Filament key
    theirs by entity. Proved: a program that never calls `userData` carries none of the JSON code, the cube's wasm being
    868,124 B with those methods emptied and without.
  - **Settled with them, for the owner to object to:**
    - `clone()` copies the children too, as three.js's, and shares geometries and materials (the owner, 2026-11-11);
      `cloneWithoutChildren()` is three.js's `clone( false )`, the package having no default parameters;
    - the world-space helpers read where things are now, `lookAt` and `rotateOnWorldAxis` with them, which read the last
      render's before, wrong for a node just moved or never drawn;
    - a tree changed inside a loop over it is safe. three.js's `traverse` throws when its callback takes a child out (run
      on r188);
    - r188's own copy of a node's name in `userData.name` is left out, as `name()` is there; its `pivot`, its `added` and
      `removed` events, `layers` and `renderOrder`, and hiding by a material are left out too, each in the SPEC.
  - **Built** (kama-graphics `1e77bbf`, on the branch `gfx-30`): `visible`; `parent`, `removeFromParent`, `clear`, `attach`, `clone`; `traverse`,
    `traverseVisible`, `traverseAncestors` and six loops by kind; the world-space helpers; the moves along an axis; `up`, `id`
    and `userData`; and the loader's `extras`, for what becomes a node.
    - **A hidden node gives its records up,** as a removed one does, so what is hidden costs a view nothing. Its world
      matrix is kept.
    - **For a node held only as a `Shared<Object3D>`** there are `addTo`, `attachTo` and `cloneOf`, as kama has no method on
      a contract that knows its handle (KR-395's step 3). `NodePart.add` went with it, and `add` is called on a handle, never
      on a `ref Group`: two changes a program meets, in the CHANGELOG.
    - **What it costs,** on this box, release: 48 B a node, 272 for a `Group`; making 10,000 nodes 0.88 ms where it took
      0.78; drawing 10,000 that stand still, and moving all of them, as before. Hiding or showing all 10,000 and drawing:
      1.7 ms. Going through 10,000 takes 0.22 ms, or 0.23 by kind; copying them 2.2 ms. The cube's web code is 1,380 B
      more, 268,490 B to 269,870, and 270,328 on kama 0.10.0, the branch's pin.
    - **Held by** 42 new cases, every number r188's own, run under node, the loader's `extras` against r188's `GLTFLoader` on
      the same file, and `visible` by frames: each kind of node hidden in turn, byte for byte the scene without it. And by
      96 mutations, each caught, 13 of them once a case was sharpened: what a flattened node or parent does to `lookAt`,
      `attach` and a direction; a copy's `userData`, world matrix, quaternion and lens; a node taken out of a read-only
      loop; a child held only as an `Object3D` finding itself; an instance set again once shown; and a node drawn after an
      unchanged hidden one.
    - **Checked:** natively on the 4090 and lavapipe, and in the pinned Chrome for Testing and Firefox, debug and release;
      natively on kama 0.10.0 (`13895f30`), and on 0.10.23 (`07fb8906d`) with `@kama/gpu`'s callbacks mended (FIRST-SLICE § The
      Linux box); the 92 sample models, 139 SAME and 53 DEPARTS as before; and the package's whole gate, red for the cube's
      picture of WARP's alone, which its first part waits on.
