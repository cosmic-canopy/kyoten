# Components: how a game holds state and behaviour

**Status:** every question is decided: 1–7 on 2026-11-05; 8 on 2026-11-06 (required components, what is promised,
the handle, with question 7's hello cube revised and how a world is divided) and 2026-11-07 (part b, the spellings
and names); and 9, added at question 2, on 2026-11-07. The *Decided* entries keep the words they were written in
("system" for a processor until 2026-11-07); [../REFERENCE.md](../REFERENCE.md) has today's.
- **Question 1:** B built on A, with a table of chunks per (zone, prefab) and side stores for components gained at run
  time.
- **Question 2:** a component is a plain value, with all four kinds of data on day one, and world data is not a
  component.
- **Question 3:** the vocabulary, a system as a function plus its record, two declared modes for reading other
  entities, queued structural changes, engine modules written like a game's systems, and the layers.
- **Question 4:** the engine promises the order, removal is swap-and-pop, randomness is keyed, and combined results
  fold in chunk order.
- **Question 5:** a component is a kama type plus its record, records take the type's own format, and prefabs that
  share an archetype share generated code, so data alone can add a prefab.
- **Question 6:** every store has a ceiling from a budget record, reserved up front or committed chunk by chunk, so the
  footprint is computed and shown. A full budget refuses by default, and nothing large travels on the stack.
- **Question 7,** with ai-first-api question 1 and rendering question 3: the hello cube is records plus one system, in at
  most 20 non-blank lines and seven concepts. Defaults are records, actions are generated fields, and bindings are
  records of their own.
- **Question 8, in part (2026-11-06):** required components. Any component may require others; one with defaults is
  added at build time, one without must be listed, and the mapping is shown and can be queried. Then part a: from
  1.0.0 the promise covers what a game touches, and nothing is frozen before; the handle is 8 bytes, a slot and a
  generation; records name entities by string; a lookup answers here, gone or unloaded.
- **Question 7, revised (2026-11-06):** actions belong to a player, not to the world. The cube names the player that
  drives it, and a scene places it instead of a start zone, so the hello cube has eight concepts.
- **How a world is divided (2026-11-06),** the owner's model, without a question of its own: one active scene, zones
  in a grid loaded by rings, flat layers as the unit of loading and memory, and nested groups as switches.
- **Question 8 part b (2026-11-07), which decides question 8:** the generator reads a system's signature from the compiler, a parameter's
  meaning comes from its type alone, and `const ref Time time` replaces `float32 dt`. The generator's output is split
  into files and not committed. Systems are free functions named by their kama path (`towers::fire`), and a singleton
  is now a world component. Then the vocabulary: a **module** (engine or game) is one kama module, a **processor** is
  what this doc called a system, "system" is retired, and the generator refuses a module `static`. What a processor
  takes is decided, with `Send<C>` and a random key's `nth(n:)`. Records that describe code are written, beside it,
  as `src/<module>/*.records.json`, and content records sit under `content/`. The content records are written, with
  prefab variants, `main` as the default layer, a prefab naming its layer, and zone files only where something is
  authored, within a scene's bounds. The generator's naming rule is decided, a bare "layer" is a scene's layer, the
  engine's levels of code are tiers, and a content layer is in full a content database priority level. A create
  queue creates its prefab's family. The day-one engine components are Transform (on std::math, with a quaternion),
  Mesh, Material, Camera, Light and Actions, with the world components Time and Environment.
- **Question 9 (2026-11-07), world data, in three rounds:** a position is a zone and a `float32` offset from its
  centre; cells in sections, encoded by the engine, in world stores that belong to layers; the world generator, never
  recorded; changed sections saved whole, read-only layers never saved; destruction as cell edits and pre-fractured
  prefabs; derived data rebuilt, never saved.

Every question in this doc is decided. The model's picture and vocabulary are gathered in
[../REFERENCE.md](../REFERENCE.md).

## What the vision asks

- **A general-purpose, component-based architecture.** Component-driven is the ideal.
- **Clean patterns each game uses**; the engine does not hard-code game systems.
- **Easy to use correctly, and high performance**, across parallel phases ([frame-phases.md](frame-phases.md)).
- **Learn from Unity's growth** (the owner, 2026-11-01). Unity succeeded, and grew in phases, from its component-based
  design. kyoten takes different approaches but can learn from that model. KYR-3 is the research.
- **Start from the peers' code, and move toward generic and component-driven** (the owner, 2026-11-01;
  [architecture.md](architecture.md) § Decided).
- **Generic up front, with strong abstractions for the systems and phases** (the owner, 2026-11-02; architecture.md
  question 1): "each phase has its own components that can be written", likened to Unity's generic scene graph with
  MonoBehaviours composed on it per game, "and there may be some lessons we learn from that NOT to do". The aim is "as
  optimal as possible while being flexible and generic".
- **Every game type**, with an FPS likely the first, and "on par or better than Godot, Unity, or Unreal" (the owner,
  2026-11-04; [../VISION.md](../VISION.md)). KYR-58 stress-tested the model against each kind of game before question
  1 ([../research/game-types.md](../research/game-types.md), below).
- **Parallel work proven by the compiler** ([frame-phases.md](frame-phases.md) § Decided, question 6, 2026-11-04).
  Component types are then known at build time, so question 1 is between options A and B. **The owner's leaning**
  (2026-11-04): "B built on A with C internal storage when possible", meaning a world generated from records, whose
  generated code is A's, with ECS-shaped storage (chunks) inside it. It became question 1's decision (2026-11-05,
  *Decided*).
- **Budgets per element, per zone** (the owner, 2026-11-04; [../VISION.md](../VISION.md)): "each zone of a level can
  only have N number of X creatures and N number of bullets in flight", so a runtime footprint can be calculated and
  allocated up front, or at least in very controlled steps. This is input to question 6.
  - **Where machines simulate together, the budget matches** (the owner, 2026-11-04, on KYR-58's G1): "I agree that
    multiplayer would have to match the budget... I would assume that can be negotiated during matchmaking if needed."

## What already exists

- **Neither peer has an ECS** ([../research/peer-games.md](../research/peer-games.md) § 3).
  - **friendly-fire-department:** one `sim::World` resource, dense fixed-capacity arrays (`FixedArray`,
    `InlineArray`), systems as index-order loops in the phase methods. The order is the RNG stream, so it is a rule.
    No event lists in the world, because every field is hashed and serialized.
  - **the-mallow-man:** one plain-data `Round` value with pooled arrays and counts. Presentation reads it as
    `const ref`. Physics objects are plain-data handles (`BodyId`) owned by one `PhysicsWorld`.
  - **What hurt:** large values on the stack (a 205,880 B frame in the-mallow-man, the 64 KB wasm stack in FFD), and
    per-file visibility that kept one game's round lifecycle in an 11,108-line file.
- **kama's building blocks** ([../research/kama-for-engines.md](../research/kama-for-engines.md)): `SlotMap`,
  `DynamicArray`, `View`, contract bounds that monomorphize to direct calls, `@generate(Serializable)`. **No capturing
  closures** (a system is a functor contract: a resource implementing a contract), no overloading or default
  parameters, and module statics are per isolate. `scope` proves disjoint `ref` field borrows, which is what can make a
  phase's parallel work compiler-checked.
- **KYR-3's comparison** ([../research/component-models.md](../research/component-models.md)): Unity's phases and its
  peers, probes of kama 0.9.803, one subsection of its § 5 per question here, and three coherent options (A, a typed
  world with written phases; B, that world generated from project-database records; C, an engine-owned archetype ECS).
  Two of its probes became kama gaps: KY-4 (a `SlotMap` reloaded through serde reuses slots in a different order;
  fixed in kama 0.9.809) and KY-5 (two `spawn`s cannot share a read-only borrow).
- **KYR-58's stress test** ([../research/game-types.md](../research/game-types.md), 2026-11-04): thirteen kinds of
  game, from the FPS to rhythm games, run on paper against the decided frame model, options A and B with chunk
  storage, and per-zone budgets.
  - **No kind was found that the model cannot express.** The conditions gather into fourteen findings, G1–G14.
  - **For question 1:** A and B are the same at run time, and authoring scale favours B (G2, G11). Chunk storage per
    (zone, prefab), at budget capacity, joins budgets, snapshots and kama's data-parallel proof (G3, G7, G14). It
    still needs an answer for adding a component at run time.
  - **For question 2:** components are plain values, so a world can be copied and restored (G3), and some keep a
    declared history deeper than interpolation's two samples (G4).
  - **For question 6:**
    - a simulation budget is a game rule, and Output's budgets vary per machine (G1);
    - budgets are data, kept per scope (a zone, a player, a match), with a stated rule for when one is full (G2);
    - a zone is the unit of loading, budgets and coordinates (G7).
  - **Probed on 0.9.845:** stores sized at start-up in one `Arena`, then a `@noheap` step and a `@noheap` snapshot into
    a second block. It ran.

## The questions

1. **ECS, or not?** *(Decided 2026-11-05, below.)* Archetype ECS (entities as ids, components in per-archetype
   tables, queries), sparse-set ECS, or FFD's shape (one owner of dense arrays, systems as ordered methods) made
   general. Which gives the vision's "component-based" with the least machinery and the best fit to kama (no closures,
   contract bounds, `scope`'s disjointness proof)?
2. **What is a component?** *(Decided 2026-11-05, below.)* A plain `type value` (copyable, serializable, hashable field
   by field), always? How does a component that owns memory (a mesh, a path) fit?
3. **What is a system?** *(Decided 2026-11-05, below.)* A functor contract (`implements System`) with a phase and a
   rate, registered by the game? How does it declare what it reads and writes, so the scheduler can run disjoint
   systems in parallel and kama can check it?
4. **Determinism.** *(Decided 2026-11-05, below.)* Iteration order is part of the simulation (FFD). Does the
   component store guarantee a stable, specified order?
5. **Records and components.** *(Decided 2026-11-05, below.)* A project-database record ([project-database.md](project-database.md)) defines an
   entity or prefab: is there a one-to-one mapping from record schema to component type, generated by serde?
6. **Scale and storage.** *(Decided 2026-11-05, below.)* Fixed capacities (FFD, the-mallow-man: predictable, `@noheap`-friendly) or growable stores?
   How are large components kept off the stack (the KM-29 lesson)?
7. **The prototype path.** *(Decided 2026-11-05, below.)* A Three.js-style prototype wants "make a cube, give it a spin". What is the shortest correct
   spelling in the component model ([ai-first-api.md](ai-first-api.md))?
8. **Growing in phases.** *(Decided: required components and part a on 2026-11-06, and part b, the spellings and
   names, on 2026-11-07, below.)* Unity's component model grew in phases (KYR-3). Which parts of kyoten's model must be right
   on day one, because changing them later would break every game, and which can arrive later without that?
9. **World data.** *(Added 2026-11-05 at question 2. Decided 2026-11-07 in three rounds, below.)* Some data belongs to space, not to an entity: a voxel world, a
   heightfield, a destruction state, a generated region. Question 2 puts it in world stores of cells, keyed by
   coordinate within a zone (G7). The questions are:
   - **The cell's format:** *(decided 2026-11-07, round 2: the game the cell, the engine the encoding)* dense,
     palette or sparse, and who chooses it. Minecraft's sections are 16×16×16 blocks,
     each with its own palette and packed indices of at least 4 bits.
   - **How cells stream** in and out with their zone *(decided 2026-11-07, round 2: with their layer)*. *(Zones load by rings around streaming sources and views since
     2026-11-06, § Decided.)*
   - **Procedural generation:** *(decided 2026-11-07, round 2: the world generator)* a generator fills cells from a
     seed and rules, off the simulation as streaming is, and
     its result enters at Input's hand-off, recorded (G12).
   - **How cells are saved:** *(decided, round 3: a changed section whole; an untouched one regenerates)* whole, or only the edits over a cell that can be regenerated. The second needs
     generation that is bit-identical on every platform, which is replay-and-determinism's to settle.
   - **How destruction divides:** *(decided, round 3: cell edits, pre-fractured prefabs, visual debris on Output)*
     pre-fractured pieces as entities (Unreal Chaos's geometry collections), or cut at
     run time into world data or an entity's owned data.
   - **What presentation derives:** *(decided, round 3: per changed section, by Output; derived data is never
     saved)* meshes built from voxels, and terrain LOD. These are never saved (G8).
   - **Saving by layer** *(decided, round 3: `"readOnly": true`; added 2026-11-07, the owner: "if you have a terrain layer that CAN NOT be deformed it would
     not take up space in a save but dynamic layers would? I assume that may go question 9 edits?")*. A save already
     skips drawn-only layers. *Proposed:* a simulated layer may be declared unchanging. Processors read it but never
     write it: the generated loops leave its tables out of every writing processor, and no queue may create, destroy,
     gain or lose in it. It then reloads from content and the generator and is never saved. A world store that
     cannot be edited, such as terrain that cannot be deformed, is the same case. Dynamic layers and stores save per
     touched zone, whole or as edits.
   - **Coordinates in a very large world** *(added 2026-11-05, the owner's thought exercise; decided 2026-11-07,
     below: a zone and a `float32` offset from its centre)*. Far from the origin a
     `float32` loses precision: about 1 m per step at 10⁷ m (Box3D,
     [large worlds](https://box2d.org/documentation3d/large-worlds.html)). G7 already makes the zone the unit of
     coordinates.
     - *Proposed:* a position is a whole-number zone coordinate plus a `float32` offset inside the zone. An entity
       crossing a boundary is rebased by a whole number of zones, which can be made exact and so stays deterministic
       (to prove in the design).
     - **Physics runs in a cluster's frame:** the zones around what is simulated, with at least 8 zones around a corner
       of cubed zones, or 4 on a flat world (the owner's count). The cluster rebases when its centre zone changes, and a
       server keeps one cluster per group of nearby players.
     - **Output draws relative to the camera,** as Box3D keeps "a draw origin near the camera", so the GPU sees small
       floats.
     - **The alternative:** doubles for the absolute position only, and floats inside, as Box3D and Unreal 5's
       [Large World Coordinates](https://dev.epicgames.com/documentation/en-us/unreal-engine/large-world-coordinates-in-unreal-engine-5)
       do. Box3D measures it at "a few percent, not the 2x of an all-double build".

   KYR-50 (AI-generated worlds) would fill the same stores.

## Decided

- **2026-11-05, the owner: B built on A, with a table of chunks per (zone, prefab) and side stores for components
  gained at run time (question 1).** The owner's leaning was "B built on A with C internal storage when possible"
  (2026-11-04). The recommendation made it concrete, and the owner took it: "Yes I like your recommendation so far".
  - **The world is generated from records, as code a person could write.**
    - Records declare the components, the prefabs and the systems. A kyoten generator writes the world type, its stores
      and its phase methods as plain kama (option A's code), which the compiler checks like any other.
    - **The game writes system bodies, and a body's signature is its stated access.**
      `fn void integrate(ref Pos p, const ref Vel v, float32 dt)` writes `Pos` and reads `Vel`. The generator runs it
      on every prefab that has both. The match is made at build time, so there is no run-time query matching and no
      type erasure.
    - **A game may write a store or a system by hand** beside the generated ones (a voxel grid, say), as under A.
  - **From option C it takes the storage, not the run time.** Each prefab is an archetype, fixed when the game is
    built. *(Refined at question 5: each archetype is fixed when the game is built, and a prefab of an archetype the
    build has can be added as data.)* There is no component registry, and no run-time queries or scheduler: frame-phases question 6 ruled those
    out. In C, giving an entity a component moves it to another archetype's table. Here a prefab's table never changes
    shape, so a component gained at run time lives in a side store.
  - **A table** holds one prefab in one zone. It is the budget ÷ N chunks, rounded up, allocated once when the zone
    loads and never grown. *(Refined at question 6: that is the default. A table may opt in to committing its chunks
    one at a time, up to the same ceiling.)* *(Refined 2026-11-06 with scenes, zones and layers: a table holds one
    prefab in one zone and one layer.)*
  - **A chunk** is a plain value holding up to N entities of that prefab: one array per component, plus a count of
    live entities, packed at the front.
    - **It is the unit of three things:** parallel work (a worker takes whole chunks), a snapshot (a copy of the
      chunks, G3) and a budget (a zone's soldier budget is a number of chunks, G2 and G7).
    - **An entity's handle reaches it through a lookup** (handle → table, chunk, slot), because removing an entity can
      move another one within its chunk.
  - **A side store** holds one component type that an entity of any prefab can gain or lose while running: Burning,
    Stunned, a quest marker.
    - It is a sparse set: the values packed together, each with its owner's handle, plus an index from handle to slot.
      Its capacity is its own budget.
    - **A system over the side store alone** (ticking down Burning's timer) runs in parallel over its packed values.
    - **A system that writes a table through a side store's handles runs serially.** Burning writing the soldier's
      `Hp` reaches the soldier through its handle, and kama cannot prove those writes land on different soldiers (the
      family of [../KAMA_GAPS.md](../KAMA_GAPS.md) KY-15). The other spelling writes a damage store, which a later
      system over the table applies in parallel.
  - **Later, without breaking games: a flag column.** A prefab that knows it may gain a component can hold it as a
    column in its chunk with an on/off flag. These are Unity's enableable components, which "don't create structural
    changes", count as absent while off, and are "ideal for states that you expect to change often and unpredictably"
    ([manual](https://docs.unity3d.com/Packages/com.unity.entities@1.0/manual/components-enableable-intro.html)). Its
    work stays parallel, at the cost of memory in every chunk. It would be a per-component choice in the records, as
    Bevy's storage is. System bodies do not change, so it can arrive later.
  - **The evidence: probes on kama 0.9.845, re-run on 0.9.850.**
    - **Across the chunks of one table:** `parallel_for (ref SoldierChunk c in this.chunks, workers: cpuCount())`,
      with the chunk a `type value` whose columns are `InlineArray<Pos>#(128)` and so on. It checks.
    - **Across tables:** one task per table in a `scope` (soldiers and crates). It checks. One soldier stepped twice by
      0.5 moved from 0 to 2.0 and regenerated to `hp` 2, and `kama run` exited 0.
    - **Not across two systems of one table.** Two spawns on `this.soldiers`, for systems over different components,
      are refused: *"two children in this `scope` borrow overlapping places (`this.soldiers` and `this.soldiers`)"*.
      So the generator fuses the systems that do not conflict into one pass per chunk, and the parallel work comes from
      the chunks. In Unity a job over several components is written as one by hand. Here the generator does it.
    - **A snapshot copies the chunks**, as values.
    - **KY-13 stays out of sight.** A spawn takes one argument, so the step's `dt` rides in the generated table.
    - **An arena-backed table can be split with `parallel_for` but not handed to a task**, because
      `BumpAllocator` is not `Sendable` (KY-17, filed 2026-11-04, on 0.9.850). Until kama closes it, each table takes
      one allocation when its zone loads, which still keeps allocation up front and controlled.
  - **Precedent: every piece exists elsewhere.**
    - **Prefab tables of fixed-size chunks:** Unity Entities' archetype chunks are 16 KiB, holding at most 128
      entities
      ([archetypes](https://docs.unity3d.com/Packages/com.unity.entities%401.4/manual/concepts-archetypes.html)),
      and Unreal Mass sets a chunk size per archetype
      ([Mass](https://dev.epicgames.com/documentation/unreal-engine/overview-of-mass-entity-in-unreal-engine)).
    - **Archetypes fixed at build time, with fixed capacity:** gecs (Rust, 0.3.0) needs "all archetypes to be known and
      declared at compile-time", "precompiles all queries", and with fixed capacities "will perform zero allocations
      after startup". Its stated limit is the one side stores answer: "adding or removing components from entities at
      runtime isn't currently possible" ([README](https://docs.rs/crate/gecs/latest/source/README.md)).
    - **The loop generated from a system's signature:** in Unity, an `IJobEntity` whose `Execute(ref A, in B)` takes
      `ref` for read-write and `in` for read-only triggers source generation of a chunk job, with its query inferred
      from the parameters
      ([IJobEntity](https://docs.unity.com/en-us/engine/7000.0/script-reference/unity/entities/ijobentity.md)).
    - **Side stores beside tables:** Bevy stores components in tables by default, with an opt-in sparse set per
      component that gives "fast addition and removal of components, but slower iteration"
      ([StorageType](https://docs.rs/bevy/0.13.1/bevy/ecs/component/enum.StorageType.html)).
    - **A schedule built at compile time from declared access:** ecst (C++14, experimental, shown at C++Now 2016)
      builds its dependency graph at compile time from each system's declared reads and writes. It has the probe's
      two kinds of parallel work, systems side by side and one system split across threads
      ([ecst](https://www.github.com/vittorioromeo/ecst)).
    - **What kyoten adds is the compiler's check of the access.** Unity, Bevy, flecs, Mass and EnTT check it at run time
      or not at all ([../research/component-models.md](../research/component-models.md)). ecst is the nearest, and
      whether it holds a system's body to its declaration was not checked.
  - **What it costs:**
    - a generator to build and keep, and a build step on every schema change;
    - errors in generated code, which the generator must map back to the records that caused them;
    - the generator's output becomes a day-one commitment (question 8);
    - a new component type needs a rebuild, until KY-14 (a typed way back from an erased store) and KY-15 (parts of a
      container chosen at run time) close;
    - the handle's lookup, and the serial rule for systems that write tables through side stores.
  - **Left to the later questions:**
    - **question 2:** what a component may hold, and how one that owns memory fits;
    - **question 3:** how a system declares its phase, rate and access in its record, and how a system over a side store
      states its access;
    - **question 4:** removal inside a chunk (swap-and-pop moves the last entity into the gap, so order changes; a
      tombstone leaves a hole) and the order a side store is iterated in;
    - **question 5:** how records map to components, prefabs and systems, beside project-database question 11;
    - **question 6:**
      - N, as a count like 128 or a byte size like Unity's 16 KiB;
      - side-store capacities, and what happens when a store is full;
      - the matched budgets of a match (G1, the owner's matchmaking note);
      - chunks kept in their table's heap block, never on the stack (the KM-29 lesson);
    - **question 7:** the shortest prototype on this shape;
    - **question 8:** the handle's form, and which parts of the generated output are a day-one commitment.
  - **Considered:**
    - **A, written by hand.** It has the least machinery. But the world and its phase methods grow with every component,
      and per-file visibility pushes them into one file (FFD's 11,108 lines). And there are no records for agents to
      edit.
    - **B on A, with one sparse store per component type** (EnTT's shape, and KYR-3's `Store<T>`). Adding a component
      at run time is easy everywhere. But data-parallel work over two components cannot be proven (KY-15), and a budget
      maps to a component type rather than to a (zone, prefab).
    - **C, an engine-owned archetype ECS.** Ruled out by frame-phases question 6, since its parallel work goes through
      an `UnsafePtr` seam the compiler cannot check.
- **2026-11-05, the owner: a component is a plain value, all four kinds of data are on day one, and world data is not a
  component (question 2).**
  - **The owner's words:**
    - "Kinds 1-4 and world data isn't a component and add question 9."
    - On deferring kind 4, which was first recommended: "In general Kind 4 sounds like something people will want so I
      don't think we can simply 'wait' for someone to ask for it... Kyoten is a general purpose engine. procedural
      generated worlds are a major thing I want to handle as well."
    - On the first recommendation's reason: "Noheap is an opt in choice btw." So `@noheap` binds only a game that opts
      in, and that game picks kinds that do not allocate.
  - **A component is a plain `type value`**: copyable, serializable, and hashable field by field. Each one sits in a
    chunk, and the data around it comes in four kinds:

    | Kind | Example | Where it lives | Snapshot | Parallel work |
    |---|---|---|---|---|
    | **1. Fixed data** | position, health | a field of the component | copied with the chunk | across chunks |
    | **2. Bounded lists** | a path of up to 16 waypoints, inventory slots, G4's history ring | `InlineDynamicArray<T>#(N)` inside the component | copied with the chunk | across chunks |
    | **3. Shared read-only data** | a mesh, a clip, a navmesh, a dialogue table | an asset store loaded with the zone and unchanged while it runs; the component holds a `Handle` | the handle only | within one table; across tables once KY-5 or KY-18 closes |
    | **4. Owned per-entity data** | a long path found at run time, a script's state, a mesh being cut | owned by the chunk, which becomes a resource | a deep copy (`copy`) | across chunks, and a worker may grow it |

    *(Kind 3 made exact 2026-12-19: a component holds an asset as `Asset<K>`, typed by the file's kind, which records
    write as the file's path, and a processor reads it through the kind's store; [content-delivery-tool.md](content-delivery-tool.md)
    § Decided, 2026-12-19, question 17.)*

  - **A chunk owns memory only when its prefab needs it.** A prefab with kind-4 data, or a list that may spill, gets a
    `type resource` chunk, and the generator writes its methods and its `copy` constructor. Every other chunk stays a
    plain value, which copies with no allocation.
  - **Each bounded list states its rule for when it is full**: refuse, or spill past N into the chunk's own memory, which
    is how Unity's dynamic buffers behave. This is G2's stated rule for a full budget, applied to a list. The default is
    question 6's.
  - **The generator gives saved fields fixed widths** (`int32`, `int64`). kama refuses to serialize an `isize`, since it
    is 8 bytes natively and 4 on wasm, and fixed widths keep native and web saves identical.
  - **World data goes in world stores of cells**, keyed by coordinate within a zone. A voxel world, a heightfield or a
    destruction state belongs to space, not to an entity. Each cell owns its memory, as a resource chunk does, so work
    splits by cell with the same proof. Question 9 was added for its design.
  - **Physics already works this way.** Jolt owns its world, and a component holds a body id, as the-mallow-man's `BodyId`
    does.
  - **The evidence: probes on kama 0.9.850, re-run on 0.9.852** (after 0.9.851, KR-323, tightened what a `parallel_for`
    body may capture):
    - **Kind 2.** A 128-entity value chunk whose component holds an `InlineDynamicArray<Waypoint>#(16)` is stepped by
      `parallel_for` with the right result. `InlineDynamicArray` zeroes every place it vacates, so equal lists are equal
      bytes, and the world hash can hash a chunk directly.
    - **Kind 3.**
      - Within one table it works: every worker of one `parallel_for` reads a `const ref` asset parameter.
      - Across two tasks it is refused. Two `spawn`s reading `this.path` are refused (KY-5).
      - `Shared<immutable T>` works only for a `string`'s bytes, since an `immutable` type cannot hold an array, not even
        an `InlineArray` (KY-18, filed 2026-11-05).
    - **Kind 4.** A `type resource` chunk owning a `DynamicArray`, in a `FixedArray` of chunks, is split by
      `parallel_for`, and each worker grows its chunk's array (exit 37, as expected). Its snapshot is `copy` of the
      table: stepped twice afterwards, the live table reads 39 and the snapshot still reads 35.
    - **What kama refuses, and why the kinds are shaped this way:**
      - a `type value` that owns heap memory: "a `value` owns nothing, but … transitively owns a resource — declare it
        `type resource`";
      - a resource column inside a value chunk;
      - a `parallel_for` body touching `this`: "pass the data in as a local".
  - **Precedent:**
    - **Kind 2 and the spill rule:** Unity's dynamic buffers hold up to a set capacity inline in the chunk, then move to
      the heap ([manual](https://docs.unity3d.com/Packages/com.unity.entities@1.2/manual/components-buffer-introducing.html)).
      Unity's course warns that every access after the move is a cache miss
      ([DOTS best practices](https://learn.unity.com/course/dots-best-practices/unit/part-3-implementation-and-optimization/tutorial/part-3-3-minimizing-cache-misses)).
    - **Kind 3:** Unity's blob assets are "immutable binary data… you can access them safely in parallel", referenced
      from a component ([blob assets](https://docs.unity3d.com/Packages/com.unity.entities@6.6/manual/blob-assets-concept.html)).
    - **World stores:** Minecraft's chunk columns of 16×16×16 sections, each with its own palette
      ([chunk format](https://wiki.vg/Chunk_Format)).
    - **Pre-fractured destruction:** Unreal Chaos's geometry collections, a tree of fracture levels joined by a
      connection graph whose links break past a set impulse
      ([destruction](https://dev.epicgames.com/documentation/unreal-engine/destruction-overview)).
  - **What it costs:**
    - A resource chunk's snapshot allocates and grows with the data. This weighs on rollback games, which can keep to
      kinds 1–3.
    - Two chunk shapes for the generator to write, value and resource.
    - Kind 3 across tables waits on KY-5 or KY-18. Until then, the tables that read one asset run in one task, and each
      table's chunks still split across workers.
  - **Left to the later questions:**
    - **question 6:** the default rule for a full list, and how kind-4 memory draws on a zone's budget;
    - **question 9:** world stores.
  - **Considered:**
    - **(a) Always a plain value, with kind 4 deferred until a game asks** (the first recommendation). The owner refused
      it: a general-purpose engine cannot wait for kind 4, and the reason given, `@noheap`, binds only games that opt in.
    - **(b) Values, plus components that own memory kept in their own store outside the chunks.** It is flexible, but its
      work is serial like a side store's. The resource chunk gives the same data with the parallel proof intact.
- **2026-11-05, the owner: question 3, choices 1, 4, 5 and 6.** Choices 2 (what a system is made of) and 3 (how a
  system reads other entities) are still open. The picture and the vocabulary are in [../REFERENCE.md](../REFERENCE.md).
  - **The owner's words:**
    - on the vocabulary: "1. yes";
    - on queued structural changes: "4. Your spawn and despawning seems good";
    - on engine modules: "5. I assume your read here is solid";
    - on the layers: "6. so far this sounds good".
  - **Under it all, the owner's frame:** "Ideally the engine doesn't need to change much to develop a game. Much of the
    game development process work is done in the 'game' repo." A game's records, system bodies and generated world
    are in its own repository. A game changes engine behaviour by layering its records over the engine's (the project
    database's layers), never by editing the engine.
  - **Choice 1, the vocabulary.**
    - **System** means a function over components plus the record that schedules it, as Unity, Bevy and flecs use the
      word.
    - **Engine module** means one area of the engine: input, render, audio, net, physics or UI.
    - **"Subsystem" is retired.** frame-phases.md and architecture.md are reworded once question 3 closes. Until then,
      [../REFERENCE.md](../REFERENCE.md) maps the old wording.
  - **Choice 4, structural changes.**
    - A system that spawns, despawns, or makes an entity gain or lose a component queues a command.
    - Commands apply at the end of their phase, sorted by chunk, so the order never depends on which thread recorded
      them.
    - A full budget refuses the command there, which is G2's stated rule.
    - **Precedent:** Unity's command buffers play back sorted by a sort key, and its docs give the chunk's index as one
      that is "consistent regardless of scheduling"
      ([playback](https://docs.unity3d.com/Packages/com.unity.entities@1.3/manual/systems-entity-command-buffer-playback.html)).
      Unity's docs add that sorting "can have an impact on performance, so some projects may choose to accept
      non-determinism". kyoten always sorts, since its world hash requires it.
  - **Choice 5, engine modules are written the way a game's systems are.**
    - An engine module publishes its components (in the world layer), its records and its system bodies.
    - The generator reads the engine's records together with the game's, so render's extraction is scheduled in Output
      like any system, and the engine never names a game's world type.
    - A module's long-lived state (the GPU device, the physics world while Jolt is its backend) is a singleton that the
      module owns.
    - `run` reaches the generated world through one contract, the `World` contract. *Probed on 0.9.852:* a system
      generic over a contract the generated world implements splits the world's chunks with `parallel_for`, through a
      `ref`-returning contract method, and reads them through a `const` one (exit 128, as expected).
    - **Why:** the scheduler sees an engine system's access the way it sees a game's. Agents and humans learn one way
      to write a system. And a borrowed backend sits behind records and components, so replacing Jolt with kyoten's own
      solver changes no game (the owner's own-systems direction, [../SPIKE.md](../SPIKE.md) § Standing direction).
    - **Considered:** engine modules as hand-written services that the world calls, as Godot's servers are *(not
      re-checked here)*. Their access would be invisible to the scheduler, and each module would need its own bridge to
      every game's generated world.
  - **Choice 6, the layers.** Architecture question 2's draft holds, with two additions. Each layer imports only the
    layers above it:
    1. **frame:** the phases, the clock, the scheduler, the input record, the `World` contract and `run`;
    2. **world:** the engine's component types; the table, chunk, side-store, command and lookup types; and the
       contracts of published queries;
    3. **one module per engine module:** input, render, audio, net, physics, UI. Each has its records, bodies and
       singletons, and imports frame, world and its own library;
    4. **the agent surface:** it reads every module, and no module imports it.

    **The generated world lives in the game's package**, not in the engine.
  - **Found while preparing the question, on 0.9.852:**
    - **KY-20.** A `parallel_for` body may read the container it splits by `ref`. *Probed:* three runs read a counter
      mid-count ([../KAMA_GAPS.md](../KAMA_GAPS.md)). *(Fixed in kama KR-333: refused on 0.9.857, 2026-11-07.)*
    - **Reading the previous step's snapshot checks, and is sound** (exit 3).
    - **Reading this step's values works in parallel when writes are staged.** The system writes its output to a
      staging store beside the table, and a pass at the end of its group copies it in. kama proves it, since the table
      is only read and the staging store is what is split (exit 7, as expected).
  - **Choices 2 and 3 followed the same day, below.**
- **2026-11-05, the owner: question 3's choices 2 and 3, which close question 3.** "All sounds good... I take your
  recommendations yes."
  - **Choice 2: a system is a function plus its record, and any state it keeps is a singleton.**
    - **The parts:** the record holds what Unity puts in a system's attributes (phase, group, order, rate,
      iterations), and the function is its `OnUpdate`. State kept between steps (an AI cache, a timer, a physics world)
      is a singleton store, declared in the record and passed in by `ref` like any store.
    - **The owner's reading, confirmed:** "your function plus a record would act as an object as the record stores
      metadata". The difference from Unity's system object is where the state lives.
    - **Why:** the state is part of the world. It is saved, snapshotted, rolled back, hashed and budgeted, and its
      access is proven like any other store's. A field on a system object would sit outside all of that, and outside
      the scheduler's view *(reasoning; Unity's docs not checked on this point)*.
    - **What it costs:** a system has three parts to look at, which the schedule view and the editor show as one. Setup
      and teardown need a spelling. *Proposed:* a singleton's initial value comes from its record, and systems may run
      when a zone loads or unloads.
    - **Considered:** a system object with its own fields, as Unity's `ISystem` and `SystemBase` have, with lifecycle
      hooks (`OnCreate`, `OnDestroy`). It is familiar, and everything sits in one place.
  - **Choice 3: a system that reads other entities declares one of two modes.** The scheduler never chooses the mode,
    so a system sees the same values whether its group runs serially or in parallel. That keeps frame-phases question
    5's rule that serial and parallel runs hash alike, and it answers the owner's question about drift.
    - **The previous step, the default.** The system sees other entities as they were at the end of the last step,
      through a snapshot of the columns it reads. It may also write what it reads, as flocking reads old velocities and
      writes new ones. It always runs in parallel and needs no order against writers. It costs one step of latency and
      the snapshot's memory. *Probed:* it checks, and is sound (exit 3).
    - **This step.** The system sees other entities' current values. It runs after whatever writes them, which the
      no-conflict check enforces, and it may not write what it reads. When its group runs in parallel the generator
      stages its writes and copies them in at the group's end; when serial, it writes in place. Since it never reads
      what it writes, the two give the same result. *Probed:* the staged form checks and gives the right value (exit 7).
    - **The owner's aim:** "I definitely want to have as much parallelism as we can". Both modes run in parallel, and
      the default needs no ordering at all.
    - **Considered:**
      - **Unity's live reads through `ComponentLookup`**, checked by its safety system at run time
        ([ComponentLookup](https://docs.unity3d.com/Packages/com.unity.entities@1.3/api/Unity.Entities.ComponentLookup-1.html)).
        It gives current values with no snapshot or staging. But the check sees only code paths that run, a reader
        still waits for its writers, and kama cannot prove it: KY-20 is that read.
      - **A serial system reading the live world without declaring it,** which was first proposed. The owner asked
        whether it drifts from parallel runs, and it would.
  - **Left to later questions:**
    - **question 6:** the snapshot's and the staging stores' memory, within the budgets;
    - **question 8:** the spelling of a lookup, of a command, and of the two modes.

- **2026-11-05, the owner: question 4, the engine promises the order.** "1. Yes the engine promises... 3. Yes 4. Yes. I
  think we probably will take everything you recommend here. We probably don't need to worry about the 2... swap and
  pop is fine". This covers the order inside the stores and what depends on it. Already decided elsewhere: system order
  (frame-phases question 5), serial runs hashing like parallel ones, commands applied sorted by chunk, and reads that
  scheduling cannot change (question 3). Whether the simulation is bit-identical *across platforms* is
  [replay-and-determinism.md](replay-and-determinism.md) question 1's.
  - **Choice 1: the engine promises it, for every game.** The same history gives the same order on every run and every
    machine. A save or snapshot keeps chunks, free slots and handle generations exactly as they are, so a reloaded world
    steps like the one that was saved (the KY-4 lesson, fixed in kama 0.9.809).
    - **The owner asked** whether games should opt in instead, and whether the promise is slower. **It fixes the order
      results are joined in, not the order work runs in.** Threads still take chunks in any order and steal work. What
      it costs *(reasoning, not measured)*:
      - **Commands** go into one buffer per chunk and are applied in chunk order. Unity pays for the same thing with
        a sort: each command carries "a number that has a fixed and unique association with that chunk", and "the
        sorting makes the playback order deterministic"
        ([playback](https://docs.unity3d.com/Packages/com.unity.entities@1.3/manual/systems-entity-command-buffer-playback.html)).
        Per-chunk buffers need only to be concatenated.
      - **A combined result** (a sum, a minimum) is kept per chunk and then folded over the chunks: a pass over chunks,
        not entities, in place of atomic adds that contend.
      - **No container in the simulation is keyed by address or seeded at random.** kama's `DefaultHasher` is
        unseeded, and a `Map`'s order is the same natively and on wasm (probed below).
      - **Housekeeping** that moves entities, such as compacting chunks or releasing an empty one, is triggered by the
        world's own state at a step boundary, never by time or memory pressure.
      - **What comes from outside** (input, a zone finishing loading, the network) enters at Input's hand-off and is
        recorded (frame-phases question 3, G12). It is part of the history, so the promise does not make a zone's
        arrival wait.
    - **The expensive kind of determinism is the cross-platform kind.** Jolt is deterministic on one platform given "the
      same order" of calls and "the same binary code"; its cross-platform build is "approximately 8% slower"
      ([Jolt](https://jrouwe.github.io/JoltPhysics/index.html)). The libm gap was KY-19 (kama KR-328, fixed in 0.9.857
      and re-checked on 0.9.873). It reaches past platforms: one Windows executable gives different bits with UCRT's
      FMA3 paths on and off, so two CPUs can disagree (kama `8813060d`, the same day). The promise here is the order;
      whether values agree across machines is replay question 1, and so is whether a game may choose that tier. That
      question is where a reason to opt in could still turn up.
    - **Why not opt in:** frame-phases question 5's check that serial and parallel hash alike needs the promise, as do
      replays, lockstep and rollback, bug reports from a seed and a log, and an agent re-running a test. With an opt-in,
      every engine module would carry and test both behaviours, and a game turning it on late would find what breaks
      it *(reasoning)*.
    - **Considered:** a game opts in, Unity's position
      ([../research/component-models.md](../research/component-models.md) § 5.4). Most engines disclaim order; Godot
      specifies it.
  - **Choice 2: swap-and-pop, in every table and side store.** A removal moves the chunk's last entity into the gap,
    which is deterministic, constant-time and keeps chunks dense. A spawn goes into the first chunk with room, in chunk
    order. **Spawn order is not promised.** A system that needs an order (turns, initiative, oldest first) sorts by a
    component holding the key, so the order is data.
    - **The owner asked** whether the rule could be chosen per game at compile time, and whether the others deserve a
      profile. They could be: the promise holds under all three, so a table's record could later name its rule and the
      generator would follow it. That is not built until a profile shows a need. When the others might win
      *(reasoning)*:
      - **ordered shift**, when a system wants spawn order within small chunks;
      - **tombstones**, when a table loses many entities in a step and its components are large enough that moving
        them costs more than skipping holes.
    - **Considered:** ordered shift (up to N moves a removal) and tombstones (holes slow iteration until compacted).
  - **Choice 3: randomness is keyed, not streamed.** A draw is made from a key mixing the world's seed, the step, the
    entity's handle and a purpose. The same entity gets the same number whichever entity was visited first, so a system
    that rolls dice stays parallel. A stream `Rng` in a singleton stays available to a serial system, as FFD uses one.
    - **kama needs nothing new:** std's `Rng` is xoshiro256** seeded through splitmix64, the mix `DefaultHasher` ends
      with (`lib/std/random/random.kama`), with the same stream on every platform. *Proposed:* one draw is the key's
      splitmix64 mix, and several are `Rng.seeded` on the key. The spelling is question 8's.
    - **Considered:** one stream consumed in visiting order, FFD's way, which ties every draw to the order and to a
      serial loop.
  - **Choice 4: a result that combines entities is folded in chunk order.** A sum, a minimum or "who hit first" is
    combined within each chunk, then across chunks in chunk order, by the same tree serially and in parallel. Ties
    break by handle. A floating-point sum depends on the order of its terms, so this keeps serial and parallel runs
    bit-identical. It uses kama's planned chunk binding for `parallel_for` (KR-3 decision 16).
  - **Probed** on kama 0.9.852: 5,000 `int32` keys put into a `Map` from `Rng.seeded(seed: 42)`, a third removed and
    1,000 more added, then hashed in `foreach` order. The result was `hash=10913015343159802295 length=4333`, both
    natively (Windows, `--release`) and on wasm under node.
  - **Left to later questions:**
    - **replay question 1:** the cross-platform tier and whether a game may choose it;
    - **replay question 5:** a tripwire that runs a group's chunks in a shuffled order and compares hashes;
    - **question 6:** the memory of the per-chunk command buffers and partial results, within the budgets;
    - **question 8:** the spelling of a keyed draw and of a sort key.

- **2026-11-05, the owner: question 5, decided with project-database question 11.** "Part A 1. Yes recommended 2. Yes
  recommended 3. Yes recommended". The layers half is recorded in [project-database.md](project-database.md) §
  Decided.
  - **Choice 1: a component's fields are written in kama, as its type.** The type is `@generate(Serializable,
    Deserializable)`, so every field is marked `@field` or `@skip`. The component's record says what the engine does
    with it: where it is stored (a table column or a side store, later a flag column), how much history it keeps (G4),
    how it is interpolated (frame-phases question 4), and whether it is saved or rebuilt for display (G8). **A
    component is a type plus its record, as a system is a function plus its record.**
    - **Why:** the shape lives where the compiler checks it, `kama query` sees it, and a component may have methods.
      Unity, Bevy, Godot and Unreal all keep a type's shape in code and its values in data *(general knowledge, not
      re-checked here)*.
    - **Considered:** fields written in the record, with the kama type generated. That puts everything in one kind of
      file, but a type is then described in two languages, a component cannot have methods, and a change to a field
      still needs a build.
  - **Choice 2: a record's format is the component's own type, one to one, through serde.** This answers the question
    as asked. A prefab record names its components and their values, and the generator writes the prefab's defaults as
    one field per component. A strict read refuses a field no type declares.
  - **Choice 3: prefabs with the same set of components share generated code, so data alone can add a prefab.** A set
    of component types is an **archetype**, in Unity's sense. The generator writes one table type per archetype, and
    each (zone, prefab) table is made from it when its zone loads, which already happens while the game runs.
    - **What it buys:** an elite soldier with the soldier's components is a record, not a build. An agent writes it and
      hot-reloads it, and a DLC or a mod can add one with no code.
    - **What still needs a build:** a new component, a new archetype, a new system, or a change to a component's fields
      or storage. A check names the build a record would need.
    - **It refines question 1:** where that said each prefab is fixed when the game is built, it is each archetype
      that is fixed.
    - **Considered:** generated code per prefab, as question 1 first read. The mapping is simpler, but every new
      variant is a rebuild, and a layer without code can never add one.
  - **Probed on kama 0.9.854** (`0.9.854+ga65f0c41`), a base game, a DLC and a mod merged into a
    `Map<string, SoldierDefaults>`, each field of which is a component's own type:
    - **Unnamed fields are kept:** the DLC's `{"soldier":{"health":{"max":150}}}` kept the base's `regen` of 2.
    - **New prefabs and removals work:** the DLC added `elite`, whose unnamed fields took the type's defaults, and the
      mod's `"medic":null` removed one. A list (an `InlineDynamicArray<int32>#(4)`, kind 2) is replaced whole.
    - **Bad input is refused, and nothing is written:** strictly, ``unknown field `elite.helth` ``, and
      ``type mismatch at `elite.health.regen` ``.
    - **A list over its bound** is refused, but as ``type mismatch at `soldier.patrol.stops[4]` ``, which names the
      wrong cause ([../KAMA_GAPS.md](../KAMA_GAPS.md) KY-21).
  - **Left to later questions:**
    - **question 6:** the archetype tables kept as a list per archetype, within the budgets;
    - **question 8:** the record's spelling, and which parts of a component's record are a day-one commitment.

- **2026-11-05, the owner: question 6, every store has a ceiling from a budget record.** "I agree all 8 sound good so
  far". This takes in what earlier questions left here: question 1's N, side-store capacities and matched budgets,
  question 3's snapshot and staging memory, question 4's command buffers and partial results, and question 5's archetype
  table lists. It also settles the rest of KYR-58's G1.
  - **Choice 1: fixed or growable, under one rule.** Every store has a ceiling, set by a budget record, so the footprint
    can always be computed.
    - **By default** a store reserves its whole ceiling when its zone or world is created.
    - **As an opt-in per table,** it commits chunks one at a time up to the ceiling, only at the end of a phase. Earlier
      chunks are never moved or copied. It costs one more indirection per chunk.
    - **A world sized when it is created** (a city builder, a sandbox) sets its budgets then and saves them with the
      world (G2).
    - **The owner added:** "I would even say some games could potentially have a fixed pool if they wanted... but that
      is a game specific implementation detail". A game may keep a pool of its own in a store it writes by hand, as
      question 1 allows. The engine needs no rule for it beyond the ceiling.
    - **Considered:** stores that grow with no ceiling. Cities: Skylines II is reported to have removed its predecessor's
      hard caps, leaving the hardware as the limit (G2; from press, not verified). That leaves no footprint to compute,
      and where machines simulate together a spawn could succeed on one and fail on another.
  - **Choice 2: budgets are records, per scope.** Memory comes from per-prefab budgets, so a table's capacity is its
    (zone, prefab) budget. A limit over a group is a count rule, checked when a command applies: all enemies in a zone,
    a player's population cap, a team's projectiles (G2). It does not size memory.
  - **Choice 3: when a budget is full.**
    - **The default is to refuse,** and the spawning system sees the refusal as a gameplay result.
    - **Evicting is an opt-in per budget,** in a stated order: oldest spawn step first, then handle.
    - **Output recycles** its own decals and debris.
    - **Development reports every refusal loudly but behaves exactly as release does,** so the two builds hash alike.
  - **Choice 4: the chunk size N is chosen per archetype.** A chunk is the block of entities one worker takes at once,
    and N is how many entities fit in one. The generator picks N from a byte target: 16 KiB with at most 128 entities, as
    Unity's chunks are. An archetype with small components gets up to 128 per chunk, and a large one fewer.
    - **The archetype's record can override N.**
    - **A table whose budget is below N wastes the rest of its one chunk,** and the generator warns when that is large.
    - **The rule is measured in slice B (KYR-12).** The owner was unsure of the detail and accepted it as described: "I
      think it sounds good from what I can tell".
  - **Choice 5: nothing large travels on the stack.**
    - **Large data is reached by `ref`.** Chunks live only in heap blocks, the world sits behind `Owned`, and a snapshot
      copies block to block (probed on 0.9.845).
    - **A frame guard in every manifest, on every arm but Windows:** `-Wframe-larger-than=32768
      -Werror=frame-larger-than`, as friendly-fire-department sets it. Raised to 64 KiB on 2026-12-08, the web's stack
      pinned at 256 KiB (below). On Windows, kama's own path helpers fail it.
      Reading a file stops the build at *"stack frame size (65688) exceeds limit (32768) in 'kama__open'"* (probed
      below), which kama keeps deliberately (kama `docs/platforms/windows.md`). The-mallow-man checks Windows with its
      own `tools/check-frames`.
    - **A frame guard does not bound the chain of frames under it.** Ten frames that each pass the guard overran wasm's
      256 KiB stack at run time, with nothing reported before (probed below). The ask to kama is a computed bound for
      each entry point: [../KAMA_GAPS.md](../KAMA_GAPS.md) KY-22. The owner: "you can file a KAMA GAP and we can let
      kama determine".
  - **Choice 6: the footprint is computed and shown.** The generator adds up every ceiling per scope and reports the
    game's simulation floor in the schedule view and to agents. That covers:
    - tables, side stores and world stores;
    - singletons;
    - snapshots and staged writes (question 3);
    - per-chunk command buffers and partial results (question 4);
    - the list of tables per archetype (question 5).
  - **Choice 7: the rest of G1.**
    - **Output's budgets vary per machine:** particles, decals, debris, draw distance, level of detail.
    - **A sole authority may choose its own simulation budgets,** saved with the world. That is single player or a
      server.
    - **Where machines simulate together, they agree a match's budgets at matchmaking,** as the owner decided on
      2026-11-04.
  - **Choice 8: where memory comes from.**
    - **One block per zone,** once kama's KR-326 lands (KY-17).
    - **Until then,** one allocation per table, or per chunk under choice 1's opt-in.
    - **A step allocates nothing,** proven by `@noheap`, once kama's pool hands out work without a heap allocation
      (KY-12's second ask).
    - **The owner:** "we can see how it works in practice". Slice B measures it.
  - **Probed on kama 0.9.854** (`0.9.854+ga65f0c41`), Windows 11, msys2 UCRT64:
    - **Growth up to a ceiling:** a table of `Owned<SoldierChunk>` (128 `Pos` per chunk) whose chunk list is reserved at
      a ceiling of 3. It committed three chunks, refused a fourth, and a `parallel_for (ref Owned<SoldierChunk> c in
      this.chunks, workers: 4)` stepped them. The output was `grow true true true false; committed 3; sum 258`.
    - **A chain of frames:** `l0` to `l9`, each holding an `InlineArray<int32>#(7000)` (28,000 B) and calling the next,
      built with the frame guard. `kama check` was clean, and the guard passed natively and on wasm. Natively it printed
      `sum 45`. On wasm under node it failed: *"Stack overflow detected. You can try increasing -sSTACK_SIZE (currently
      set to 262144)"*, then `RuntimeError: memory access out of bounds` in `l9`.
    - **The guard on Windows:** `import { std::fs::readText }` and one call failed the build in `kama__open` (65,688 B)
      and `kama__wpath_long` (65,624 B).
  - **What it costs:**
    - every store needs a budget, and a game that does not care takes the engine's default records;
    - a table that commits chunks as it grows pays one indirection per chunk.
  - **Left to later questions:**
    - **question 8:** the budget record's spelling, and which parts are a day-one commitment;
    - **slice B (KYR-12):** N's rule, the cost of committing chunks as a table grows, and the footprint report.

- **2026-11-05, the owner: question 7, decided with ai-first-api question 1 and rendering question 3. The hello cube is
  records plus one system.** "All in all I think I agree on all. but you can see my notes above." The three questions
  describe one program, so they were taken together, and [ai-first-api.md](ai-first-api.md) and
  [rendering.md](rendering.md) § Decided point here. The owner's notes asked how the sketch's pieces connect, and the
  answers are part of the record.
  - **Choice 1: records plus one system,** Bevy's shape. The sketch, revised after the owner's notes; its file format is
    project-database question 2's, and its spelling is question 8's:
    ```json
    { "prefabs":  { "cube": { "mesh": { "shape": "box" }, "spin": { "rate": 2 } } },
      "systems":  { "turn": { "phase": "Update" } },
      "actions":  { "faster": { "kind": "button" } },
      "bindings": { "faster": { "keyboard": "ArrowUp", "gamepad": "RightShoulder" } },
      "zones":    { "start": { "spawn": ["cube"] } } }
    ```
    ```kama
    @generate(Serializable, Deserializable, of)
    type value Spin { @field(default) public float32 rate = 1; }

    fn void turn(ref Transform t, ref Spin s, const ref Actions input, float32 dt) {
        if (input.faster.held) { s.rate = s.rate + dt; }
        t.yaw = t.yaw + s.rate * dt;
    }
    ```
    *(Revised 2026-11-07, question 8 part b: `const ref Time time` replaces `float32 dt`, and the body reads `time.dt`.)*
    - **How the pieces connect:**
      - **`cube` is a prefab** listing two components: the engine's `mesh` and the game's `spin`, whose type is `Spin`.
      - **Its transform is not listed.** *Proposed, and confirmed at question 8 on 2026-11-06:* `mesh`'s record, in the engine's content layer, says it requires a
        transform and a material, and the generator adds both with their defaults when it makes the archetype. These
        are Bevy's required components, where "when A is inserted, B will also be initialized and inserted (if it was
        not manually specified)" ([Component](https://docs.rs/bevy/latest/bevy/ecs/component/trait.Component.html),
        0.20.1), and Unity's `RequireComponent`, where "the required component is automatically added to the
        GameObject"
        ([RequireComponent](https://docs.unity.com/en-us/engine/current/script-reference/unityengine/requirecomponent)).
        In kyoten it happens at build time, so the cube's archetype is transform, mesh, material and spin.
      - **`turn` is a system.** Its record puts it in Update. Its signature is its access: it writes `Transform` and
        `Spin` and reads `Actions`. The generator runs it on every table whose archetype has both components.
      - **`faster` is an action of the whole game,** not of a zone. **`start` is a zone,** which spawns one cube when it
        loads. *(Revised 2026-11-06, below: the cube names the player that drives it, and a scene places it.)*
      - **The generator writes the rest:** the table type for the cube's archetype, an `Actions` type with one field per
        action, and Update's call to `turn` over each chunk.
      - **`main` is the game's, not generated.** The game owns it and calls `run` (architecture question 4,
        2026-11-02), and `kyoten new` writes it in about two lines.
    - **A component needs no ctor of its own,** as the owner pointed out. *Probed on 0.9.854:* a `Spin` with none
      deserializes from `{}` to its field defaults, nested inside a prefab's defaults too. `@generate(of)` adds a
      memberwise `Spin.of(rate: 2)` for code that builds one (kama `docs/SPEC.md`, the `@generate` table: "a memberwise
      ctor `T.of(f1:, …)` — **bag only**").
    - **Probed on 0.9.854** against a mock of the engine and of the generator's output: one cube read from a record
      that sets `rate` to 2 over the default 1. A step of 0.5 with `faster` not held turned it to 1.0. A second step,
      with `faster` held, raised `rate` to 2.5 and turned it to 2.25: `yaw 2.25 rate 2.5`. The mock's `Transform` holds
      only a yaw angle.
    - **The engine ships general-purpose components where the design is sound.** The owner: "There probably will be
      some we want though that are general purpose enough and sound enough design". The defaults (choice 3) already
      need a transform, a mesh, a material, a camera and lights. A general motion component is a candidate on its own
      merits: "there will be several ways to move things in a game engine. physics is only one. many games defy
      physics." The hello cube still writes its own `Spin`, so it shows a system, the one thing every game writes.
      Which components ship on day one is question 8's, and each engine module's design.
    - **One way to do a thing, for what agents write.** The owner: it "is mostly a kama GOAL, but yes it does make
      sense to apply to systems that AI will be writing so we always prefer the BEST solution for something".
    - **Considered:**
      - **A built-in spin, so the cube is pure data.** It is shorter, but it puts a component in the engine for the
        demo's sake, and the cube would not show a system.
      - **A Three.js-style facade, `scene.add(Mesh.cube(…))`.** The owner asked why it would be a second model.
        - **Every entity lives in a table** made at build time for its archetype, within its zone's budget, and is
          saved, snapshotted, hashed and replayed.
        - **For a known prefab, `scene.add` adds nothing:** it is a spawn, which a system already issues as a command.
        - **Anything else would live outside the world:** unbudgeted, unsaved, unhashed, and outside the parallel
          proof.
        - **Behaviour would be a contract per object.** Three.js attaches it as a callback, which in kama would need a
          closure, and kama has none. A contract per object is a system by another name, outside the schedule.
        - **That second place for state and behaviour is the second model.**
  - **Choice 2: the target, written down (ai-first-api question 1).**
    - **The target:** choice 1's hello cube is a lit, spinning cube that reads input, on web and native. It takes at
      most 20 non-blank lines across all its files, and seven concepts: app, record, zone, prefab, component, system
      and action. *(Eight since 2026-11-06, below.)*
    - **The bar:** Three.js takes 25 lines (17 non-blank) unlit and 54 (35 non-blank) lit, with about eleven
      concepts, and reads no input.
    - **How it is kept:** the hello cube is an example built and run in CI on web and native. CI counts its lines and
      fails when they grow, so the target cannot erode (KYR-14; examples question 3).
  - **Choice 3: the defaults are records (rendering question 3).**
    - **The default makeup:** unless a record says otherwise, a world starts with one window or canvas, a camera
      looking at the origin, a directional light with ambient light, a lit default material and a start zone.
      *(Revised 2026-11-06, below: the app's first scene replaces the start zone, and one player joins the defaults.)*
    - **Each is an engine record** in the engine's content layer, which a game patches field by field
      (project-database question 11).
    - **Why data:** kama has no default parameters, so defaults live in data. A field's default is its
      `@field(default)` initializer.
  - **Choice 4: actions are generated fields, and bindings are separate records.**
    - **A typo is a compile error:** the generator writes one field per declared action. *Probed:* ``error: `Actions`
      has no field `fastr` ``.
    - **Bindings are their own records.** The owner pointed out that a key written into an action ties it to a device.
      So the game declares `faster` as a button, and its bindings are a record of their own: a default per device,
      which the developer and the player rebind, the player in the local layer.
    - **Anything can drive an action.** A bot, an agent or a remote player sets `faster` directly at Input's hand-off,
      recorded. The system never sees a key, and a rebind cannot move the hash (KYR-54). *(Revised 2026-11-06,
      below: every source drives an action through a player.)*
  - **Choice 5: records stay data, not attributes on the code.** kama refuses an attribute it does not know. *Probed:*
    *"unknown attribute `@system` here — expected `@interrupt`, `@section("...")`, `@noheap`, …"*. Layering also needs
    records to be data. So the minimum is two files, which an agent or `kyoten new` writes (ai-first-api question 6,
    KYR-30).
  - **Choice 6: the iteration loop:** editing, then seeing the change, not the game loop.
    - **A record change hot-reloads at a step boundary:** a rate, a colour, a new prefab of an existing archetype.
    - **A code change rebuilds,** until kama's hot reload or its scripting (KR-35) lands (ai-first-api question 5).
  - **Found while preparing, for question 8:** kama has no shadowing, so a generated column named `spin` cannot sit
    beside a system named `spin`. *Probed:* *"field `spin` has the name of a function in scope — kama has no
    shadowing, so one name means one thing; rename it"*. The owner: "this avoids common pitfalls. Kama is strict and
    opinionated on purpose". The generator needs a naming rule, which question 8 spells.
  - **What it costs:**
    - two files, not one;
    - a build step;
    - a wait: the hello cube needs the generator (KYR-7), the scene layer (rendering question 2) and actions (KYR-54)
      before it runs.
  - **Left to later questions:**
    - **question 8:** the spelling of records and how their names connect, the naming rule, required components
      (decided there on 2026-11-06), and which built-in components are on day one;
    - **project-database question 2:** the records' file format.

- **2026-11-06, the owner: required components, part of question 8.** "Ya I think your required component type makes
  sense... It also makes sense to allow authors to require components with their components. There should be a good
  visible mapping of required components and likley a query for that? If a comonent doesn't have defaults it must be
  explicitly added."
  - **Any component may require others,** the engine's and a game's alike. `mesh` requires a transform and a material,
    and a game's `Vehicle` may require its own `Fuel`. The requirement is written in the component's record, because
    kama refuses an attribute it does not know (question 7, choice 5). Its spelling is the rest of question 8.
  - **A required component with defaults is added** with them when the generator makes the archetype, unless the
    prefab lists it.
  - **One without defaults must be listed.** A component has defaults when every field has one, so an empty record
    reads, as question 7 probed for `Spin`. A prefab that lacks a required component without defaults is refused at
    build time, and the error names the component that requires it.
  - **The mapping is visible.** The generator reports each prefab's archetype and where each component came from
    ("transform: required by mesh"). A query answers what a component requires, what requires it, and what a prefab
    resolves to (ai-first-api question 4, KYR-25).
  - **Why at build time:** archetypes are fixed when the game is built (question 5). So a requirement costs nothing at
    run time, and a missing one is a build error rather than a surprise in play.
  - **Prior art:** Bevy's required components and Unity's `RequireComponent` (question 7, above) add the required
    component when the first is added. kyoten resolves it when the archetype is made.
  - **Left to the rest of question 8:** the spelling, and whether a requirement may name a default of its own, such as
    a material other than the engine's.

- **2026-11-06, the owner: the hello cube revised (question 7, choices 2–4).** "Yes we need to revise hello cube with
  our revised vision we have been building out here."
  - **Why:** the owner asked: "Is 'actions' global? how is it bound to 'turn'? Globals typically have a bad smell.
    Also Who/what provided the action? controller 1, Controller 2, an AI bot, networked player?" In question 7's
    sketch `Actions` was one value for the whole world. It could not say who acted, so split screen, bots and remote
    players had no place. Bevy's input crate says the same: "freely bind keys to distinct entities, rather than
    worrying about singular global state" (leafwing-input-manager 0.22.0,
    [docs](https://docs.rs/leafwing-input-manager/latest/leafwing_input_manager/)).
  - **The revised sketch** (the kama half is unchanged):
    ```json
    { "prefabs":  { "cube": { "mesh": { "shape": "box" }, "spin": { "rate": 2 },
                              "actions": { "player": 1 } } },
      "systems":  { "turn": { "phase": "Update" } },
      "actions":  { "faster": { "kind": "button" } },
      "bindings": { "faster": { "keyboard": "ArrowUp", "gamepad": "RightShoulder" } },
      "scenes":   { "hello": { "place": ["cube"] } } }
    ```
  - **What changed:**
    - **`Actions` is the cube's own component.** Its record names the player that drives the entity, and the Input
      phase fills its fields from that player each step. `turn` reads it as before. A player is a slot that a device,
      a network slot, a bot or an agent is bound to (KYR-54). It is Bevy's model, and Unreal's, where a player's
      controller and an AI's possess a character alike *(general knowledge)*.
    - **`Actions` has no default player,** so a prefab must list it, by today's rule at question 8.
    - **A scene places the cube,** not a start zone. The owner: "I don't think you would have a hard coded 'start'
      instead you would have a property on the 'scenes' or 'zones'." The app's record names the first scene, which is
      by default the only one, and a scene has one zone and one layer by default (the owner's model of scenes, zones
      and layers, 2026-11-06, [../REFERENCE.md](../REFERENCE.md)).
    - **The engine's defaults** gain one player, bound to the local keyboard and the first gamepad.
  - **Probed on 0.9.855** against mocks: two cubes, driven by players 1 and 2. With only player 1 holding `faster`,
    its cube turned to yaw 2.25 at rate 2.5, and player 2's to yaw 2 at rate 2. A prefab whose `actions` named no
    player was refused when read.
  - **The target, revised:** at most 20 non-blank lines, unchanged (the sketch takes 12, plus `main`'s two), and eight
    concepts: app, record, scene, prefab, component, system, action and player. Scene replaces zone, which the cube no
    longer writes, and player is new.
  - **Left to KYR-54:** player bindings, adapters and input contexts, recorded there as the owner's direction.

- **2026-11-06, the owner: how a world is divided, into scenes, zones, layers and groups.** It has no question of its
  own: the owner brought the model while question 8 was being prepared, and it was decided with the proposed
  adjustments. "Yes that all sounds good to me and is exactly the split I was considering as well. Layers give budget
  and more granular control per zone... groups give nested structure and organization."
  - **The owner's model:**
    - **A scene** is what a designer opens and the build lists. "Only one Scene is active at a time." A game may use
      one per level, one for the whole game, or scenes as demos and playgrounds. The app's record names the first, and
      a scene says whether it is in the build: "I don't think you would have a hard coded 'start'".
    - **Zones divide a scene spatially:** a regular grid of squares in 2D or cubes in 3D, sized in metres by the
      designer. This is G7's zone, the unit of loading, budgets and coordinates, made a grid, which question 9's
      coordinates assumed.
    - **Layers divide it logically:** "all layers must be specified at design time and all layers span across all
      zones... since a prefab ( bullet, enemy, character, etc. ) can belong to a layer and move between zones."
    - **Groups divide a layer:** "This would allow enemeies to be grouped within a layer for example."
    - **Every scene has at least one zone, every zone at least one layer, and every layer a group,** so "now the user
      knows they exist and can opt in".
    - **Two units of distance:** "you can measure the scene ( game world ) in units of measure like 'meters' or in
      units of zone 'x zones away'."
  - **Choice 1: two drivers decide what loads.**
    - **A streaming source decides which zones are simulated.** It is a component on a simulated entity: each
      player's character by default, a teleport target to load ahead, a camera a player watches inside the game. It is
      computed from the simulation's own state, so it is the same on every machine (G8). Unreal: "Each Player
      Controller is used as a World Partition streaming source"
      ([World Partition](https://dev.epicgames.com/documentation/en-us/unreal-engine/world-partition-in-unreal-engine)).
    - **A view decides what is drawn.** The owner: "'views' are probably render targets... aka output systems?" A
      view is Output's: a camera drawing into a target, which is the screen, part of it in split screen, a texture, or
      an eye in a headset. It streams meshes and textures and may differ per machine.
    - **Why two:** Output varies per machine, so if views loaded the simulation's zones, two machines would simulate
      different worlds. A headless server has no views at all. Minecraft keeps simulation distance apart from render
      distance the same way (G8). The two usually coincide, because the camera follows the player.
  - **Choice 2: distance in rings of zones.** Ring 0 is the zone a source is in, and ring k holds the zones k steps
    away along whichever of x, y and z is largest. A depth of k loads (2k+1)² zones per source in 2D (1, 9, 25, 49)
    and (2k+1)³ in 3D (1, 27, 125, 343).
    - **Against the owner's earlier count** of 4 or 8 zones around a corner: that is cheaper at the smallest depth,
      but gives no zone a fixed distance, and LOD by "zones away" needs one.
    - **Loaded zones stay bounded** at sources × zones per source, so the footprint (question 6) is computed even for
      an infinite world.
    - **Zone size also bounds precision,** since a position is a zone coordinate plus a `float32` offset (question
      9, proposed): within a zone of about 8 km, about 1 mm (G7's arithmetic).
  - **Choice 3: layers are the unit of loading and of memory.**
    - **Flat, declared at design time, and a block per zone.** Tables become per (zone, layer, prefab), refining
      question 1's (zone, prefab). A layer's budget is its ceiling, so layers give "budget and more granular control
      per zone".
    - **Each is spatial or not.** A spatial layer's entities live in zones, a block per zone. A non-spatial layer is
      one block for the scene, present while it is on, wherever its entities are (Unreal's "Is Spatially Loaded",
      turned off).
    - **Each is simulated or drawn only.** A drawn-only layer is loaded by views, per machine, and is never saved,
      hashed or read by the simulation. Unreal draws the same line: a client-only data layer is switched on the client,
      and a runtime one on the server, which replicates it
      ([SetDataLayerInstanceRuntimeState](https://dev.epicgames.com/documentation/unreal-engine/API/Runtime/Engine/UDataLayerManager/SetDataLayerInstanceRuntimeState)).

      | | Spatial | Non-spatial |
      |---|---|---|
      | **Simulated** | mobs, items on the ground, doors: a block per zone, loaded by rings from the streaming sources | rules, score, a match timer, inventories: one block for the scene |
      | **Drawn only** | LOD meshes, grass, far silhouettes: loaded by rings from each view | the HUD, menus, a 2D canvas |
    - **Its states:** off (not in memory), loaded (in memory, neither simulated nor drawn, ready to switch at once),
      and active. A switch is a recorded command at a step boundary, and a fade is Output's. Unreal's runtime data
      layers are "loaded but not visible" or "loaded and visible", and Epic's sample uses them for "the transition
      between the Light World and the Dark World"
      ([Data Layers](https://dev.epicgames.com/documentation/en-us/unreal-engine/world-partition---data-layers-in-unreal-engine)),
      the owner's two realities.
    - **Ring ranges are an LOD control.** The owner: "a designer could use layers as an LOD level control. Layers can
      be turned off and on based on how far the zone is away from the viewer ( zone count not measured distance in
      meters )." A spatial layer names the rings it is on in: detailed props on rings 0–1, low-detail buildings on
      0–3, far silhouettes on 2–6. A far zone then holds only the coarse layers' blocks, and the footprint per source
      is the zones in each ring times the layers on there. Unreal gives each HLOD layer its own grid, with its own cell
      size and loading range, and warns that "Using more than one grid can negatively impact performance"
      ([HLOD](https://dev.epicgames.com/documentation/en-us/unreal-engine/world-partition---hierarchical-level-of-detail-in-unreal-engine)).
      kyoten does it on one grid. A world seen past every ring, a space game's, is the owner's note of 2026-12-16 for
      KYR-61: "macro" zones kept at low detail farther than the rings (physics.md § Decided, 2026-12-15).
  - **Choice 4: groups are the unit of switching and organisation.** A group lives in one layer and nests freely. It
    costs an id per entity and a flag the generated loop checks, like Unity's enableable components. A child group is
    on only if its parents are. Turning a group off stops its members being simulated and drawn, and its memory stays.
    - **The rule for a designer:** a layer if the things should leave memory, a group if they only switch. Realities,
      LOD bands and UI are layers; waves, a puzzle's pieces and a room's lights are groups.
    - **An entity is in one layer and at most one group.** A set it shares with others, many to many, is a marker
      component, which already exists.
    - **Considered: nested layers,** proposed first and withdrawn. Each layer reserves its own ceiling in every loaded
      zone, so nesting multiplies blocks. Five waves of one enemy, as five layers, reserve five ceilings in each of 27
      zones; as one layer with five groups, they reserve one ceiling sized to the most alive at once. Unreal nests its
      data layers freely because each of its objects is allocated alone, so a layer there is only a label.
  - **Choice 5: moves.** An entity crossing into another zone moves to the same layer's block there, at the end of the
    phase and in sorted order, and its handle stays valid (G7). Changing layer is the same kind of move: an item picked
    up goes from a spatial "items" layer to a non-spatial "inventory".
  - **Where non-spatial is weak:** something that must always simulate yet roams, like a dragon. In a non-spatial
    layer it keeps running, but the ground under it may not be loaded, so it cannot rely on zone data there. A
    streaming source on it loads its surroundings instead, at the cost of one more set of rings. A game picks per
    case. Things that span many zones (rivers, roads, terrain) are world data (question 9).
  - **Left open:**
    - **an entity leaving the loaded area.** The lean: it is saved with the zone it enters and freezes until that zone
      loads, as Minecraft simulates only within simulation distance;
    - **what survives a scene change** (players, bindings, settings, the save). Proposed: the app keeps its own state;
    - **the cost of zone size.** Large zones load more than is needed; small ones mean more crossings and partly
      filled chunks. Slice B measures it (KYR-12), and the generator reports it;
    - **the names (question 8).** "Layer" already names the engine's layers, content layers, rendering's screen layers
      and its scene layer. "Group" also names a group of systems. Minecraft calls a zone a chunk, which kyoten's chunk
      is not;
    - **a scene's storage (project-database question 2).** A scene is what a designer opens, but it may be stored as
      a folder of records per zone: Unreal stores one file per actor, so "you do not need to check out the Level file
      from source control to make changes to the Actors in the world", and streaming reads one zone without the rest;
    - **how a drawn-only layer reaches rendering's screen layers** (rendering question 9).
  - **On the roadmap:** KYR-61. The first slice needs only one scene, one zone, one layer and one group (KYR-7).

- **2026-11-06, the owner: question 8, part a: what is promised, and the handle.** "So far this sounds good to me."
  Question 8 is taken in two parts: this one, and the spellings and names (part b).
  - **Choice 1: the promise covers what a game touches, and nothing behind it.**
    - **The research's day-one list** ([../research/component-models.md](../research/component-models.md) § 5.8) is
      now decided in full: what a component is (question 2), where a system states its phase and the phase names
      (question 3, frame-phases), order and determinism (question 4), the override format (question 5,
      project-database question 11), Output reads and never writes (frame-phases), and entity identity (choice 3).
    - **Promised:** a game's records, its system signatures, the engine components and generated names it uses,
      handles, and the order.
    - **Not promised:** tables, chunks, N, the generated loops, the scheduler and the layout of side stores. A game
      never names them, so any release may change them.
    - **Why:** Unity's surface stayed for twenty years, and its costly phase was a second model beside it. Bevy's
      largest break was a change to its surface, removing stages in 0.10 (the research, §§ 1 and 5.8).
  - **Choice 2: nothing is frozen before 1.0.0.** The owner: "I do want to make sure we have room to iterate before we
    tag 1.0.0... That is basically the same thing kama has been doing. Anotherwords I do not want to be artificially
    limited on what we do because it 'breaks' something. Kyoten has no consumers yet." From 1.0.0 the promise is kept
    by:
    - **records that never change meaning silently,** with kama's own tools: a field's wire name and id survive a
      rename in code, `@deprecated` on a field means read when present and never written, and new fields arrive with
      defaults;
    - **a migration when a record's shape must change:** a patch from the old shape to the new, applied when the stack
      loads, with the engine's version beside the stack's identity in every save;
    - **the examples as the compatibility test:** the hello cube and the example games build in CI against every
      engine change (KYR-13, KYR-14).
    - **What can arrive later without a break:** parallel work inside a phase, nested prefabs and variants,
      relationships, change hooks, a new storage layout, and editor tools.
  - **Choice 3: kyoten's own handle, 8 bytes: a 32-bit slot and a 32-bit generation.**
    - **A slot** is an entry in the world's lookup table, saying where an entity lives now (zone, layer, table, chunk,
      row). **A generation** is a counter in the slot, bumped each time the slot is freed. A handle carries the
      generation it was given, so a stale handle answers "gone" rather than reaching whatever reused the slot.
    - **Its requirements:**
      - the same bytes on every platform, in memory and written out;
      - small, since components hold handles and network messages carry them every step;
      - detects a stale reference, and survives moves (swap-and-pop, zone and layer changes);
      - deterministic: the same history gives the same handles, since randomness is keyed by handle and ties break by
        handle (question 4);
      - an array index rather than a search, and compares as a number;
      - valid while its zone is unloaded (choice 5).
    - **Why not kama's `Handle`:** its index is an `isize`. *Probed on 0.9.855:* it is 16 bytes natively and 8 on
      wasm, and a component holding one is 24 and 12. N comes from an archetype's bytes, so chunks would hold
      different counts natively and on the web, and results folded chunk by chunk (question 4) would group
      differently. A 32 + 32 handle was 8 bytes on both, and the component 12. kama's `Handle` stays right for kama's
      `SlotMap`, which indexes buffers by `isize`.
    - **Its wire form,** how it is written in a save, a replay or a network message, is fixed from 1.0.0, so a file
      written by one version or platform reads on another. Bevy promises the opposite: its bits are "liable to change
      from release to release", and `to_bits` is not for "serialization between runs" (0.20.1,
      [Entity](https://docs.rs/bevy/latest/bevy/ecs/entity/struct.Entity.html)). Unity Entities' `Entity` is also an
      index and a version
      ([Entity](https://docs.unity3d.com/Packages/com.unity.entities@1.3/api/Unity.Entities.Entity.html)).
    - **Considered: UUIDv7,** which the owner asked about. RFC 9562 (May 2024) makes it 16 bytes, a 48-bit Unix
      timestamp in milliseconds and random bits, ordered by time because "Time-ordered monotonic UUIDs benefit from
      greater database-index locality". kama ships it as `std::uuid::Uuid.v7()`, from the wall clock and the OS's
      generator. As a handle it is twice the size and needs a map search, and it is not deterministic: two machines in
      lockstep would give one spawn two ids. It fits ids made outside the simulation, on many machines: records
      agents create, assets, saves, replays, matches and mods (noted at project-database questions 6 and 10).
  - **Choice 4: two identities, and names hashed only inside the engine.**
    - **The runtime handle** is used in code and kept in saves. **A placed entity's name** in its scene's records
      ("door-12") is what other records refer to. The loader resolves names to handles when a zone loads, and records
      never hold runtime handles.
    - **Authors always write strings.** The owner: "I know some games use a hash instead of strings but you can use
      strings with utilities that hash them." Names the build knows (prefabs, actions, layers, groups) become generated
      fields and constants, so a typo is a compile error. The loader may key placed names by a 64-bit hash, and the
      wire may carry it. The build checks a scene's names for collisions, and loading checks names that arrive later
      over the stack, so a collision is refused rather than merely unlikely. Godot interns names in `StringName`
      because "Comparing them is extremely fast compared to regular Strings" (4.7,
      [StringName](https://docs.godotengine.org/en/stable/classes/class_stringname.html)). Once a hash is saved, its
      function is pinned from 1.0.0.
  - **Choice 5: a lookup answers here, gone, or unloaded.** A handle to an entity in an unloaded zone stays valid and
    resolves again when its zone loads, so its slot stays reserved meanwhile. Which unloaded entities keep a slot in a
    very large world, and the lookup table's own ceiling, are KYR-61's.
  - **Left to part b:** the spellings (a lookup, a command, the two read modes, a keyed draw, a sort key, a budget, a
    requirement, scene records), the day-one engine components, the generator's naming rule, and the names.
- **2026-11-07, the owner: question 8 part b, in part — a parameter's meaning comes from its type alone, and the step's
  time is `const ref Time time`.** The owner: "Yes types only I like your proposed const ref Time time", and "Yes file
  KY-24".
  - **How the generator reads a system:**
    - It reads only the functions a system record names. The record's key is the function's name (`"fly"` names
      `fly`), which is the one naming convention.
    - For each, it asks the kama compiler for every parameter's name, mode (`ref`, `const ref`, a copy) and type, and
      looks the type up in a fixed list. `kama query` drops the mode today and gives no signature at a declaration,
      which is KY-24, so until kama answers the generator would read the signature line itself. *(Fixed in kama
      0.9.863, 2026-11-07: `--type` at a declaration answers the signature, and `--json` gives each parameter's name,
      mode and type, so the generator asks the compiler.)*
    - **Names carry no meaning.** `Handle me` is this entity's handle because its type is `Handle`, and renaming it
      changes nothing. The generator uses the names only to write the call, since kama calls are named
      (`me: c.handle[i]`). It never reads the body, which kama checks.
    - Anything outside the list is refused, with a message naming the fix.
  - **`const ref Time time`** gives the step's length and number (`time.dt`, `time.step`). It replaces the hello cube's
    `float32 dt`, which only its name could identify, so the rule has no exception. The hello cube keeps its line count
    (question 7, revised below and in [../REFERENCE.md](../REFERENCE.md)).
  - **Why:** a rename never changes behaviour, a person or an agent learns one list, and the generator can check every
    parameter. Bevy's systems work the same way: their parameter types tell its scheduler what they touch.
  - **Considered:**
    - **Conventions by name,** such as `dt` or `me`. A typo or a rename would silently change what is passed.
    - **Access declared in the record** instead of read from the signature. It states the signature twice, against
      question 1's "a body's signature is its stated access", though kama would then check the generated call against
      the function, so a mismatch could not compile.
  - **Proposed with it, and still open:** the rest of the list. *Probed on 0.9.857* with two towers shooting at each
    other (three systems, hand-written stand-ins for the engine and the generator's output): seed 7 ended with both
    towers destroyed in one step, seed 8 with one left on 12 hp after a critical hit, and the same seed replayed the
    same battle.

    | A system takes | It means | The scheduler learns |
    |---|---|---|
    | `ref C`, `const ref C` (C a component) | this entity's C, written or only read | writes or reads C |
    | `ref S`, `const ref S` (S a singleton) | the world's or zone's one S | writes or reads S |
    | `Handle` | this entity's handle | nothing |
    | `const ref Previous<C>`, `const ref Current<C>` | any entity's C, as of last step or live; always written, neither is implied | nothing to wait for, or after C's writers |
    | `ref Create<P>` (P a prefab), `ref Destroy`, `ref Gain<C>`, `ref Lose<C>` | queued structural changes | adds or removes rows |
    | `ref Inbox<C>` | sends a C to other entities, combined by C's record and delivered at the phase's end | writes C at the phase's end |
    | `const ref Prefabs` | the prefab records' values, to start a new entity from | nothing |
    | `const ref <System>Draws` | keyed draws for the purposes the system's record lists, hashed by the generator | nothing |
    | `const ref Time` | the step's length and number | nothing |

    - **Why typed queues, and not `cmd.spawn(prefab:)`:** `spawn` is a kama keyword (KY-23 asks for it as a method name),
      kama has no generic methods (a recorded non-goal), and a typed queue puts what a system creates in its signature,
      which the scheduler and the budgets read.
    - **Why purposes are declared, and not strings:** a typo is a compile error, as actions' are (question 7). *Measured
      on 0.9.857:* hashing the string at every draw cost nothing in release, where the C compiler hoisted it, and 31 ns
      against 18 ns per draw in debug (125 ns for a 33-byte purpose). kama's `comptime fn` takes no strings by design;
      the generator runs first and bakes the key.
    - **The costs, measured on 0.9.857, release:** a keyed draw 1.9 ns against 0.5 ns for std's sequential `Rng`
      (xoshiro256\*\*), and a queued message 2.4 ns against 1.35 ns for a direct write. Neither ordinary form keeps a
      parallel run deterministic.
  - **Found while preparing it, on 0.9.857:** KY-23 (`spawn` as a method name), KY-24 (`kama query` and parameter
    modes), KY-25 (a method called through a misspelled field) and KY-26 (an element passed by `ref` beside its
    container by `const ref` is not refused, though the same with a field is). KY-20 is fixed and removed.
  - **Left to part b:** the rest of the list above, the record spellings, the day-one engine components, the
    generator's naming rule and the names.
- **2026-11-07, the owner: the generator's output is split into files and not committed.** The owner: "I could see the
  value in not committing generated output at all. It would provide far less noise so perhaps we do start with that.
  splitting still works well though. it allows for cached kama builds and such as well as organizing the generated
  logic."
  - **What:** the generator writes into a git-ignored folder of the game's package (question 1): a file per archetype
    (its table and chunk types), one per phase (its pass), and small ones for prefabs, draws and actions, each headed as
    generated. The repository holds the records and the system bodies. The generator runs before a build or a check,
    and before an editor reads the game.
  - **Why:** a diff shows the record change and nothing generated, and generated code never conflicts in a merge.
  - **What it costs:** the game's own systems name generated types (`Create<Bullet>`, `Prefabs`, a system's draws), so
    a fresh clone, an editor and an agent's `kama check` all need the generator to have run first. kama's manifest has
    no step that runs a tool before a build (none among the keys `docs/packages.md` lists, read 2026-11-07), so a kyoten
    command runs it. Whether to ask kama for such a step is open.
  - **The build cache, probed on 0.9.857:**
    - A debug build writes one C file per kama source file and keeps each object in `.kama-cache/`. After one file of
      the generated module was edited, only its object was rebuilt.
    - A `--release` build folds the program into one C file and caches nothing.
    - kama's `docs/targets.md` adds that a changed declaration (a new type or field, which most record edits make)
      rewrites the shared header and recompiles every file. It measures that at 0.37 s cold for 61 files.
    - So the split mostly buys organization, and the cache helps a change that leaves declarations alone. kama's SPEC
      still describes the old build, which is KY-27.
  - **Considered:** committing the output, with CI regenerating and comparing. A diff then shows what a record change
    did, and a fresh clone builds without the generator, at the cost of noise and of conflicts settled by regenerating.
  - **Also probed:** the game's modules and the generated module import each other (a system names a generated prefab
    type, which holds the game's components), and kama loads that cycle once.
- **Raised by the owner the same day, and open: collisions, readability and soundness.**
  - **What they asked:** whether objects would scope systems better than free functions ("making sure you don't have
    'fire' functions all over which is hard to reason about and grep"), and what a singleton is and where it lives.
    They noted that a singleton is usually a smell unless it is injected.
  - **Probed on 0.9.857,** with a package of three modules:
    - **Names:** two modules each export a system `fire`, and they build side by side (`game__towers__fire` and
      `game__player__fire` in C). kama refuses a second exported `fire` in one module (*"duplicate function 'fire' —
      kama has no overloading, so a name may be declared only once in its module"*).
      `kama query <kama.json> <file> --search fire` lists each with its file.
    - **Functions or methods:** the same system compiles to the same C function in all three forms: a free function, a
      method of its component, and a static of a type with no fields. A plain method cannot be added to a type another
      package declares (only a contract's adapter can), so a system that writes the engine's `Transform` cannot live on
      it.
    - **State hidden outside the world:** kama allows a module `static`, one per isolate, so each worker would hold its
      own copy. `kama query --symbols` lists one, and `--refs` finds its uses.
  - **Proposed:**
    - A system's name is its kama path (`towers::fire`), never the bare name: in a record, an error, the profiler and
      the schedule view.
    - Systems are functions only.
    - The generator refuses a module `static` in a game's package.
    - A singleton is a field of the generated world or of a zone, passed only to the systems that name it, and is
      renamed a **world component**, since "singleton" suggests global access.
- **2026-11-07, the owner: world components, and systems as functions named by their path.** The owner: "You
  answered my singleton concern and yes we should steer clear of that term... world component sounds much better",
  "Functions are fine and it sounds like you are adding scope now which helps the collision problem", and, on a
  manifest step that runs the generator, "yes you can file that as a gap". This settles the collisions, readability and
  soundness items raised above.
  - **A singleton is now a world component:** a component the world, or a zone, holds one of, rather than each entity.
    - It is a field of the generated world or zone, passed only to the systems that name it as a parameter. So it is
      injected, never reached globally, and the scheduler sees every reader and writer.
    - It is not called a "resource", Bevy's word, since a kama `type resource` is an owning type.
    - Earlier entries keep the word "singleton".
  - **Systems are free functions,** not methods or statics of a type. One parameter list states all of a system's
    access, and a system that writes the engine's `Transform` needs no type to live on.
  - **A system is named by its kama path** (`towers::fire`), never the bare name: in its record, an error, the
    profiler and the schedule view. kama keeps the path unique.
  - **Still proposed, and open** (first recorded here as decided, and corrected the same day):
    - The generator refuses a module `static` in a game's package, so no state lives outside the world.
    - The rest of the parameter list in the entry above, with `ref S` and `const ref S` naming a world component.
      The owner: "I'm not sure yet if the rest of the parameter list was decided, but it may be".
  - **Filed:**
    - KY-28: no manifest step runs a generator before analysis.
    - KY-29: a listed module whose folder is missing is reported as unlisted. That is the first message a fresh clone
      of a game shows.
  - **Raised the same day, and open:** the owner's first meaning of "system" was the large area: audio, networking,
    graphics, UI, AI and gameplay. [../VISION.md](../VISION.md) says "Each system updates at the frequency that makes
    sense for it", and question 3, choice 1 named that area an engine module. The open question is whether "system"
    goes back to the area, with the function taking another word. The owner leans that way: "'processor' or
    'handler' or something along those lines do seem to describe these small functions better", with one concern,
    the muscle memory agents bring from Bevy and Unity.
- **2026-11-07, the owner: the vocabulary is module and processor, and the generator refuses a module `static`.**
  - **The owner's words:**
    - on statics: "AH... so basically the generator refuses statics? I agree with this... I was hesitant to add globals
      to kama for this very reason but as you noted they are something a general purpose systems language does need
      for some things";
    - on the area: "I think module makes more sense as it maps to the kama module usage as well. engine module, game
      module, either in general is a 'module'";
    - on the function: "I do still like 'processor' better here ( system implies something large and processors can
      be small ). it also describes what they do", and "processor record sounds good";
    - on groups: "group still makes sense. should likely be qualified though to not confuse with layer groups.
      processor groups";
    - on rates and state: "A module's record sets a default rate sounds good to me. world component yes. owned by
      module".
  - **Module:** an area of code, exactly one kama module, with its own records, processors, components and world
    components.
    - An **engine module** is the engine's (input, render, audio, net, physics, UI). A **game module** is a game's
      (gameplay, AI, towers).
    - A library is still what an engine module sits on. The engine's third layer keeps its name, engine modules.
  - **Processor:** a function over components that the scheduler runs, whose parameters are its access. Until now this
    doc called it a system.
    - Its record is a **processor record**.
    - Its name is its kama path: module `towers`, processor `fire`, written `towers::fire`.
  - **Processor group:** the processors of one phase ordered together. It is qualified so that it is not confused with
    a group of entities.
  - **A module's record sets a default rate,** and a processor's record may override it.
  - **A world component is owned by a module.**
  - **"System" is retired,** as "subsystem" was.
    - What Bevy, flecs and Unity Entities call a system is a processor. What Bevy calls a plugin, and flecs a module,
      is a module.
    - That map goes into REFERENCE and AGENTS.kyoten.md, for the muscle memory agents bring.
    - Earlier entries keep the word "system".
  - **The generator refuses a module `static`** in a game's package, and points to a world component.
    - **Why:** a static sits outside the world. A save, a rollback or a replay does not restore it. kama gives each
      isolate its own copy, so a processor split across workers would count differently than a serial run. The
      scheduler cannot see it.
    - **How:** `kama query --symbols` lists each static, and `--refs` finds every use (probed on 0.9.857).
  - **Still open:**
    - a better name for a processor's keyed random values (`FlyDraws`), since "draw" reads as rendering. The owner
      asked about `RandomGenerator`. *Proposed the same day:* `<Processor>RandomKeys`, each purpose a `RandomKey`.
      - **The technique has a name:** a counter-based random number generator, a stateless function of a key and a
        counter (Random123's Philox, SC11, "Parallel Random Numbers: As Easy as 1, 2, 3"). Games know it as a
        noise-based RNG (Squirrel Eiserloh, GDC 2017).
      - **Why not "generator":** a generator usually holds state and returns the next number on each call, as std's
        `Rng` does. A key returns the same value for the same entity, which is the point.
      - **A gap found while naming it:** several values for one entity in one step (eight pellets) need a counter
        argument (`n:`), which the probed spelling lacks.
    - the entity group's name. The owner's "layer group" is the group of entities inside a layer ("Groups divide a
      layer", 2026-11-06), so the name is proposed for it, beside processor group;
    - the rest of the parameter list.
  - **Next:** reword REFERENCE, AGENTS.kyoten.md and SPIKE's current text to module and processor, with the map above.
- **2026-11-07, the owner: keyed random values are random keys, and the group inside a layer is a layer group.** The
  owner: "I like your keys spelling and yes we need to address the gap you found", and on the layer group, "yes agreed".
  - **A processor takes `const ref <Processor>RandomKeys`,** with one `RandomKey` per purpose its record lists:
    `random.crit.chance(who: me, p: 0.25)`. The parameter's name is free. "Draws" is retired.
  - **The gap is to be closed:** a random key takes a counter beside the entity, so one entity can get several values in
    one step (eight pellets). Its spelling comes with the record spellings.
  - **Layer group** names the group of entities inside a layer, and **processor group** the processors of one phase
    ordered together.
- **2026-11-07, the owner: what a processor takes is decided.** The owner: "Yes this all sounds good so far."
  - **The list:**

    | A processor takes | It gets | The scheduler learns |
    |---|---|---|
    | `ref C`, `const ref C` (C a component) | this entity's C, written or only read | writes or reads C |
    | `ref W`, `const ref W` (W a world component) | the world's or the zone's one W | writes or reads W |
    | `Handle` | this entity's handle | nothing |
    | `const ref Previous<C>`, `const ref Current<C>` | any entity's C, as of the last step or live. One is always written; neither is implied | nothing to wait for, or after C's writers |
    | `ref Create<P>` (P a prefab), `ref Destroy`, `ref Gain<C>`, `ref Lose<C>` | queued structural changes, applied at the end of the phase | adds or removes rows |
    | `ref Send<C>` | sends a C to other entities, combined as C's record says and delivered at the end of the phase | writes C at the end of the phase |
    | `const ref Prefabs` | the prefab records' values, to start a new entity from | nothing |
    | `const ref <Processor>RandomKeys` | a random key per purpose the processor's record lists | nothing |
    | `const ref Time` | the step's length and number | nothing |

  - **Every queue adds with `.add(…)`:** `bullets.add(prefab: b)`, `destroy.add(who: me)`,
    `damage.add(to: s.target, value: Damage.of(amount: power))`.
  - **`Send<C>` replaces the proposed `Inbox<C>`,** which read as receiving. The other queues are verbs, and `Send`
    matches them.
  - **A random key's counter is a derived key:** `random.spread.nth(n: i).unit(who: me)` gives pellet `i` its own
    value, and `random.crit.chance(who: me, p: 0.5)` stays the usual call.
    - kama has no default parameters and no overloading, so the counter cannot be an optional argument.
    - JAX derives keys the same way, rather than advancing a stream *(from memory, not checked)*.
  - **Probed on 0.9.860:** eight pellets drew distinct spreads, pellet 1 asked twice gave the same value, and a type
    named `Send` compiles.
- **2026-11-07, the owner: how records are written, part 1 — the records that describe code, and the files records
  live in.** The owner: "I think overall I do agree with your 5 things", then on nesting by module and the files,
  "I will take your recommendation on both yes". Their questions shaped it: "Should 'groups', 'processors', and
  'components' be nested in 'modules' for towers? that could remove the 'towers::' scope redundancy", and on the
  files, "src typically implies code... I guess in a way it is 'code' as it is json source that generator uses to build
  code."
  - **A record lives with what it describes.**
    - **Records that describe code** (a module's own record, its processor groups, processors and components) sit
      beside the code, as `src/<module>/*.records.json`. The generator turns them into the world, a processor record
      means nothing without its function, and a rename changes both in one folder and one commit.
    - **Records that describe content** (prefabs, scenes, budgets, bindings, the app) sit under `content/`. Data
      alone changes them, they hot-reload, and DLC and mods layer them.
    - **One discovery rule:** the generator and the loader read every `*.records.json` under `src/` and `content/`. A
      DLC or a mod is a source of the same shape.

    ```
    kyoten-towers/
    ├─ kama.json
    ├─ .gitignore                       src/generated/ and out/
    ├─ src/                             code: what a build compiles
    │  ├─ app.kama                      main, which calls run
    │  ├─ towers/                       module towers
    │  │  ├─ components.kama            Turret, Shot, Health, Damage
    │  │  ├─ fire.kama                  processors, one or a few per file
    │  │  ├─ fly.kama
    │  │  ├─ hurt.kama
    │  │  └─ towers.records.json        the module: rate, groups, processors, components
    │  └─ generated/                    the generator's kama, never committed
    └─ content/                         data: no build needed, hot-reloads, layered by DLC and mods
       ├─ app.records.json              the first scene, the window
       ├─ bindings.records.json         default bindings per device
       ├─ prefabs/
       │  ├─ tower.records.json
       │  └─ bullet.records.json
       └─ scenes/
          └─ battle/
             ├─ scene.records.json      the grid, layers, layer groups, budgets
             ├─ zone.0.0.records.json   what is placed in zone (0,0)
             └─ zone.1.0.records.json
    ```

  - **Nested by module, named by the folder.** A file's module is its folder, as a kama file's is, so a module's file
    holds its record with no wrapper.
    - A bare name is the module's own, and a full kama path reaches another module (and may be written for this one).
    - A game tunes the engine from a file in its root `src/` folder, keyed by full path (`kyoten::physics::solve`).
    - A module may split its records over several files in its folder. They merge by key, and the same key twice in
      one layer is refused.
    - Content files belong to no module: they name code by its short name, or by its full path where two modules share
      a name. The exact rule is the generator's naming rule, still open.
    - **A scene is a folder** with a file for the scene and one per zone, so people editing different zones never
      touch one file (project-database question 2's note on Unreal's one file per actor).
  - **The towers module's file** (`src/towers/towers.records.json`):

    ```json
    { "rate": 30,
      "groups":     { "combat": { "phase": "Update" } },
      "processors": { "fire": { "group": "combat" },
                      "fly":  { "group": "combat", "after": ["fire"], "rate": 60, "random": ["crit"] },
                      "hurt": { "group": "combat" } },
      "components": { "Health": { "requires": ["kyoten::Transform"] },
                      "Damage": { "store": "Side", "combine": "Sum", "saved": false } } }
    ```

  - **The fields,** taken with the five below (the owner agreed "overall"). Each comes from an earlier decision; this
    step names them.

    | Record | Fields, with their defaults |
    |---|---|
    | Module | `rate` in Hz (the engine's default for the phase) |
    | Processor group | `phase` (required); `after`, `before` ([]); `first`, `last` (false); `iterations` (1; a Constraints group may raise it); `parallel` (false: serial until measurement says otherwise) |
    | Processor | `phase` or `group` (one is required); `after`, `before`, `first`, `last`; `rate` (its module's); `iterations` (1); `random`, its purposes ([]); `orderBy`, a sort key such as `"towers::Initiative.value"`, ties broken by handle (none) |
    | Component | `store`, `Table` or `Side` (Table); `blend`, `Snap`, `Linear` or `Custom` (Snap); `history` in steps (0); `saved` (true; false is rebuilt for display); `requires` ([]); `combine`, `Sum`, `Min`, `Max` or `First`, needed by a component sent with `Send<C>` (none) |

    Every record kind also takes an optional `note`, a string.

  - **The five, as agreed:**
    1. Names: nested by module, as above (this replaced "every key is a full kama path").
    2. **Enum values are kama's case names, case-sensitive:** `"Update"`, `"Side"`, `"Sum"`. The hello cube's
       `"button"` becomes `"Button"`. A typo reads as "malformed input" until kama names the value (KY-30).
    3. **Processor groups are records of their own,** with the phase, the order, the iterations and the parallel
       switch. A processor names its group, or its phase if it has none.
    4. **Records hold only what differs from the defaults.** A component or module with no record takes every default,
       so `Turret`, `Shot` and the hello cube's `Spin` need none. Tools write only differences: kama's writer spells out
       every field, and a written-out default would no longer follow the engine's.
    5. **Rates are whole hertz,** since frame-phases question 2 takes the base clock as their least common multiple.
  - **The format is strict JSON, and a note is data.** kama's only text format is JSON (YAML is scheduled, KR-189,
    unbuilt), and its reader refuses comments and trailing commas, as `kama.json`'s does (KY-31). Every record kind
    takes an optional `note` string instead: it survives a tool's rewrite and a merge, and the editor, the wiki and
    agents read it. **Considered:** asking kama for a reader that takes comments, which a rewriting tool would still
    have to preserve.
  - **Probed on 0.9.860** (records as the engine's own kama types, read strictly):
    - the towers module nested, with short names, read as written;
    - a later layer set `fly`'s rate from 60 to 120, and `fly` kept its group, `after` and `random`;
    - an engine module patched by its full path (`kyoten::physics`), and a module's own file read as its record;
    - a misspelt field is named (``unknown field `processors.towers::fire.phse` ``), while a misspelt or lower-case enum
      value is only "malformed input" (KY-30);
    - a comment and a trailing comma are refused (KY-31). `kama publish` ships every file git tracks, so either tree
      travels with a package (kama's `docs/packages.md`, read, not probed).
  - **Left to part 2:** the content records (prefab, scene, budget, bindings, actions and app), and the hello cube in
    this layout within its 20 lines.
- **2026-11-07, the owner: how records are written, part 2 — the content records.** Six pieces were new, and the
  owner took them one by one: (1) "sounds good so far", (2) "sounds good", (5) "the general idea otherwise is good so
  far", (6) "sounds good". Pieces 3 and 4 were decided after them. The rest of the field table restates earlier
  decisions (layers, rings, layer groups, budgets, count rules and placed names) and was shown with them.
  - **The content tree,** in the layout part 1 decided:

    ```
    content/
    ├─ app.records.json
    ├─ prefabs.records.json          or a file per prefab, as part 1's tree has it: files merge by key
    ├─ bindings.records.json
    └─ scenes/battle/                the folder names the scene
       ├─ scene.records.json         the scene's own record
       └─ zone.0.0.records.json      the file name names the zone
    ```

  - **A towers game's content,** read strictly as the engine's kama types (the app, the prefabs, the bindings, and zone
    (0,0)). A handle field is written as a placed name (part a, choice 4): `"target": "tower-east"`.

    ```json
    { "app": { "firstScene": "battle", "title": "Towers" } }
    ```
    ```json
    { "prefabs": {
        "tower":  { "transform": {}, "turret": { "cooldown": 2 }, "health": { "hp": 100 } },
        "bullet": { "transform": {}, "shot": { "power": 12 } },
        "keep":   { "from": "tower", "health": { "hp": 300 }, "note": "the boss tower" } } }
    ```
    ```json
    { "bindings": { "fire": { "keyboard": "Space", "gamepad": "RightTrigger" } } }
    ```
    ```json
    { "place": {
        "tower-west": { "prefab": "tower", "values": { "transform": { "x": -20 }, "turret": { "target": "tower-east" } } },
        "tower-east": { "prefab": "keep", "group": "boss",
                        "values": { "transform": { "x": 20 }, "turret": { "target": "tower-west" } } } } }
    ```

  - **The fields:**

    | Record | Fields, with their defaults |
    |---|---|
    | App | `firstScene` (the only scene); `title` |
    | Prefab | an entry per component it has, keyed by its type name (`"Turret"`, or `"towers::Turret"` where two share it) and holding that component's values; the components present make its archetype. `from`: another prefab it starts from, as a variant (none). `layer`: where it is placed and created (a placement's `main`, a created entity's its creator's) |
    | Bindings | per action, a control per device: `keyboard`, `mouse`, `gamepad` |
    | Scene | `inBuild` (true); `zoneSize` in metres (64); `zoneShape`, `Square` or `Cube` (Square); `layers`; `limits`; `bounds`, `{from, to}` in zones (the box around its zone files; none with a generator) |
    | Layer | `spatial` (true); `simulated` (true; false is drawn only); `rings`, `{from, to}` (every loaded ring); `start`, `Active`, `Loaded` or `Off` (Active); `groups`, nested; `budgets` by prefab |
    | Budget | `max` per zone, or for the scene in a non-spatial layer; `grow` (false: reserved up front); `whenFull`, `Refuse` or `EvictOldest` (Refuse) |
    | Layer group | `on` (true); `groups`, nested |
    | Limit, a count rule | `per`, `World`, `Zone` or `Layer`; `prefabs`; `max` |
    | Zone | `place`: placements keyed by placed name |
    | Placement | `prefab` (required); `layer` (its prefab's, else `main`); `group` (none); `values`, laid over the prefab's |
    | Action, a code record | in a module's records file, under `actions`: its `kind` (KYR-54's to name) |

    Every record kind also takes an optional `note`, a string.

  - **The pieces decided:**
    1. **A prefab variant starts `from` another prefab** and lays its own values over it, as a placement does: `keep`
       starts from `tower` and changes only its health. Unity's prefab variants work this way *(from memory, not
       checked)*. Part a counted variants among what could arrive later without a break; this gives them their
       spelling now.
    2. **The engine's default layer is `main`.** It is the layer every scene starts with, and a placement that names
       no layer goes there.
    3. **A prefab may name its layer, and a created entity otherwise joins its creator's.** Decided after the others.
       The owner had asked that the creator's layer be "a default but overridable... projectiles may make sense on
       their own layer for example. They may be fast moving and could travel through zones quickly", and then: "yes.
       The layer suggestion is just that as any game can decide what it wants to do with layers."
       - **A placement** goes to its own `layer` if it names one, else its prefab's, else `main`. **A created entity**
         goes to its prefab's layer, else its creator's.
       - **Why the prefab:** where a kind of thing lives is said once, so every processor that creates it agrees.
       - **The build refuses a scene that lacks a layer its prefabs name,** naming both. It knows what a scene can hold
         from what the scene places and what their processors create, since each `Create<P>` names its prefab.
       - **A single create naming its own layer** can arrive later without a break, as a second method (kama has no
         default parameters or overloading). Not now, to keep one way.
       - **For a game to choose, not a rule:** fast projectiles may sit in a non-spatial layer
         (`"bullet": { "layer": "shots", … }` with `"shots": { "spatial": false, … }`).
         - A crossing is cheap either way: one row moved at the end of the phase. At 1,000 m/s, 60 Hz and 64 m zones a
           bullet crosses about every 4 steps, so 256 bullets make about 67 moves a step (arithmetic, not measured).
         - The difference is the budget. A spatial layer reserves the bullet's ceiling in every loaded zone (25 per
           source at two rings in 2D); a non-spatial one reserves one ceiling for the scene.
         - A non-spatial entity keeps running where its zone is not loaded, so a bullet's lifetime ends it. Passing
           through a wall at speed is physics's continuous collision, not storage's.
       - **Probed on 0.9.867:** a prefab's `layer` and a non-spatial `shots` layer read strictly.
    4. **A zone file holds only what someone authored there, and a scene may state its bounds.** Decided after the
       others. The owner asked "How does this work for infinite scenes?", was given the detail below, and: "Apart from
       that I think I agree with everything you have recommended."
       - **Where a zone's state comes from,** the first that applies:
         1. the game's saved state for that zone, if it has been loaded before, since a handle into an unloaded zone
            stays valid (part a);
         2. else its start state: the scene's generator output for that zone, with the zone file laid over it by
            placed name;
         3. else empty.

         So the content folder grows with what is authored, not with the world, and loaded zones stay bounded at
         sources × zones per source.
       - **Three kinds of scene:** a hand-made arena (a file per zone with something placed, no generator); an infinite
         generated world (no files, or a few hand-made places, with a generator); a generated dungeon floor (a
         generator and stated bounds).
       - **`bounds`, in zones, inclusive:** `"bounds": { "from": [-4, -4], "to": [3, 3] }`.
         - **Zones outside are never created.** A player in the corner zone of an 8×8 arena, loading two rings,
           creates 9 zones rather than 25, and each would reserve its stores' ceilings (question 6).
         - **Absent, the bounds are the box around the scene's zone files,** so the hello cube's one file makes a
           one-zone scene. A zone with nothing in it has no file, so an edge of empty zones would fall outside the box:
           the build reports each scene's bounds, as it reports the footprint, and the editor draws them.
         - **A scene with a generator is unbounded** unless it states bounds.
         - **Considered:** every scene stating its bounds, one more line and file for the hello cube.
         - An entity that tries to leave them meets KYR-61's open rule for leaving the loaded area.
       - **Zone files may sit in subfolders** of the scene's folder; the file's name, `zone.<x>.<y>` or
         `zone.<x>.<y>.<z>`, names the zone. A 16 km square at 64 m is 62,500 zones. A DLC or a mod adds to a zone with
         a file of the same name in its own source, merged by placed name.
       - **Coordinates:** as a 32-bit whole number of 64 m zones, a zone coordinate reaches ±137 million km per axis
         (Unreal 5's default world limit is 88 million km, [../research/game-types.md](../research/game-types.md) G7).
         A position is under 8 µm precise anywhere if it is a zone plus a `float32` offset (question 9, proposed).
       - **Left to question 9:** the generator's spelling, whether a zone file adds to or replaces generated content,
         whether a save keeps a zone whole or as edits over what regenerates (which needs generation that is
         bit-identical on every platform), the coordinate type, and saving by layer, the owner's question, added there.
         A zone where simulated things moved counts as touched, so edits save most on world data.
       - **Probed on 0.9.867:** a scene's `bounds`, and a scene without them, read strictly.
    5. **Actions are code records, and bindings are content.** An action is declared in a module's records file and
       becomes a generated field on `Actions`, so a typo is a compile error (question 7); its default bindings per
       device are content records, rebound in the developer's and the player's layers. **Not settled:** the action
       kinds. The owner: "Not sure we can settle on 'Button' and 'Axis' yet". They are KYR-54's, with its adapters
       between kinds and its control names; `"kind": "Button"` stays in the sketches until then.
    6. **Count rules per player, team or match wait** until players and teams exist (KYR-54 and networking). Today a
       limit counts per world, zone or layer.
  - **The hello cube in this layout** is 15 non-blank lines across five files, now counting the imports and the export
    the earlier sketch left out, with the same eight concepts. The owner: "The 20-line target is obviously arbitrary
    but probably a good gauge. It shouldn't limit our designs though." REFERENCE's *The hello cube* has it.
  - **Probed on 0.9.860:** the app, the prefabs with a variant, the bindings, a scene with two layers and nested layer
    groups (a layer group record nested in itself), and a zone with two placements all read strictly; a misspelt
    component in a placement is named (``unknown field `place.t.values.turet` ``).
- **2026-11-07, the owner: the generator's naming rule.** Five rules. On rule 1: "The only issue I see is clearing
  generated files. Still a fairly easy thing to do though." On rules 3 and 4: "Seems good so far". Rules 2 and 5, and
  the clearing rule, were explained again, and the owner: "All sounds good so far... proceed".
  - **1. Names a module's own code uses are generated into that module,** in a git-ignored file beside its code.
    - `towers::fire`'s `FireRandomKeys` is in `src/towers/towers.generated.kama`, and the processor imports it as a
      file next door does (`import { FireRandomKeys };`). So `towers::FireRandomKeys` and `player::FireRandomKeys`
      never clash.
    - Output for the whole game (tables, passes, `Actions`, `Prefabs`) stays in `src/generated/`, and `.gitignore`
      gains `*.generated.kama`. This refines the decision that generated output sits in one git-ignored folder.
    - **Why not `src/generated/towers/`:** a folder `kama.json` does not list belongs to the nearest listed module, so
      every generated folder would be one module and clash again, unless the generator edited `kama.json` for each.
    - **Clearing them,** the owner's concern:
      - every generated file opens with a header saying it is generated;
      - each run writes the whole set, and deletes every `*.generated.kama`, and every file under `src/generated/`, that
        it did not write. A renamed processor or a removed module then leaves nothing stale, which would still compile
        and could mislead an agent;
      - a file under those names without the header is refused, never deleted;
      - `kyoten clean` removes them all, as `git clean -fX` does with every other ignored file.
    - **Probed on 0.9.867:** two modules, each with a processor `fire` and its own `FireRandomKeys`. The generated pass
      imports both renamed (`game::towers::fire as towersFire`), and the two modules import each other (`towers` reads
      `generated::Actions`, and `generated` calls `towers::fire`), which kama accepts. It ran.
  - **3. Generated types a game writes take a suffix naming their kind:** `FireRandomKeys`, and `BulletPrefab` for the
    type behind a create queue, `ref Create<BulletPrefab> bullets`. A prefab `bullet` then never clashes with a
    component `Bullet`. **Open:** which prefabs one queue may create (the prefab's variants, or one a mod added without
    a build), with the shape of `Prefabs`.
  - **4. Records name code exactly as the code does.** A prefab's component keys are the components' type names:
    `"Turret": { "cooldown": 2 }`. One search then finds a type in code and in data (the owner's concern about grep),
    and a prefab's own fields (`from`, `layer`, `note`) read apart from its components.
    - **Bare or full path:** content belongs to no module. A bare name works while exactly one component in the game
      and the engine has it, and the full path (`"towers::Health"`) always works. When two share a name, the bare one
      is refused, naming both. After 1.0.0, a new engine component with a game's component name would do this to that
      game, and a tool rewrites it.
    - **How:** kama serde has no alias, so the generator writes a field per spelling for each component and refuses a
      record that writes both. *Probed on 0.9.867:* `"Health"` and `"towers::Health"` read, and `"health"` is refused.
    - The examples now write `"Transform"` and `"Turret"`, and the hello cube `"Mesh"`, `"Spin"` and `"Actions"`, with
      the same line count. The part 2 entry above keeps the lower-case keys it was shown with.
  - **2. Names that become generated fields are identifiers, unique per kind across the game.**
    - An action `faster` becomes a field `faster` on `Actions` (`input.faster.held`), and prefabs (`prefabs.bullet`),
      layers and layer groups become fields and constants the same way, which is what makes a typo a compile error
      (question 7).
    - Such a name is a lowerCamel identifier and not a kama or C reserved word. The build refuses `"fast-bullet"` or
      `"match"` and names the fix (`fastBullet`).
    - One name means one thing across the game: `Actions` has one field per action, so an action declared by two
      modules is refused, naming both.
    - Placed names (`"tower-west"`) and notes never become kama names, so any string works.
  - **5. The generator's internal names are its own.** A table type per archetype with a field per component, and a
    pass per phase that calls each processor, are never written by a game and never promised (part a), so the
    generator chooses their names and may change them in any release.
    - **The one trap,** found at question 7: kama has no shadowing, so a column `spin` beside a processor `spin` is
      refused. *Probed on 0.9.867:* the refusal (*"field `fire` has the name of a function in scope"*) comes only in
      the file that declares the field while the function is in scope. A member access, `row.fire`, is fine in a
      file that imports `fire`.
    - **So the split into files is the fix:** tables are declared in files that import no processor, and the passes
      that call processors only read `row.spin`. No renaming scheme is needed, and nothing reaches a game.
- **2026-11-07, the owner: the remaining names — "layer", the engine's tiers, screen layers, priority levels and
  patches.** The owner: "We can optionally still qualify 'scene layer'", "Engine tiers sound good to me", "screen layer is pretty good yes", "the
  new rows sound fine for now", and "I pretty much agree with everything stated".
  - **Why:** "layer" meant four things (the engine's levels of code, content layers, rendering's screen layers and a
    scene's layers), each with strong precedent elsewhere (layered architecture, Docker's and USD's layer stacks,
    compositing, Unreal's Data Layers), so the word could not be made unique. The question was which meaning gets it
    bare.
  - **A bare "layer" is a scene's layer,** and "scene layer" is its qualified form where another kind is near. Records
    (`"layers"`, `"layer": "main"`) and generated constants use it.
  - **The engine's levels of code are tiers:** frame, world, engine modules and the agent surface are the engine's four
    tiers, each importing only the tiers above it. A module's own levels of code are tiers too, so rendering question
    2's "scene layer" needs another word. replay-and-determinism's "cross-platform tier" becomes "the cross-platform
    guarantee".
  - **A screen layer** (rendering's target composed onto the screen, 2D over 3D) is always written so. In XR, OpenXR's
    composition layers keep the platform's word.
  - **Left as they are:** "group", since each record kind has one kind of group (a placement's `"group"` is a layer
    group, a module record's `"groups"` processor groups); and "source", a record source, while the zone loader's is
    always a "streaming source".
  - **The docs' informal "block"** (a layer's memory in one zone) leaves the prose, since Minecraft's block is a voxel.
  - **New rows in REFERENCE's *Coming from another engine*** (general knowledge, not checked): Unity's Layer, which is
    not a layer here, with Unreal's Data Layer the closest; Minecraft's chunk, a zone here; Minecraft's block, a cell
    of world data; a level or map, a scene; Godot's scene, a prefab.
  - **A content layer keeps its name, and in full is a content database priority level.** The owner: "content layer
    is probably fine but we could probably find a better term for it... it is basically a content database priority
    level". "Priority level" was proposed and taken ("yes yoru recommendation. priority level and content patch"),
    then the same day: "Content Database Priority Level may be the fully qualified... even content layer actually
    sounds good for short now that I think about it. it gies context."
    - It is always written with "content", since a bare "layer" is a scene's. The defaults, lowest first: engine,
      game, DLC, content patch, mod, local. Each holds any number of sources, each with its own priority within it.
      **Considered:** "priority level" alone, and "priority band".
    - **The content layer for what ships after release is the content patch.** It holds a game's patches, current and
      superseded, and live tuning. "Live" was proposed and withdrawn. The owner: "Patches are not always live if it
      is an old patch and another takes it's place... content patch?"
  - **What a source says about a record is a merge patch:** only the fields it changes, merged by RFC 7396, whose own
    name ("JSON Merge Patch") tells an agent how it merges. A bare "patch" then means a game's patch, as players say
    it.
- **2026-11-07, the owner: a create queue creates its prefab's family.** "So far I think everything you mentioned seems
  good." Point by point: (1) "sounds good", (2) "sounds good", (3) "seems to make sense so far", (4) "I trust your
  judgement on this one", (5) "I think this sounds correct so far on budgets".
  1. **The family.** `Create<BulletPrefab>` creates `bullet`, or any prefab made `from` it, directly or through a chain,
     with the same components, including a variant a mod adds without a build (question 5's promise).
     - A variant that adds or drops a component is another archetype: it needs a build and gets its own type.
     - Two unrelated prefabs with the same components (a rock and a crate) are two families. They share a table type
       for storage, but code names each on purpose.
  2. **Data chooses the member.** A component field of type `BulletPrefabId` names a prefab of the family. A record
     writes it as the prefab's name (`"Turret": { "shot": "plasmaBullet" }`), as it writes a handle field as a placed
     name. The loader resolves it and refuses a name outside the family. Absent, it is the family's base.
  3. **The processor starts from the prefab's values and changes what it needs:**

     ```kama
     fn void fire(ref Turret t, const ref Transform at, const ref Prefabs prefabs, ref Create<BulletPrefab> bullets) {
         BulletPrefab b = prefabs.bullet(id: t.shot);   // bullet, or the variant the turret's record names
         b.transform = at;
         bullets.add(prefab: b);
     }
     ```

     - `prefabs.bullet(id:)` is generated, one method per family, since kama has no generic methods. `Create<P>` is an
       ordinary generic type.
     - Each prefab the build knows also has a generated id, for code that names it directly.
  4. **What the signature tells the engine.** A queue adds rows only to its family's tables, so the scheduler orders
     and budgets the processor from its signature alone, and the build's layer check (part 2, piece 3) knows what a
     scene can hold. A member a mod adds is checked when the stack loads.
  5. **A variant with no budget of its own lives in its base's table** and counts against its base's budget, so a mod's
     new bullet needs no merge patch in every scene. A scene that gives it a budget gives it its own table. This refines
     "a table per (zone, layer, prefab)" to "per (zone, layer, budgeted prefab)". **Considered:** refusing a variant
     with no budget, so a mod patches every scene that can create it.
  - **Probed on 0.9.867,** in one file with the generated parts written by hand: a generic `Create<P>`; a family of
    three (`bullet`, `fastBullet`, and a mod's `plasmaBullet` appended at load, with no build); two turrets holding
    different `BulletPrefabId`s, firing through one queue. It printed *"queued 2 bullets from a family of 3 prefabs"*.
- **2026-11-07, the owner: the day-one engine components; question 8 is decided.** "I think this all seems to make
  sense... especially since we will be refining and adding as we build."
  1. **Day one is the first slice:** the hello cube, slice A's first-person camera over a level, and slice B's recorded
     replay, since nothing is frozen before 1.0.0 (part a). Audio, UI, physics, streaming and netcode stay after the
     gate, as the roadmap has them, and their components arrive with them.
  2. **The set:**

     | Component | Tier or module | Holds |
     |---|---|---|
     | `Transform` | world tier | `position` and `scale` (`std::math::Vec3`, scale 1), `rotation` (`std::math::Quat`); `rotateY(by:)` and the like |
     | `Mesh` | render | a built-in `shape` (`Box`, `Sphere`, `Plane`…) or a glTF mesh; requires a Transform and a Material |
     | `Material` | render | a lit material (base colour, metallic, roughness), or a glTF one |
     | `Camera` | render | a perspective or orthographic projection, near and far, and a `target`, the screen by default: a view is an entity with a Camera |
     | `Light` | render | `Directional`, `Point` or `Spot`, with colour, intensity and range |
     | `Actions` | input | generated per game; the engine fixes `player` |
     | `Time` (world component) | frame | the step's length and number |
     | `Environment` (world component) | render | ambient light and the clear colour, later sky and fog |

     The tier diagram's `MeshRef` is `Mesh`. *(Corrected 2026-11-27, [rendering.md](rendering.md) § Decided, step 9's
     kyoten half, question 1: `Mesh`, `Material`, `Camera`, `Light` and `Environment` are the frame tier's, beside
     `DrawnView`, since the frame-tier render list carries them and the frame tier names no other tier.)*
  3. **Each module designs its components' fields:** rendering question 2 and KYR-9 for Mesh, Material, Camera, Light
     and Environment; KYR-54 for Actions; question 9 for Transform's position. This question settles the set, the
     names and the tiers. They are ordinary components, with records, merge patches and required components, like a
     game's.
  4. **Transform holds kama's `std::math::Vec3` and `Quat`,** float32, with `rotateY(by:)` and the like, so there is one
     way across kama. The hello cube's `t.yaw = t.yaw + …` becomes `t.rotateY(by: s.rate * time.dt);`, the same line
     count, and a record mirrors the code: `"Transform": { "position": { "x": -20 } }`.
     - **Probed on 0.9.867:** `rotateY(by: 0.5)` composes (`w` = 0.9689, the cosine of 0.25). A record cannot hold a
       `Vec3` or a `Quat` (*"`Vec3` has none"*), so KY-34 is filed, and until kama answers, the generator writes
       Transform's record form. *(kama answered the same day: 0.9.872 makes std::math's vectors and quaternion
       serializable, and the probe's `Transform` reads `{"position": {"x": -20}}` from a record.)*
     - **The owner asked whether quaternions are still the best choice, and about rotors.** A rotor of 3D geometric
       algebra is the same four numbers as a unit quaternion and composes the same way. What geometric algebra adds is
       the derivation, any number of dimensions, and motors, which carry a rotation and a translation in one, as dual
       quaternions do. glTF stores a node's rotation as a quaternion, WebXR and OpenXR give poses as quaternions, and
       Jolt takes them *(general knowledge, not checked here)*, so Transform keeps a quaternion and converts nothing at
       those borders. A rotor or motor type can be tried later, as a math type or a component of its own, without a
       break. Marc ten Bosch's "Let's remove Quaternions from every 3D Engine" and Jeremy Ong's Klein library argue for
       and implement the geometric-algebra form *(from memory, not checked)*.
  5. **What waits,** each with its own row and none a break: `StreamingSource` (KYR-61; one zone needs none), rigid
     bodies and colliders (KYR-17), audio sources and the listener (KYR-15), UI (KYR-16), network identity (KYR-18),
     animation, the owner's general motion component, and parent and child.
     - **Parent and child is the transform hierarchy,** as Unity's `Transform.parent` is (the owner asked): a child's
       transform is relative to its parent's, and moving the parent moves its children. Here it would be a
       relationship (part a) plus a world transform computed from the chain each step, parents before children, in a
       sorted order. It is KYR-62.
     - **Until then a glTF level's node tree is flattened at load** into entities with their world transforms. Slice
       A's level is static, so nothing is lost. *(Amended 2026-12-19, below: a model's nodes are kept as its entity's
       children.)*
  6. **No `Name` component on day one.** Some engines give every entity a name at run time, for debugging, editor lists
     and finding by name (Unity's `GameObject.name`, Godot's `Node.name`, Bevy's `Name`; general knowledge). Here a
     placed entity's name lives in its zone's records, and the loader's map from placed names to handles answers "where
     is door-12" for the agent surface (KYR-25), so no string rides on every entity, and a created bullet has none. A
     `Name` component can arrive later without a break.
  - **Question 8 is decided:** required components and part a on 2026-11-06, and part b on 2026-11-07.
- **2026-11-07, the owner: question 9, round 1 of 3 — coordinates.** "I agree with all of the above", and on the zone
  and offset: "I love the zone and offset idea", "Yes zone and offset to keep precision in infinite worlds". Round 2
  takes the cells (format, streaming, procedural generation) and round 3 saving, destruction and what presentation
  builds.
  1. **A position is a zone and a `float32` offset.** `Transform` is `{ zone, position, rotation, scale }`: `zone` a
     whole-number zone coordinate, and `position` the offset from the zone's centre, a `std::math::Vec3`.
     - **Why not an absolute `float64`** (Unreal 5's Large World Coordinates, Box3D's option): it is the same 24 bytes,
       but kama has no implicit numeric conversion and std::math's vectors are `float32` only, so every movement
       processor would cast between `float64` positions and `float32` velocities. With an offset, processors do
       ordinary `float32` maths and never see zones.
     - **The zone is in the component,** not only implied by the table, so a non-spatial entity, or another entity's
       `Previous<Transform>`, carries its whole position.
  2. **A zone's origin is its centre.** Zone (0,0,0) spans −32 to 32 m, so a scene built around the origin sits in one
     zone, and precision is the same in every direction: under 8 µm anywhere in a 64 m zone. **Considered:** a corner,
     which puts anything at a negative coordinate in zone −1.
  3. **Rebasing is exact for whole-metre zones.** An offset that leaves its zone moves whole zones at the end of the
     phase, with the table move already decided (how a world is divided, choice 5).
     - *Probed on 0.9.867:* a million offsets past the edge, rebased one zone in `float32` and compared with the same
       subtraction in `float64`: none inexact for 64 m, 100 m and 8,192 m zones, and 23,548 inexact for 50.3 m.
     - So a scene's `zoneSize` is a whole number of metres; the scene record held a `float32`.
  4. **Y up, right-handed, metres,** as glTF has it, so assets and XR poses arrive unconverted (glTF's from its
     specification; WebXR, Three.js, Godot and Bevy the same, from general knowledge). Square zones are a grid on x and
     z, and height stays in the offset (about 1 mm at 8 km up).
  5. **Between zones:** `t.offsetTo(other: o)` gives the vector from one Transform to another, the zone difference times
     the size plus the offset difference, in `float32`; near things are precise, and far ones lose only what does not
     matter at that distance. A teleport writes both parts: `t.place(zone:, position:)`.
  6. **Directions for elsewhere:** Output draws relative to the camera's zone, so the GPU sees small floats (rendering
     question 4), and physics runs in a frame around the simulated zones, rebased as its centre zone changes
     (KYR-17); since 2026-12-15 only past a margin, and far groups in simulations of their own (physics.md § Decided,
     2026-12-15).
  7. **A zone coordinate is an `int32` per axis:** ±137 million km per axis at 64 m.
  - **The owner asked whether `float64` vectors are a kama gap** ("Would we even need it?"). std::math has `float32`
    vectors only, while its scalar functions come at both widths, and kama's roadmap names none. kyoten does not need
    them now, since the offset keeps every processor in `float32`; a physics backend in double precision or a tool
    showing absolute coordinates might at a border. A general-purpose maths library usually has both (glam's `DVec3`,
    Unity.Mathematics' `double3`, GLM's `dvec3`; general knowledge), so it is filed as KY-35, not blocking.
- **2026-11-07, the owner: question 9, round 2 of 3 — cells.** "All of this sounds great so far. I don't think I have any
  comments on this."
  - **The evidence, probed on 0.9.867 natively and on wasm under node:**

    | Build | A terrain generator: three zones of 64×64 heights from a seed, through `sin`, `cos` and `floor` | A million scattered `sin`, `cos` and `exp` (`float64`) |
    |---|---|---|
    | native and wasm, debug and release, with `"reproducible-float": true` | the same three hashes everywhere | native 1290205407, wasm 1290205407 |
    | without the key | the same too: these inputs happened to agree | native 1405493178, wasm 1290205407 |

    So generation can be bit-identical on every platform, and kama's `reproducible-float` is what makes it so: under
    the key the functions IEEE 754 leaves loose come from musl compiled into the program (kama's `docs/targets.md`).
  1. **The words.** A **cell** is one value at one grid point (a voxel, a height sample; Minecraft's block). A
     **section** is a fixed block of cells, 16×16×16 or 16×16 for a heightfield: the unit of memory, encoding,
     parallel work, streaming and saving, as a chunk is for entities. A **world store** holds one kind of cell for
     every zone.
  2. **The game chooses the cell, and the engine the encoding.**
     - The store's record sets the cell's kama type, `cellSize` in metres, `sectionCells` (16), `Height` (one value per
       column) or `Volume`, and for square zones the vertical range in sections. A zone is a whole number of sections,
       so a section never straddles two zones; the build checks it.
     - The engine encodes each section from its contents: a single value (all air, all stone), a short list of the
       cells that differ, a palette of packed indices (Minecraft's), or dense. The API is the same for each, and the
       encoding is not promised (part a). Since the choice follows from the contents, every machine holds the same
       bytes and the world hash can hash them. A store's record may pin an encoding if measurement says so.
     - **Considered:** the game choosing dense, palette or sparse per store, one more decision for every author.
  3. **Budgets follow question 6.** A store's ceiling per zone is its sections at their dense size, so the footprint
     stays computed. With question 6's opt-in, a store commits sections only as they stop being uniform. A full store
     refuses an edit, as a gameplay result.
  4. **How code reaches cells,** mirroring the entity rules:
     - **Reading:** a processor takes the store, `const ref Terrain terrain`, and reads by position across loaded
       zones. It sees cells as of the last step unless it declares `Current<Terrain>`.
     - **Writing from an entity's processor:** a queue, `ref Edit<Terrain> edits`, with `edits.add(cell:, value:)`.
       Edits apply at the end of the phase in sorted order, and two edits to one cell combine as the store's record
       says (`First`, `Min`, `Max`, `Sum`), as `Send<C>` does.
     - **A processor over the store itself** (water flowing, fire spreading, crops growing) runs per section, in
       parallel. It writes its own section and reads its neighbours as of the last step:
       `fn void flow(ref Section<Water> here, const ref Previous<Water> around)`.
  5. **A world store belongs to a layer,** as the owner's "terrain layer" had it, so it takes the layer's rings, its
     state (off, loaded, active), and simulated or drawn only (a grass-density map is drawn only), and in round 3 the
     unchanging flag. Only a spatial layer holds stores. Meshes built from cells are Output's, stream with views, and
     are never saved (G8).
  6. **The world generator.**
     - **A function named in the scene's record,** `"worldGenerator": "worldgen::fill"`, that fills one zone, its cells
       and its entities, from the scene's seed, the zone's coordinate and the records. It takes the processor
       parameters that fit: stores by `ref`, `Create<P>` queues, and random keys keyed by zone instead of entity. The
       build refuses anything that reads the running simulation (`Time`, other entities).
     - **Never recorded or sent.** Its output is a pure function of the seed, the coordinate and the records, so a
       replay regenerates it, and in multiplayer each machine generates its own zones. Its identity, the code's version
       and the seed, joins the stack's identity in saves and replays.
     - **What is not deterministic is input:** an LLM building a zone (KYR-50), a web service. Its result enters at
       Input's hand-off, recorded, as all I/O does (frame-phases question 9). This refines the question's "its result
       enters at Input's hand-off, recorded".
     - **Ahead of need, off the simulation:** on workers, one ring beyond the simulated rings. The simulation uses a
       zone at the step its own rule activates it (G8), and a machine not ready waits, which changes wall time and no
       result.
     - **A game that generates builds with `reproducible-float`;** whether every game does is replay question 1's.
     - **A zone file adds to the generated zone:** its placements add entities, and its cell edits overwrite cells. A
       zone file with `"generate": false` replaces it, for a hand-made place in a generated world. This answers part
       2, piece 4's "whether a zone file adds to or replaces generated content".
  7. **Bare "generator" stays the code generator,** and procedural generation is always the **world generator**, as
     "layer" was settled. Records part 2's "the scene's generator" meant the world generator.
- **2026-11-07, the owner: question 9, round 3 of 3 — saving, destruction and what presentation builds; question 9,
  and so this doc, is decided.** "All of this is great. I agree." Round 2's probe carries it: generation is
  bit-identical on every platform under `reproducible-float`, so what regenerates is never saved.
  1. **What a save holds.** Per zone that has been loaded: its changeable layers' tables (entities with their saved
     components), its layer groups' switches, and its changed sections. For the world: the non-spatial layers, the
     saved world components (the step number), the lookup slots of unloaded entities (KYR-61), pending deadlines, and
     the identity: the stack, the engine's version, the world generator's version and the seed. Never saved:
     drawn-only layers, components marked `saved: false`, read-only layers and derived data.
  2. **A changed section is saved whole, in its encoded form, and an untouched one not at all;** it regenerates on load.
     - **Why not edits over the regenerated section:** a game update that changed the world generator would lay old
       edits on new terrain, a hole dug into a hill that has moved. Saved whole, untouched places take the new
       generation, and what a player changed stays as they left it.
     - Minecraft saves every chunk it has generated, touched or not *(from memory)*, so its saves grow with
       exploration; here they grow with change.
     - Saving only a section's changed cells where that is smaller can come later, as the engine's choice, as
       encodings are.
  3. **A zone's changeable layers are saved whole.** Entities move and change constantly, so per-entity differences
     would not pay. A zone never loaded is not saved.
  4. **A read-only layer,** the owner's "terrain layer that CAN NOT be deformed": a layer marked `"readOnly": true`.
     - Processors may read its entities and stores and never write them. The generated loops leave its tables out of
       every writing processor, and no `Create`, `Destroy`, `Gain`, `Lose` or `Edit` may target it; the build refuses
       one that tries, naming the layer.
     - It is never saved, and reloads from content and the world generator. It needs no last-step snapshot, since the
       last step and now are the same, and the per-step world hash skips it, since the stack's identity covers it.
     - **Not "static":** `static` is a kama keyword, what the generator refuses in a module, and a word Unity and
       Unreal use otherwise. Something that must break, a destructible wall, belongs in a changeable layer.
  5. **The save's file format is replay question 3's,** with the log's, so there is one serializer.
  6. **Destruction, on mechanisms already decided:**
     - **terrain and voxels are cell edits** (`Edit<S>`, round 2);
     - **objects are pre-fractured prefabs:** breaking one destroys it and creates its pieces (`Destroy` and
       `Create<P>`), the fracture authored or precomputed at build, like Unreal Chaos's geometry collections (cited at
       question 2). Pieces separating under force are physics's (KYR-17). A burst of pieces needs a budget, and
       `whenFull: EvictOldest` suits simulated debris;
     - **purely visual debris is Output's,** recycled per machine (question 6), never simulated or saved;
     - **cutting meshes at run time** would be an entity's own mesh data, a kind question 2 allows, and can arrive later
       without a break.
  7. **What presentation builds:** meshes from cells and terrain LOD are Output's, rebuilt per section when it changes,
     on Output's workers, from the snapshot. Detail falls by ring, through the layers' ring ranges, with a coarse
     heightfield in a drawn-only layer for far rings. Never saved, hashed or read by the simulation (G8). The meshing
     method is rendering's.
  8. **Derived data is rebuilt, never saved:** render meshes and LOD (Output's, per machine), and colliders built from
     cells and navigation meshes (the simulation's, deterministic, rebuilt from cells). A save stays the minimal truth.
  - **Every question in this doc is now decided:** 1–7 on 2026-11-05, 8 on 2026-11-06 and 2026-11-07, and 9 on
    2026-11-07.
- **2026-11-07, the owner: the generator is written in kama.** Asked at the first slice's brief, where step 5 builds it
  ([../FIRST-SLICE.md](../FIRST-SLICE.md)): "kama is the language to use yes". It is a `kyoten` executable under
  `tools/` (architecture question 7's directories), so the engine, its tools and its games are one language, and the
  generator runs wherever kama does. The other `kyoten` commands the walk-through named (`check`, `test`, `merge`,
  `fmt`, `migrate`, `clean`, `new`) are the same executable.
- **2026-11-07, the owner's direction for KYR-54, the input system:** "I want to make sure we also support gestures,
  button presses, etc. ( aka input over time ). We also will need to adapt values as I said before so booleans can be
  X to Y range floats, etc. We also need to normalize axelerometer input and things like that... I was calling it
  "adapters" before but could be a better term." So a binding carries two kinds of step between a control and its
  action, which KYR-54 builds:
  - **Steps that reshape each value:** a `Digital` as a float from X to Y, a dead zone, a scale, an inversion, a
    response curve, smoothing, and normalizing a sensor.
  - **Steps that recognize input over time:** a tap, a double tap, a hold, a long press, a release after a hold, a
    sequence (a fighting game's motion input), a chord, a swipe, a pinch, a shake.
  - **A sensor is normalized in two places.** The platform reports every accelerometer and gyroscope in one convention
    (metres per second squared, kyoten's Y-up right-handed axes, corrected for the screen's rotation), so every device
    looks alike; a binding's steps then shape it for the game (a dead zone, a scale, smoothing).
  - **Both run before Input's hand-off,** timed by the input events' own timestamps rather than by simulation steps,
    so a double tap's window is the same at any rate. What they produce is the action's value, which the hand-off
    records (replay-and-determinism question 2), so a replay never runs a gesture again and a rebind cannot move the
    hash. An agent sends the action itself, or raw input when a test exercises the gesture.
  - **The word "adapter" is to be replaced:** kama already has `type adapter`, a contract for a type one does not
    declare (kama `docs/SPEC.md` § Contracts), so an agent would meet two meanings. *Suggested:* a **filter** reshapes
    each value, and a **gesture** recognizes a pattern over time. Unreal's Enhanced Input calls these modifiers and
    triggers, and Unity's Input System processors and interactions *(general knowledge, not checked)*; kyoten cannot
    take either pair, since a processor is kyoten's word, a trigger is a gamepad control, and a modifier is a Shift or
    Ctrl key in a chord. The owner chooses the words with the action kinds, when the first slice's step 8 starts
    ([../FIRST-SLICE.md](../FIRST-SLICE.md)).
- **2026-11-08, the owner: step 5's questions, before the generator is built** (the first slice, KYR-7). Seven were
  brought, each probed on kama `0.9.876+g7ce86d36`, and the owner: "Everything sounds good so far with my notes above."
  Question 1 (`main` outside the fence) is recorded in [ai-first-api.md](ai-first-api.md) § Decided, question 3,
  question 3 (content in a running build) in [project-database.md](project-database.md) § Decided, and question 5 (the
  tool's package) in [architecture.md](architecture.md) § Decided. The rest are here.
  - **Question 2: the generated `run` is built at step 7, not step 5.** `run` hands the world and the build's platform
    to the frame loop on `std::app`'s `App`, and the `Platform` contract and that loop are step 7's. Step 5 ends at a
    generated world that implements `kyoten::frame::World`, and tests drive it through `step` and `frame`. The owner:
    "Sounds like just an order and scope decision. I'm fine with your recommendation." **Considered:** a minimal
    `Platform` with a headless platform now, which would design step 7's contract twice.
  - **Question 4: the fixed record types live in one engine module, `kyoten::records`.**
    - It holds every record kind whose shape is the engine's: the app, scene, layer, layer group, budget, limit,
      bindings, and the code records (module, processor group, processor, component, action). It imports nothing.
    - The world tier's loader imports it, and so does the tool (`@kyoten/cli`), so the generator, the loader,
      `kyoten check` and the JSON Schema export read one set of types.
    - The records that hold a game's own components (a prefab, a placement's `values`) are generated per game, with a
      field per spelling (the naming rule, 2026-11-07).
    - **Considered:** the content records in `kyoten::world` and the code records in the tool only, which gives one
      schema two homes.
  - **Question 6: the action kinds are the general ones,** named for the value a processor reads, not for a device:
    `Digital` (on or off, with `held`, `pressed` and `released`), `Analog`, `Vector2`, `Vector3`, `Pose` and `Text`, as
    suggested on 2026-11-07 ([../FIRST-SLICE.md](../FIRST-SLICE.md) § Questions the owner answers).
    - **Why now:** step 5 generates `Actions`, a field per action, so a kind needs its kama type; this was planned for
      step 8.
    - **Step 5 builds `Digital` only,** in the input module, `kyoten::input`; the others come with KYR-54 at step 8.
      The hello cube's action record says `"Digital"`.
    - The words for the two kinds of binding step, "filter" and "gesture", still wait for step 8.
  - **Question 7: the engine's default budget is one chunk per (zone, layer, prefab).**
    - A game that sets no budget gets the engine's default record: N rows, the archetype's chunk size (question 6,
      choice 4: 16 KiB, at most 128), reserved up front, and `whenFull` is `Refuse`.
    - A zone that places more than that is refused when it loads, and the message names the scene's budget record to
      add.
    - The hello cube sets none.
    - **Amended on 2026-12-28, question 58:** a table holds as many chunks as its records place, at least one.
  - **Settled while preparing it, as how the generator runs rather than a decision:**
    - **The generator writes in two passes.** On a fresh clone `kama query` answers nothing, since the game's
      processors import generated types that do not exist yet. kama says so: *"hello/kama.json lists
      `hello::generated`, but its folder src/generated does not exist — … if a tool generates it, run that first"*.
      - The first pass writes what comes from records alone: `Actions`, `Prefabs`, the prefab types and the random
        keys. Those are exactly the generated types a processor's signature can name.
      - The generator then asks for the signatures, and the second pass writes the passes and the world.
      - *Probed* (`.scratch/step5-main`): with only the first pass's `Actions` written, one
        `--search turn --json` answered `turn`'s parameters with their names, modes and types.
    - **A signature's types come back bare:** `Time`, not `eng::frame::Time`. `--def` at each type finds its
      declaring file, so the generator can map the file to its module, but that repeats kama's module resolution in
      the tool. Filed as [../KAMA_GAPS.md](../KAMA_GAPS.md) KY-39.
- **2026-11-08, the owner: two spellings step 5.1 needed, asked while `kyoten::world` was planned** (the first slice,
  KYR-7).
  - **The zone coordinate is its own type, `ZoneCoord`** (`int32 x, y, z`, in `kyoten::world`). std::math has
    `float32` vectors only, so a zone needed a type. The owner: "ZoneCoord recommendation seems fine for now", and
    asked whether integer vectors are a kama gap. They are, so it is [../KAMA_GAPS.md](../KAMA_GAPS.md) KY-40, beside
    KR-343's `float64` vectors.
    - **Why its own type:** a zone coordinate means one thing, as Minecraft's `ChunkPos` does, and the name leaves
      `Zone` free for a loaded zone.
    - **If kama adds integer vectors,** `ZoneCoord` may hold one inside, and its API and record form (`{ "x": 1 }`) stay
      as they are, so it is the production answer, not a stopgap. kama's std cannot import kyoten, which depends on it;
      kama can take the shape from ours.
    - **Considered:** `Zone`, which a loaded zone's state could not then take; and a stopgap `IVec3` in kyoten until
      kama has one, which loses the coordinate's own name.
  - **`offsetTo` takes the zone size:** `t.offsetTo(other: o, zoneSize: 64)`, an `int32` in metres. A Transform does
    not hold its scene's `zoneSize`, so it is handed in, as every dependency is. How a processor gets the scene's size
    is decided when a game first needs `offsetTo` across zones; the hello cube does not. The owner chose it as
    recommended. **Considered:** a world component holding the scene's grid, decided now; and one zone size per game,
    which keeps `offsetTo(other:)` but drops per-scene sizes.
  - **Built on 2026-11-08** (kama `0.9.881+g4267d2ec`), test-first, 27 cases in `engine/tests/src/world_tests.kama`,
    natively (debug and release) and on wasm under node:
    - **`kyoten::world` is a fenced simulation module** (ai-first-api question 3): its `importsOnly` is
      `["std::math"]`, and an import of `std::time` is refused, *"module `std::time` is not in the `importsOnly` of
      `kyoten::world`"*. `@generate`'s serialization needs no import of its own.
    - **`Transform`** is 52 bytes and **`Handle`** 8 on both targets, held by a case, since N comes from those sizes.
      `Optional<Handle>` is 12.
    - **`rotateY(by:)` turns about the transform's own Y axis,** as Three.js's `Object3D.rotateY` does, and
      **renormalizes**. Without it, 100,000 turns left the quaternion's length at 0.9977, which would scale whatever it
      rotates. From identity, `rotateY(by: 0.5)` gives the correctly rounded `float32` sine and cosine of 0.25, bit for
      bit on both targets.
    - **`offsetTo` takes the zones' difference in `int64`,** so int32's farthest zones do not overflow it; it rounds to
      `float32` once (kama's `cast` from `int64` to `float32` rounds to nearest and does not trap). Taken in `int32`,
      the case traps: *"arithmetic overflow -- int32 - overflowed"*.
    - **A record is laid over `identity()` with `mergeFrom`,** so `{"position": {"x": -20}}` keeps every other field.
      A whole `deserialize` would want every field of each `Vec3` (*"missing field `position.y`"*), which is why
      records merge. A misspelt key is refused by the strict reader: *"unknown field `positon`"*.
    - **`Handle`** has no null (absence is `Optional<Handle>`), orders by slot then generation, and has no wire form
      until slice B's saves.
    - **`ChunkSize::rowsFor(rowBytes:)`** gives `16384 / rowBytes`, at least 1 and at most 128. It is a value type's
      `static fn`, which kama runs both at run time and at compile time, so the generator writes
      `comptime usize N = ChunkSize::rowsFor(rowBytes: sizeof(…) + sizeof(Handle));` and the compiler sizes each
      column for the target. A `comptime fn` would not do: kama refuses one at run time, so a test could not call it.
      *Stopgap:* it counts in `usize`, since kama does not evaluate an `isize` local at compile time (KY-41); it
      returns an `isize` once kama does.
    - **Mutations caught:** the world-axis product order, no renormalization, the zone difference in `int32`, and no
      128 cap each turn a case red.
- **2026-11-08, built: the 32 KiB frame guard (question 6, choice 5) sits in the engine's manifest alone.** The first
  slice's brief put it in the engine's manifest and each example's. One is enough: a dependency's `cflags` apply to
  every consumer's build (kama `docs/targets.md` § What a dependency contributes), so every game on kyoten is guarded
  without saying so, and no game's copy can drift or be forgotten.
  - **Gated on the fact, not the target's name:** each flag is `{ "flag": …, "compileFor": ["!OS_WINDOWS"] }`.
    A `select.TARGET` arm matches only how a build was spelled, so a plain build on a Mac or a bare triple would
    miss it; kama's docs say to gate on the fact.
  - **Held by the suite:** `tools/fixtures/frame-guard` is a game with a 40 KB frame and no flag of its own.
    `tools/test.sh` expects its build refused on every target but Windows, and built on Windows. Seen to fail before
    the guard (*"a 40 KB frame built"* on wasm), then on kama `0.9.881+g4267d2ec`: *"stack frame size (40032) exceeds
    limit (32768) in 'frameguard__kF_main__heavy'"*. The engine's tests and `examples/games/fps` build on wasm with it.
- **2026-11-08, built: `kyoten::records`** (step 5.2, question 4 of 2026-11-08), on kama `0.9.881+g4267d2ec`,
  test-first, 18 cases in `engine/tests/src/records_tests.kama`, natively (debug and release) and on wasm.
  - **Every record kind whose shape is the engine's:** the code records (`ModuleRecord`, `ProcessorGroupRecord`,
    `ProcessorRecord`, `ComponentRecord`, `ActionRecord`), the scene's (`SceneRecord`, `LayerRecord`,
    `LayerGroupRecord`, `BudgetRecord`, `LimitRecord`, `RingRange`), and the app and bindings (`AppRecord`,
    `BindingRecord`), with their enums. Fields and defaults are REFERENCE's tables, and every kind takes a `note`.
  - **A fenced module** (`importsOnly: ["std::collections"]`) that imports no other kyoten module, so a simulation
    module may import it.
  - **Each kind is a `type resource`,** since it holds text, so kama keeps its fields private. Each field carries its
    wire name (`@field(name: "phase")`) and is read through an accessor of that name (`phase()`). kama refuses a field
    and a method of one name, so the field is `phaseField`.
  - **A field with a default is `@field(default)`;** an `Optional` is none when absent; a field with neither is
    required, and refused by name: ``groups.combat.phase``, ``actions.jump.kind``, ``layers.main.budgets.tower.max``.
  - **Collections keyed by name are `SortedMap`s,** so whatever reads them (the generator above all) sees one order,
    whatever the files' order.
  - **A record file is read with `mergeFrom` through `JsonDeserializer.strict`,** laid over the defaults and then over
    the lower content layers. kama merges a map keyed by text per key, as RFC 7396 does: a key the patch names merges
    field by field, one it leaves out is kept, and `null` removes it. That is project-database question 11's merge
    patch, with no code of kyoten's; a case holds it.
  - **Refusals name the field's path:** ``unknown field `processors.fire.aftr` ``, ``unknown field `app.titel` ``,
    *"`Updte` is not a `Phase` (at `processors.turn.phase`): expected `Input`, `Update`, `Constraints` or
    `Output`"*, and a fractional `zoneSize` is *"type mismatch at `zoneSize`"*.
  - **Where each record sits in its file,** as the decided examples have it: a module's records file and a zone file
    hold the module's and the zone's own record at their top (`{ "rate": 30, … }`, `{ "place": … }`), so
    `scene.records.json` holds the scene's. A content file at the root of `content/` holds keyed sections
    (`{ "app": … }`, `{ "prefabs": … }`, `{ "bindings": … }`), and since prefabs are a game's own, its full type is
    generated per game around `AppRecord` and `BindingRecord`.
  - **Not here yet:** a scene's `bounds` and `worldGenerator`, which come with more than one zone (KYR-61), so a scene
    naming them is refused as an unknown field until then; and the cross-record rules (a processor names a phase or a
    group), which are `kyoten check`'s.
  - **Mutations caught:** a lost `default`, a wrong default, a required field made optional, and a misspelt wire name
    each turn a case red.
- **2026-11-09, the owner: step 5.3's four questions, before the `kyoten` tool was built** (the first slice, KYR-7).
  Each was probed on kama `0.9.886+g2159ce21`, in `.scratch/step5-tool`.
  1. **The generator finds each component by asking the compiler, and no record has to list one.** A prefab names its
     components (`"Spin"`, `"Transform"`), and the tool resolves each name to the type kama declares. A component
     still needs no record unless it changes a default, as REFERENCE's rule has it.
     - **On a fresh clone** every query fails until the generated module exists (*"hello/kama.json lists
       `hello::generated`, but its folder src/generated does not exist"*), and so does `--symbols` on one file. So the
       first pass writes every generated name the records imply: `Actions` whole, and each prefab type, its id and
       `Prefabs` as bare names. Then `kama query --search ""` lists every symbol in the game with its file, one
       query. *Probed:* it answers through the type errors those stubs leave in processor bodies (`turn` reads
       `input.faster.held` while the stub `Actions` has no `faster`). The prefab types are then written whole.
     - **A dependency's components** (the engine's `Transform`) need a query of their own, rooted at the dependency's
       manifest, since `--search` answers only for the package it is pointed at. That re-checks the whole dependency.
       *Measured* with the pin's binary, warm: 2.7 s for the engine, the same as `kama check engine/kama.json`
       (2.6 s), against 1.0 s for the probe game's own query and 1.0 s for its `kama check`. The owner was first shown
       3.6 s, 2.0 s and 1.9 s, measured through `tools/kama`, whose own start adds about 0.7 s to each, while the
       packages' suites ran. It is the part that grows, with the engine, so each dependency's answer is cached in the
       game's `out/`, keyed by a hash of its sources, and asked again only when they change. KY-45 asks for one query.
     - **A component is an exported `type value`** that a prefab or a processor names. A name that finds a resource, a
       function or nothing is refused, naming the prefab and the key.
     - **The owner asked** whether listing every component would touch each new module and duplicate the code. It
       would: a `"Spin": {}` says only that the type is a component, and it would break "records hold only what
       differs from the defaults". On the cost: "8s to 2s doesn't sound like much but if that can grow that is not
       good." What grows is the dependency's query, so that is what is cached.
     - **Considered:** every component listed in its module's records file, so records alone answer, quickly but
       redundantly; and a list the engine keeps of its own components, which saves its query but leaves a
       third-party package with components needing one too.
  2. **A component with defaults elects a `default ctor`,** as `Transform.identity()` does. kama builds nothing by
     default (its `SPEC.md` § Construction), so the generator lays a record over `T.default()` with `mergeFrom`, as
     steps 5.1 and 5.2 do. A component without one (`Actions`, whose `player` is required) must be listed in every
     prefab that has it, and is read whole.
     - *Probed:* `Spin.default()` reads with `public default ctor make() { }`. Without it, kama refuses *"`Spin` has no
       `default` constructor — electing one is the type's own choice; mark its canonical zero-arg ctor `default ctor
       name()`"*, in the generated file, so the tool names the prefab and the component itself. `kama query` does not
       say which ctor a type elected (KY-44).
     - The hello cube's `Spin` takes its ctor on its one line and drops `of`, so the count stays 15.
     - **Considered:** reading `{}` through each component's reader, which fails for `Transform`, whose `Vec3`s want
       every field when read whole (step 5.1).
  3. **`Actions.player` is an `int32`, numbered from 1,** as the record writes it, with no default. KYR-54 may wrap it
     in a player type with the same record form. *Probed:* `{}` is refused (*"missing field `player`"*), and so is an
     action written in a record (*"unknown field `faster`"*), since each action's `Digital` is `@skip`.
  4. **The tool finds kama** from `--kama <path>`, then `$KAMA`, then `kama` on `PATH`, where kama's toolchain shim
     applies a project's pin. The owner: "I guess we can also pass the path of kama to the tool as well… that is
     typical". The engine manager ([version-manager.md](version-manager.md)) may refine it without a break.
  - **Also probed:** `Digital` read in a fenced module; generated files under `src/generated/` with the header, and
    `generated` listed with `std::collections` in its `importsOnly`; and a content file read with its prefabs held as
    `JsonValue`, their component keys in file order. The strict reader takes a key written twice in one file, and
    the last silently wins: KY-43.
- **2026-11-09, built: the `kyoten` tool's first pass** (step 5.3, with the four questions above), on kama
  `0.9.886+g2159ce21`, test-first.
  - **`kyoten::input::Digital`:** `held`, `pressed` and `released`, off by default, 3 bytes on every target, in a
    fenced module (`importsOnly: []`). 3 cases; the engine's tests are 99. How `pressed` and `released` are set
    across steps is step 8's.
  - **`@kyoten/cli`, in `tools/kyoten/`, built with `-o kyoten` and listed in the workspace:** `generate`, `check`,
    `build`, `run` and `clean`, each naming the game's `kama.json` as kama's commands do. `--kama <path>` names the
    compiler, else `$KAMA`, else `kama` on PATH, and every other flag goes to kama unchanged.
  - **What the first pass writes,** into `src/generated/`, each file under the header:
    - `actions.kama`: `Actions`, with the required `int32 player`, one `@skip` `Digital` per action and
      `Actions.forPlayer(player:)`;
    - `prefabs.kama`: per family, `<Base>Prefab` (`@generate(of)`, a public field per component, named for its type
      in lowerCamel) and `<Base>PrefabId` (`@generate(Equatable)`, a ctor per member named for it, the base its
      `default ctor`); then `Prefabs`, with `<base>(id:)` per family, which the loader fills (step 5.5).
  - **How a run goes:** the records are read strictly (each module's actions, and the content's prefabs, bindings and
    app; `content/scenes/` is the loader's); names, bindings and variants are checked; every generated name there
    must carry the header; `actions.kama` and the prefab names are written; kama is asked for the game's types, and
    for each dependency's unless its cache holds; the prefabs resolve into families; `prefabs.kama` is written whole;
    and every generated file the run did not write is deleted. A refusal at any step leaves every file as it was, and
    one run names every problem it finds, each with its file and the fix.
  - **Measured** on the `spin` fixture with the pin's binary: a fresh `kyoten check`, asking for the game and its two
    dependencies, took 3.3 s, and a warm one 0.5 s, against 0.34 s for `kama check` alone. `actions.kama` is
    written only when its text changes; `prefabs.kama` is written twice every run, its names and then whole, so kama
    rebuilds its object each time. Skipping the names when they have not changed is left until it is measured to
    matter.
  - **Tested** by `tools/kyoten/tests/`, one program `tools/test.sh` runs with the tool, the pin and the fixtures
    handed to it: 43 cases natively, and 2 more when `emcc` and node are there (`spin` built for wasm and run under
    node). Its fixture games: `spin`, the hello cube without `Mesh` (step 9's), with a variant in its base's family, a
    variant that adds components and so has a family of its own, one key written by its full path, and `glow`, a
    package of components other than the engine; `names` and `components`, every refusal, each naming its record;
    and `nogen`, a manifest that does not list `generated`.
  - **Mutations caught:** no header check, stale files kept, a bare name two components share taken as the first,
    no reserved-word check, a variant that adds a component merged into its base's family, the cache ignoring its
    hash, a refusal after the first pass keeping its files, an action two modules declare kept, and a resource taken
    as a component each turn a case red.
  - **Found on the way:** KY-46, `==` with a `T.default()` operand refused as if the type had no `Equatable`; the
    `spin` fixture compares ids through locals until kama fixes it.
  - **Left to later rows:** a module's own `<module>.generated.kama` (random keys); the second pass's tables, passes
    and world (5.4); the loader that fills `Prefabs` from the prefabs' values (5.5); a prefab's `layer`; the field
    spelling for two components of one name in one prefab, refused until it is decided; and naming the record behind
    an error kama finds in generated code.
- **2026-11-09, the owner: step 5.4's two questions, before the second pass was built** (the first slice, KYR-7).
  Each was probed on kama `0.9.886+g2159ce21`, kyoten's pin.
  1. **A processor parameter's type is resolved through its own file's imports, until kama answers KY-39.** The
     game's `kama query --search "" --json`, which the tool already runs, lists every function with its parameters
     (`"params":[{"name":"s","mode":"ref","type":"Spin"}, …]`), so the second pass asks kama nothing new. But each type
     comes back bare (`Time`), and so do `--type` and `--sighelp` at it.
     - **kama's visibility is per file:** every name a signature uses is declared in that file, imported by its
       module's path (`kyoten::frame::Time`), or imported scope-less from the file's own module (`Spin`). The file's
       import block therefore names each type's module, and the tool reads it: text kama has already checked.
     - **It is one function in the tool,** and KY-39's answer, the full path in the query's answer, replaces it. The
       owner: "sounds like option 1 is a good workaround and easy to replace when kama addresses your gap".
     - *Measured* with the pin's binary, warm, on `.scratch/step5-tool/hello`: the game's `--search ""` took 1.06 to
       1.09 s, and a `--def` query 1.00 to 1.03 s. A `--def` asks about one file, so it would be paid again for every
       file that holds processors.
     - **Considered:** `--def` at each parameter's type, the workaround KY-39's row first named. kama answers it, but
       its cost grows with the game.
  2. **A world component is declared by its component record, `"store": "World"`,** a third case beside `Table` and
     `Side`.
     - It is a field of the generated world, starting from its `default ctor`, and is handed only to the processors
       that name it. A record is laid over its default once content first sets one (the loader's, step 5.5).
     - `Zone`, a world component held once per zone, joins it when a scene has more than one zone (KYR-61).
     - A prefab that lists a world component is refused: the world holds one, not each entity.
     - **Considered:** a `worldComponents` section of the module record, which splits one kind of record in two; and
       leaving the spelling to step 9, when render's `Environment` is the engine's first.
- **2026-11-09, built: the `kyoten` tool's second pass — the tables, the passes and the world** (step 5.4, with the
  two questions above), on kama `0.9.886+g2159ce21`, test-first.
  - **The engine's part** (`043f75a`):
    - `kyoten::records::Store` gains `World`; `Zone` is refused until a scene has more than one zone (KYR-61).
    - `kyoten::frame::Rate`: a processor at `hz` runs every base/hz steps of the base clock, from step 0, and is
      handed its own rate's dt with the base step's index. `Rate::baseOf` is two rates' least common multiple, in
      `int64`, and `Rate::defaultHz`, 60, is the engine's rate for a simulation processor that neither its record nor
      its module rates (KYR-55's gameplay default), one constant the tool and the engine share.
    - `kyoten::world::Lookup`: handles issued slot by slot from generation 0, each slot's `Place` (table, chunk, row,
      `int32`s, since a save will hold them), and a stale or unknown handle answered gone. Freeing and moving rows
      come with `Destroy` and the queues. The world tier's `importsOnly` gains `std::collections` for it.
    - 15 cases; the engine's tests are 114.
  - **What the tool reads now:** every module's records files whole; the game's free functions with their
    parameters, from the same `--search ""` answer the first pass already runs, so no query was added; and each
    parameter's type through its file's import block (`tools/kyoten/src/imports.kama`, KY-39's stopgap). kama gives
    a by-value parameter's mode as `value`.
  - **The schedule** (`tools/kyoten/src/schedule.kama`):
    - Each processor record meets its function in its module. Its phase is its own or its group's; its rate is its
      own, else its module's, else 60 Hz, and an Output processor takes none; only a Constraints processor or group
      iterates.
    - Built parameters: `ref C` and `const ref C` (a table component), `ref W` and `const ref W` (a component whose
      record says `"store": "World"`), `Handle` by value and `const ref Time`. The other decided parameters are
      refused as not built yet, and anything else as no parameter, naming the list.
    - Each phase's order: its groups and its ungrouped processors at the top, each group's processors inside it;
      `after` and `before` between siblings, `first` and `last`, ties by full path; a circle is refused, naming it.
      The no-conflict rule (frame-phases question 5): two processors with no order between them may not write what
      the other reads or writes.
    - The base clock is the rates' least common multiple. Above 1,000 Hz the tool warns, naming the rates and, for
      each rate the others' base does not hold, the nearest rate that divides it, where one is within a quarter of
      it: 7, 11 and 60 Hz give 4,620 Hz, with 7 Hz as 6 Hz and 11 Hz as 10 Hz.
    - Every refusal names its record's or its code's file and the fix, one run names them all, and a refusal leaves
      every file as it was.
  - **What the second pass writes,** into `src/generated/`, split as the naming rule's rule 5 has it:
    - `tables.kama`, which imports no processor: per family, a chunk `type value` with a column
      `InlineDynamicArray<C>#(rows_<family>)` per component and one of handles, and a table `type resource` holding
      its chunks in one `FixedArray` allocated once (the default budget, one chunk), whose `add` takes a prefab's
      values and a handle the lookup issues at the row's place, or refuses when every chunk is full. The row count is
      `comptime int32 rows_<family> = cast<int32>(ChunkSize::rowsFor(rowBytes: sizeof(…) + sizeof(Handle)))`.
    - `passes.kama`, the only file that imports processors, each as `run_<path>`: one function a phase, each processor
      in the phase's order, gated by its `Rate`, repeated by its iterations (a group's as A, B, A, B), over every table
      whose family has all its components, chunk by chunk and row by row; Output with the frame's `Time`.
    - `world.kama`: `GameWorld implements kyoten::frame::World`, holding the lookup, each table and each world
      component from its `default ctor`, its base rate as `comptime int32 baseHz`, the four phase calls, and
      `create_<family>(prefab:)`, which the loader (step 5.5) and later `Create<P>` call.
    - Every name in them is the generator's own (rule 5). Each name it writes into a game's namespace has an
      underscore (`table_cube`, `pass_update`, `run_spin_cube_turn`, `entity_handle`), which no record's name has.
  - **Settled while building it, each probed on the pin:**
    - **A chunk's columns are `InlineDynamicArray`s,** which need no value per place: a component without a
      `default ctor` (`Actions`) can be a column, and every vacated place is zero, so equal chunks are equal bytes
      (question 2). An `InlineArray` column needs a fill value per type. An element of one feeds a processor's `ref`
      parameter (`.scratch/step54-chunk`).
    - **The row count is a module-level `comptime`:** one declared inside the chunk type is not inferred in its
      columns' initializers.
    - **A pass reaches the tables and the world components through `friend` grants,** since a resource's fields are
      private; a grant names a function from another file of the module (`.scratch/step54-friend`). kama refuses
      `__` inside a name, so the aliases use single underscores.
  - **Tested** by `tools/kyoten/tests/`, on three new or grown fixtures:
    - `spin`, the hello cube without Mesh, now with `view::show`, an Output processor in render's place: two cubes,
      one with `faster` held, stepped 60 times through `kyoten::frame::step`, each cube's rate and rotation the same
      bits as the same turns made by hand, natively (debug and release) and under node.
    - `schedule`: processors at 60, 30 and 50 Hz on a 300 Hz base, each run's dt and step exact; a Constraints group
      iterating twice in its stated order, against its names' order (1212); a world component summing what a writer
      before it wrote (1830); Output once a frame through `frame`, fed one second in 60 frames (300 steps settled, none
      discarded); and a crate whose chunk is at the 16 KiB target, built for wasm under the 32 KiB frame guard.
    - `processors`: every refusal above, in one run.
    - The tool's tests are 101 cases with the wasm legs.
  - **Measured** on `spin` with the pin's binary, warm, nothing else running: `kyoten generate` 0.75 s, of which the
    game's one `--search ""` query, there since step 5.3, is 0.73 s; `kama check` 0.67 s; `kyoten check`, the two
    together, 1.4 s. Step 5.3 measured 0.5 s and 0.34 s on the smaller game it had. The second pass added no query;
    the query and the check grew with the game's code, the generated world and the `view` module among it.
  - **Mutations caught,** each turning a case red: gating off by one in the passes, a group's iterations ignored, a
    stated order reversed, the base step's `Time` handed to every rate, the base taken as the largest rate, a
    processor run on a family missing one of its components, a parameter not resolved through its file's imports,
    the no-conflict rule off, a circle of orders accepted, a write in Output accepted, and a world component in a
    prefab accepted.
  - **Found on the way:** KY-47 (an `InlineDynamicArray` keeps its length in an `isize`, so a component holding a
    bounded list is a different size natively and on wasm, and its chunk holds 75 rows natively and 78 on wasm in the
    probe). A fixed array in a component has no serialization yet, which is kama's KR-342, already scheduled.
  - **Left to later rows:** required components and the module `static` refusal (step 5's remaining scope, at the start of 5.5);
    the engine's and dependencies' own processors and world components (step 9, with render); the clock's owed-step
    cap counting only steps with work, as frame-phases question 2 decided, before a game's base passes 60 Hz (the cap
    of 5 counts base steps, so a 300 Hz base below a 60 Hz display discards steps); `Prefabs` and the queues as
    parameters; checking that the generated module's `importsOnly` lists each module with processors, which kama
    names today; and naming the record behind an error kama finds in generated code.
- **2026-11-09, the owner: step 5.5's four questions, required components** (the first slice, KYR-7), before they
  were built. Each was asked with a recommendation and answered as recommended.
  1. **A requirement adds, never overwrites.** A required component a prefab lists keeps the prefab's values; a
     requirement adds only what the prefab lacks.
     - **Why:** the prefab is where a component's starting values are written. Bevy's required components are added
       "if it was not manually specified" (question 7's prior art).
     - **Considered:** the requirement's default overwriting the prefab's values, and refusing a prefab that lists a
       component another requires. Either leaves no way to start a required component from other values.
  2. **A variant that drops a component its other components still require is refused,** naming the component that
     requires it and the fix: "drop `Mesh` too, or keep `Transform`".
     - **Why:** a missing requirement is a build error, not a surprise in play (question 8, 2026-11-06).
     - **Considered:** adding it back with its default, which makes the `null` silently do nothing; and dropping the
       component that requires it as well, which removes a component the record kept.
  3. **A requirement names only the component,** `"requires": ["Material"]`, never values. It starts from its
     component's default, and a prefab that wants other values lists it (answer 1). This closes what question 8 left
     open on 2026-11-06.
     - **Why:** a component's starting values come from one place (REFERENCE § One way to do each thing).
     - **Considered:** `"requires": { "Material": { … } }`, a second place a component's starting values come from.
  4. **The tool reads a ctor's source line to learn whether it is the `default ctor`, until kama's KR-360 marks it**
     (KY-44). The query already gives each ctor's file, line and column, and one function reads the text before the
     column for `default ctor`: text kama has already checked, as `imports.kama` reads import blocks for KY-39.
     KR-360's mark replaces it.
     - **Why:** a required component without defaults that a prefab does not list is refused, naming the component
       that requires it (question 8), and the loader needs the same fact for every component: a record laid over its
       default, or read whole.
     - **Considered:** waiting for KR-360, with kama's error in generated code, which names neither the prefab nor the
       component that requires it, until then.
  - **Also settled, in the plan the owner approved the same day:**
    - **Requirements are transitive,** closed over each prefab's explicit set: its base's explicit set with its own
      keys added and its `null`s dropped. A variant that drops `Mesh` loses a `Transform` only `Mesh` required.
      Families compare the closed sets, so a variant that adds only what its base already requires stays in its
      base's family.
    - **A circle of requirements is allowed:** it means the components always come together, and the closure ends.
    - **A requirement resolves as a prefab's key does:** by its bare name while exactly one type has it, else by its
      full path. It names a `type value` that is no world component.
    - **The mapping is visible in the generated prefab type:** each field a requirement added says `// required by`
      the component that required it. The query that answers it is KYR-25's.
    - **The game's own component records only, for now.** A dependency's or the engine's (`Mesh` requires a
      `Transform` and a `Material`) arrive with step 9, when the tool reads those records.
  - **The module `static` refusal, probed** on the pin: `kama query --search "" --json` gives a module `static` as
    `"kind":"static"`, with its `uri` and `line` (`../kama/tests/app_loop.kama`'s `static int32 result = 0;`), and a
    module `comptime` as `"kind":"constant"`. kama allows `static` only at module scope (its `docs/KEYWORDS.md`: a
    type holds no static storage), so each `static` entry is a module `static`. The tool refuses each one in the
    game's package, its root module included, naming its file and line and pointing to a world component (the
    decision of 2026-11-07). A dependency is not checked.
- **2026-11-09, built: required components and the module `static` refusal** (step 5.5's first part, with the four
  questions above), on kama `0.9.886+g2159ce21`, test-first (`dc785f3`).
  - **The module `static` refusal:** the game's `--search ""` answer, which the tool already ran, keeps each
    `"static"` entry with its file and line, and `kyoten generate` refuses each one, at `src/bad/counter.kama:2`:
    "module `static` `hits` sits outside the world, where a save, a rollback or a replay does not restore it, and
    each isolate holds its own copy: hold it in a world component, a component record with `"store": "World"`". No
    query was added.
  - **Required components** (`tools/kyoten/src/prefabs.kama`):
    - Each component record's `requires` resolves as a prefab's key does, and is refused when it names no type, a
      bare name two types share, anything but a `type value`, or a world component; a world component that requires
      anything is refused, since no entity holds it.
    - A prefab's listed components (its base's, with its own added and its `null`s dropped) are closed over the
      requirements, breadth first, each added once, so a circle ends. Families compare the closed sets.
    - Refused, naming the prefab and what requires it: a `null` that drops a component a remaining one requires, and a
      component a requirement adds whose type elects no `default ctor`, with the fix (list it, with its values).
    - In `prefabs.kama`, each field a requirement added says ``// Required by `<path>`.``, the visible mapping. The
      tables and passes take a family's components as before, so a processor runs on a family that has them only by
      requirement.
  - **The `default ctor`, read from its line** (`ctorIsDefault` in `tools/kyoten/src/index.kama`, KY-44's stopgap):
    the same answer's `"ctor"` entries give each ctor's file, line and column, and the two words ahead of its name
    must be `default ctor`. Each type's flag is cached with a dependency's answer, which now carries a `format`
    (`cacheFormat()`, 1): an answer of another format is asked again, so a cache written before is never read as if
    it knew which ctor is the default.
  - **Tested** by `tools/kyoten/tests/`:
    - `requires`, a new fixture: `Wheel` requires `Axle`, which requires the engine's `Transform`; `Hub` requires
      `Axle` and `mill` lists it with values; the variant `oiled` lists only what `cart` already requires and stays in
      its family; `Driver` requires `Actions`, which has no `default ctor`, and `carter` lists it; `Left` and `Right`
      require each other. `main` names every field of every family's prefab, and `grow`, reading the `Transform` a
      cart has only by requirement, is seen to run on it.
    - `components`: the seven refusals above. `processors`: the module `static`. `spin`: a cached answer of another
      format is asked again.
    - The case "required components wait for their part of step 5" went with the refusal it held, since the feature
      is built.
  - **Mutations caught,** each turning a case red: the closure not transitive, families compared by their listed
    components, a requirement overwriting a listed component, the dropped-but-required refusal off, the no-default
    refusal off, a requirement naming a world component taken, every ctor read as the default, none read as it, the
    cache's format ignored, and the `static` refusal off.
    - The format's case first passed with the check removed: the case before it leaves glow's cached hash stale, so
      glow was asked again whatever its format said. It now caches glow afresh, and sees it cached, before it changes
      the format.
  - **Not measured:** kama's own session was building on this machine (`make`, `clang++`) when the timings were taken,
    and `kama check` on `spin`, whose code had not changed, took 0.89 to 0.92 s against step 5.4's 0.67 s. `kyoten
    generate` took 0.92 to 1.03 s on `spin` and 1.06 to 1.15 s on `requires` under that load. The tool asks kama
    nothing new; the `default ctor` is read from files the query already named, one read a file.
  - **Left to later rows:** requirements in a dependency's or the engine's component records (step 9, with render's
    `Mesh`); question 1's own test, a listed required component keeping the prefab's values, which needs the loader
    that reads values; and the query that answers where a component came from (KYR-25).
- **2026-11-09, the owner: the loader's four questions** (step 5.5's last part, KYR-7), before it was built. Each was
  probed on kama `0.9.886+g2159ce21` (`.scratch/step55-loader`) and asked with a recommendation. The owner asked
  whether the first two were the production answer before choosing them; the reasons below are what was said.
  1. **The loader is a new engine module, `kyoten::content`, outside the simulation's fence, with a generated part in
     the game's root module.**
     - `kyoten::content` holds the `RecordSource` contract, the folder source and the layer stack, and imports what
       reading needs (`std::fs`, `std::serialization`, `std::collections`, `kyoten::records`). The game-shaped part,
       which reads prefab values into `Prefabs` and a zone's placements into `create_<family>`, is generated into the
       root module's `src/<game>.generated.kama`, where step 7's `run` will call it. Tests call it directly until then.
     - **Why:** `kyoten::world` and a game's `generated` module are fenced from `std::fs` by the simulation rule
       (ai-first-api § Decided, question 3, item 5), since reading files is not deterministic and the simulation is
       only handed data; Bevy's asset server sits apart from its ECS for the same reason. The content stack is a part
       of the engine of its own: folders now, then packs, mods, DLC, provenance and hot reload (project-database
       § Decided), and the content delivery tool (KYR-66). The generated part exists because prefab and placement
       values are each game's own types (step 5's question 4, 2026-11-08).
     - **The folder source is the development one.** A shipped game reads packs, and on the web a pack is fetched,
       which is asynchronous, so `RecordSource` is shaped for a pack to fit behind it: the loader is handed sources
       already open and runs once they are ready.
     - `engine/content/` starts when its first record does (step 7's window); the stack takes the engine's source
       first once it exists. *(Built 2026-11-20: the app record's window, 1280 x 720, the engine's layer opened first
       by the generated `run`; target-platforms § Decided, step 7's Built entry.)* REFERENCE's "the world tier's loader" now names `kyoten::content`.
     - **Considered:** building the loader with the platform seam at step 7, which leaves step 5 ending without one;
       and widening `kyoten::world`'s fence, which breaks the simulation rule.
  2. **A record is laid over a component as a subtree, with `mergeFrom`, in layer order.** Each content file's prefabs
     are read as `JsonValue` trees, as the tool already reads them; each component's subtree is laid over the
     component's `default ctor` through the strict reader, in order: the engine's content, the game's, a base prefab,
     its variant, a placement's `values`. A component without a default is read whole. A refusal names the file, the
     prefab and the component: "prefab `typo`, `Spin`: unknown field `rat`".
     - *Probed,* natively and under node (its content arriving through `preloadFiles` in a 263-byte `.data`):
       `"position": {"x": -20}` over `Transform.identity()` gave x -20 with scale and rotation kept; a variant's rate
       4 over its base's 2 kept the base's limit; `Seat`, with no default, read whole, and `{}` was refused
       (``missing field `player` ``); a typo was named (``unknown field `rat` ``), relative to its subtree, so the
       loader prefixes where it is.
     - **The stopgap is one function:** each subtree is serialized back to text and parsed again, because kama has no
       reader over a parsed `JsonValue` (KY-48, filed the same day). It costs a second parse at load, never in a step;
       KYR-24 measures load times. The owner: "option 1 is the ideal and production grade but will need to be
       unblocked to be optimal by the kama gap".
     - **Considered:** a generated record type per family, read straight from the text. A prefab's family must be
       known before its value is read, and a mod's variant arrives without a build, so the file is read as a tree
       first anyway.
  3. **A game whose `content/` its manifest does not preload is refused, naming the line:**
     `"preloadFiles": ["content@/<game>/content"]`, as a manifest that lists no `generated` module is. **Why:**
     `kama.json` is the game's own file, and on wasm its content reaches the program only through that line
     (project-database § Decided, 2026-11-08). **Considered:** the tool writing the line into the game's manifest.
     **Asked again the same day, after a probe of kama's `std::asset`, and kept** (project-database § Decided,
     2026-11-09): a dependency cannot ship assets, so the engine's content could not come that way, and `std::asset`
     becomes the shipped and Quest source behind `RecordSource`.
  4. **The tool checks the first scene's zone files at build time too:** a placement naming no prefab, a `values` key
     naming no component of its prefab's family, and a placement's `group` or a layer other than `main` (not built
     yet) are refused, so a typo is a build error. The loader refuses the same, in the same words, when it arrives
     later, as a mod's would. **Considered:** checking scenes only when they load, at run time.
- **2026-11-09, built: kama's fixes taken** (`0c6f9fe`), on kyoten's pin, moved to `0.9.899+gf32373ea` as a commit of
  its own (`e3e6164`), test-first. Each gap's repro passed on the new binary first ([../KAMA_GAPS.md](../KAMA_GAPS.md)).
  - **`ChunkSize::rowsFor` counts in `isize`** (KR-357, closing KY-41 and KY-42), as question 6, choice 4 meant. The
    generator writes `cast<int32>(ChunkSize::rowsFor(rowBytes: cast<isize>(sizeof(…) + sizeof(Handle))))`.
  - **The tool's two KR-360 stopgaps are gone** (closing KY-39 and KY-44; step 5.4's question 1 and step 5.5's
    question 4, each replaced as the owner was told it would be):
    - A processor's parameter is classified by the `path` kama gives its type: `const ref Tick`, imported
      `as Tick`, is `kyoten::frame::Time`. A primitive or a name that resolved to nothing keeps its spelling, with no
      `::`, and is refused as before. `tools/kyoten/src/imports.kama` is deleted.
    - A type's `default ctor` is read from the signature kama marks (`default ctor make()`). `ctorIsDefault` is deleted.
    - Each type carries whether its module exports it, so the cache's format is 2.
  - **A component its module does not export is refused by name,** before kama's error lands in generated code. This
    covers a prefab's key, a `requires` and a component record:
    ``prefab `safe` names `Secret`, which module `components::towers` does not export: add `Secret` to its file's
    `export { … }`, since a component is an exported `type value` ``.
    - A bare name resolves among the exported `type value`s only, so another module's private type of the same name
      leaves it unambiguous.
  - **A key written twice in a records file is refused** (KR-359, closing KY-43), naming the file and the key:
    ``content/twice.records.json: duplicate key `prefabs.twice` ``.
  - **The prefab ids compare directly** in the fixtures (KR-358, closing KY-46).
  - **A bounded list is one size on every target** (kama 0.9.896, closing KY-47). The `schedule` fixture's `crate`, a
    48-float list, fills its one chunk with 80 rows natively and on wasm, then the table refuses. On 0.9.886 it was
    200 bytes natively, so 78 rows.
  - **Tested:** the tool's tests are 126 cases with the wasm legs, and the engine's are 114. Nine mutations each turn
    a case red:
    - a parameter resolved by its bare name;
    - the export check off, for a full path, for a bare name's private match, and for a component record;
    - a bare name counting private types;
    - the `default ctor` mark ignored, and every ctor read as the default;
    - the cache's format left at 1;
    - `exported` not read.
  - **Measured,** warm, with nothing else running: on `spin`, `kyoten generate` took 1.17 to 1.39 s and `kama check`
    1.24 s, against step 5.4's 0.75 s and 0.67 s. Neither the compiler nor the tool explains it: both pins check the
    tool's own package in the same 7.7 to 8.0 s, and the tool asks kama nothing new. KYR-24's load-time work should
    measure on a quiet, fixed machine.
- **2026-11-09, built: `kyoten::content`, the loader's engine half, and the `preloadFiles` rule** (step 5.5's last
  part, with the loader's four questions above), on kama `0.9.899+gf32373ea`, test-first.
  - **The module,** `engine/src/content/`, outside the simulation's fence. Its `importsOnly` lists `std::fs`,
    `std::io`, `std::memory`, `std::collections`, `std::serialization::text::json` and `records`; a module of the
    engine's own package is named bare. It holds:
    - `RecordSource`, a contract of three `const fn`s: `name()`, the label a refusal names its files by; `files()`, every
      `*.records.json` under it, `/`-separated and sorted, as found when it was opened; and `text(path:)`. The loader is
      handed sources already open, so a pack fetched on the web fits behind it later.
    - `FolderSource.open(root:, label:)`: it walks the folder with `std::fs`, leaving out hidden names as kama's asset
      record does, and a missing root is `NotFound`.
    - `LayerStack`: owned sources, lowest first, each `push` the highest.
    - `ContentFile`, `ZoneFile` and `PlacementRecord`: the file shapes the loader and the tool both read strictly, with
      component values kept as JSON.
    - `readContent(stack:, no:)`, which gives a `Content`: each prefab's tree in every layer that writes it, the first
      scene, and its placements.
    - `layOver` and `readWhole`, generic over `MergeDeserializable`, which the generated half calls per component.
    - `subtreeText`, KY-48's stopgap, the one function that writes a subtree back to text.
    - `LoadRefusals`, every refusal as `<file>: <what>`.
  - **Settled while building it:**
    - **The merge order:** a component starts from its `default ctor`. Then come its prefab chain's subtrees, base
      first, each prefab's layers lowest first, so a prefab is merged across layers before its variant applies. A
      placement's `values` go last. With one layer, the game's, this is the decided list, and it says what a second
      layer means.
    - **A component is spelled by its bare name or its full path,** both accepted. The generated half hands the loader
      each component's spellings.
    - **A placement is read whole, not merged,** so one that names nothing to place is refused, saying the two ways to.
      A zone file's placements are read one by one, so one refusal keeps the rest:
      ``content/scenes/hello/zone.0.0.records.json: placement `e` names nothing to place: write `prefab`, one of the
      content's, or `model`, a model's path inside the content folder`` (a missing `prefab` until `model` was built,
      2026-12-28).
    - **Only what is built is accepted:** the zone at the origin (`zone.0.0`), the layer `main`, and no layer groups;
      the rest is refused, naming KYR-61. `scene.records.json` is not read yet; its layers and limits come with that
      row.
    - **Within one layer a prefab or a placement is written once,** and the refusal names both files.
    - **A refusal is named once,** however many components meet it (a variant whose base no layer writes).
  - **The `preloadFiles` rule:** a game with `content/` whose manifest does not list
    `"content@/<game>/content"` is refused at `kama.json`, showing the line to add. Every tool fixture with content
    preloads it, and the test harness runs node from a web build's own folder, where emscripten looks for the `.data`
    file.
  - **Tested:**
    - The engine's tests are 153 cases, 39 new, natively debug and release and on wasm under node. The folder source's
      cases write their own folder: beside the test binary natively, and in emscripten's memory file system on wasm,
      so the engine's tests need no `preloadFiles`. The rest run on a `RecordSource` held in memory, handed in.
    - The tool's tests are 128 cases with the wasm legs.
  - **Mutations caught,** each turning an engine case red:
    - layers laid highest first, and a variant before its base;
    - hidden or non-records files listed;
    - a prefab written twice in one layer kept;
    - a `null` on a family's component, and a key naming none of its components, kept;
    - a placement's group or layer, and a zone other than the origin, taken;
    - `app.firstScene` ignored;
    - refusals not deduplicated;
    - a placement merged rather than read whole;
    - `readWhole` with nothing to read (it panics, so the suite fails).
  - **Fixed on the way:** `tools/test.sh`'s failure path ran `tail -20` over two files, which the shell refuses; it is
    `tail -n 20` throughout.
- **2026-11-09, built: the loader's game-shaped half, and the first scene's zones checked at build** (step 5.5's last
  part, which ends step 5's build of KYR-7; the import check is step 6), on kama `0.9.899+gf32373ea`, test-first.
  - **The engine gained:**
    - `readScene`, the scene half of `readContent`, given the prefab names and the app's first scene;
    - `notMainLayer`, the one wording of a layer refusal;
    - `LoadRefusals` as an `Error` whose message is every line, so a load returns it in a `Result`.
    - A prefab or placement written twice in one layer is refused in the tool's existing words.
  - **The tool writes `src/<game>.generated.kama`,** in the game's root module, under the header rule:
    - `contentFolder()`, which returns `folderFor(game:, native:)`: `/<game>/content` on the web, and natively the
      content folder made absolute. The engine makes the choice per target, so the game's generated code names no
      target. A first version wrote the choice as `@compileFor` in the generated file, which made `kama check` analyze
      the game twice, in two configurations, so the choice moved into the engine.
    - `openContent()`: the stack, its one layer the content folder; a game with no `content/` gets an empty stack.
    - `loadPrefabs(content:)`, a `Result<Prefabs, LoadRefusals>`, built from `prefab_<family>`, one per member in the
      `PrefabId` order:
      - it runs `checkPrefab`;
      - each component with a `default ctor` starts from `T.default()` and is laid by `layOver`;
      - each without one is read by `readWhole`. Every component is read before any result is unwrapped, so one load
        names every refusal.
      - A prefab the build does not know, and a built prefab that no content file writes, are refused.
    - `placeFirstScene(world:, prefabs:, content:)`, a `Result<isize, LoadRefusals>`, built from `place_<family>`:
      - it runs `checkValues`;
      - it starts from its prefab's value and lays the placement's subtrees;
      - it calls `create_<family>`, and a full table is refused.
    - Each component's keys, `keys_<family>_<field>()`: its bare name while exactly one exported `type value` has
      it, and its full path. This is the rule the tool reads a record's key by (`spellingsOf`, beside `resolveKey`).
  - **`Prefabs` is built whole:** `Prefabs.of(<family>: …)` replaces its empty `make()`.
  - **The tool reads content files as kyoten::content's `ContentFile`**, its own copy gone. It keeps `app.firstScene`
    and refuses a prefab's layer other than `main` in the loader's words. After the families resolve, it checks the
    first scene's zone files with `readScene` and each placement's `checkValues`, so a typo there is a build error:
    ``content/scenes/hello/zone.0.0.records.json: placement `d` sets `Mesh`, which is no component of prefab `cube`'s
    family: `Spin` ``.
  - **Tested** natively (debug and release) and under node, run from the web build's own folder:
    - **`spin` loads** `cube` at rate 2 with player 1, `fastCube` at 4 over its base, and `bigCube` at 2 with size 2.
    - **It places** three rows, which its Output shows: `cube` at 2, `fast` at 5 over `fastCube`'s values, and `quick`,
      with no values of its own, at `fastCube`'s 4.
    - **A mod held in memory is refused at load,** each refusal naming its file, prefab and component: a misspelt
      field, a misspelt component, `Actions` without its `player`, and a prefab the build does not know.
    - **`requires`, the loader's question 1's own test:** `mill`'s listed `Axle` keeps its 9 turns, `oiled`'s its 5,
      and `cart`'s, added by `Wheel`'s requirement, starts at 0.
    - **`names`:** a prefab's layer is refused.
    - **`zones`, a new fixture:** six zone refusals in the loader's words. A clean placement, and a scene that is not
      the first, are left alone.
  - **Mutations caught,** each turning a case red:
    - the `preloadFiles` refusal off;
    - the zone check off, and `values` not checked at build;
    - a prefab's layer kept;
    - a prefab's subtrees, or a placement's, not laid;
    - a placement started from its family's base, not its own prefab;
    - the not-in-the-build refusal off;
    - `checkPrefab` not called at load.
    - The zone case first failed under an unrelated mutation, because a loader file left by an earlier mutation
      stayed on disk. The case now erases it first, and still catches a refusal that writes.
  - **Measured** on `spin`, warm, back to back against the commit before (`482e6b5`, in a worktree), in relative terms
    only. kama's own session was running its tests on this machine, which ran slower all day than at step 5.4: a program
    importing nothing took 2.4 s to check, on either pin.
    - With the loader, `kyoten generate` takes about 2.8 times as long (2.7 to 3.0 s, then 7.7 to 8.1 s), and
      `kama check` about 2.5 times (2.9 to 3.3 s, then 7.6 to 7.9 s). The units analyzed went from 28 to 56, in one
      configuration. With the first version's `@compileFor`, `check` analyzed two configurations and took about 4.3
      times as long.
    - **The growth is the content code, analyzed as part of the game:** std's JSON reader and file system, and the
      loader's generic lays per component. Importing std's JSON alone adds 1.4 s to a one-line program.
    - The game's check would pay this anyway once step 7's `run` calls the loader. But the tool's one query also
      pays it on every `generate`, for code it never reads, and it grows with what the root module imports. That is
      the owner's to weigh.
  - **Left to later rows:**
    - placed names mapped to handles, for entity references;
    - `scene.records.json`;
    - more zones, layers and groups (KYR-61);
    - `engine/content/`'s first records, and the generated `run` (step 7);
    - a mod's new prefab without a build;
    - KY-48's re-serialize, when kama reads a `JsonValue`.
- **2026-11-09, the owner: the loader's analysis cost accepted for now, and a scoped query asked of kama (KY-49),** as
  recommended ("sounds like we will go with your recommendation").
  - **What was measured** (the built entry above): with the loader in the game's root module, the tool's one query
    takes about 2.8 times as long on `spin`, and the game's check about 2.5 times. The units analyzed went from 28 to
    56: std's JSON reader and file system, and the loader's generic lays per component.
  - **Accepted:** the loader stays where the loader's question 1 put it. The game's check would pay the cost anyway
    once step 7's `run` calls the loader.
  - **Asked of kama, KY-49:** a `--search` scoped to modules, analyzing only what they import. The tool's query would
    then cost what the simulation modules cost, not the whole app, whose root module grows with the platform and
    runtime from step 7 on. With KR-361 (KY-45), one scoped query would answer for the game's modules and its
    dependencies together. The tool switches to it, test-first, when it lands.
  - **Considered:**
    - moving what the loader imports out of the root module, which the loader's question 1 decided against, and which
      `run` will import anyway;
    - the tool reading kama source itself, against "ask the compiler" (step 5.3's question 1).
- **2026-11-09, the owner: the generated world leaves the simulation's fence** (the first slice's step 6, KYR-53,
  question 1 of 4, asked before the check was built, with the other three in ai-first-api, target-platforms and
  architecture § Decided). The owner asked whether every processor would get files of its own: there is one set per
  game. "Assuming it is the one world, tables, phase then I think I agree with you."
  - **What was wrong:** `GameWorld` implements all four phases, so its `output()` calls the Output passes. The fenced
    `src/generated/` therefore imported the game's Output modules: `spin`'s manifest listed `view`, and `schedule`'s
    `show`.
    - A processor imports `generated` for `Actions`, so it could reach Output code, for example
      `GameWorld.make().output(…)` from inside Update. The fence no longer held through every module the simulation can
      reach.
    - The check as decided (ai-first-api § Decided, question 3, item 5) refuses a fenced module that names an outside
      one, so it would have refused every game with an Output processor.
  - **The naming rule's rule 1 is revised:**
    - The second pass writes `src/<game>.tables.generated.kama`, `src/<game>.passes.generated.kama` and
      `src/<game>.world.generated.kama` into the app's root module. They sit beside the loader's
      `src/<game>.generated.kama` and step 7's `run`.
    - `src/generated/` keeps `actions.kama` and `prefabs.kama`: `Actions`, the prefab types and their ids, and
      `Prefabs`, which processors import. Its `importsOnly` names only fenced modules.
    - Rule 5 holds: only the passes file imports processors. The three move together, because a pass reaches the
      tables and the world through `friend` grants, which name functions of the same module.
    - `main` imports `GameWorld` from beside it, as it will import `run`. A game writes none of these names.
  - **Why it is the production answer:** the world and its passes drive the simulation, and the simulation never calls
    them. So they sit with the app's code, as the loader does. The fence holds only what a processor uses.
  - **Considered:**
    - exempting `<game>::generated` from the check because the tool writes it. This keeps the layout, but leaves a
      processor a way into Output code;
    - splitting `kyoten::frame`'s `World` contract, so that the world runs three phases and a generated driver in the
      root module runs Output. This changes the frame tier's contract to reach the same result.
  - **Withdrawn:** the step 5.4 entry's later-rows item, checking that the generated module's `importsOnly` lists each
    module with processors, since that list no longer names them.
- **2026-11-09, built: the generated world, its tables and its passes in the root module** (`fa9c2ff`, step 6, with
  the decision above), test-first on kyoten's pin, `0.9.899+gf32373ea`.
  - The second pass writes `src/<game>.tables.generated.kama`, `src/<game>.passes.generated.kama` and
    `src/<game>.world.generated.kama`. They import each other as siblings, and the prefab types from
    `<game>::generated`. The loader imports `GameWorld` beside it.
  - The fixtures' `generated` lists dropped their Output modules (`spin`'s `view`, `schedule`'s `show`) and
    `kyoten::frame`, which only the moved files used. Their `main` imports `GameWorld` as a sibling.
  - **Tested:** `spin`'s cases on the layout (the three files in the root module with the header, and `src/generated/`
    holding only `actions.kama` and `prefabs.kama`), and `kyoten clean` removing the root files. The bit-for-bit
    runs hold natively, in release and under node.
  - **Mutation caught:** the world written back into `src/generated/`.
- **2026-11-10, built: each subtree is read in place, and KY-48's re-serialize is gone** (the loader's question 2's
  stopgap), test-first on kyoten's pin, `0.9.909+g64f011de`, which has kama's KR-364 reader.
  - `kyoten::content`'s `mergeTree` and `readTree` read a subtree through the parsed tree's own strict reader,
    `JsonValue.reader(strict: true)`, with nothing written back to text or parsed twice. `layOver`, `readWhole` and a
    zone file's placements use them. The generated half's calls are unchanged.
  - `mergeText` stays, for a whole file read from its text. `readNew` is gone. `subtreeText` stays only to quote a
    value in a refusal (a prefab's `layer` that is not a string), never on the read path.
  - **Tested:** 6 cases. `mergeTree` on a nested subtree keeps what it does not name, and refuses a misspelt field by
    name, leaving the value as it was. `readTree` reads a value with no default, and names a missing field and an
    unknown key. `readWhole` lays a variant's later subtree over the first, and names a refused later one while
    keeping what came before. The last two closed a gap the mutations found: no case laid a second subtree over a
    component read whole. The engine's tests are 164 cases.
  - **Mutations caught (10):** each reader made lenient; `mergeTree` swallowing its refusal; `readTree` dropping its
    words; `layOver` laying nothing; `readWhole` dropping the first refusal's words, skipping the later subtrees, or
    dropping a later refusal; a placement not read at all.
- **2026-11-10, the owner: the tool's query leaves out the game's root module** (KY-49's answer, kama KR-365's
  `--modules`, which the decision of 2026-11-09 above said the tool would switch to). The owner: "if you recommend
  option 1 as the production answer I'm fine with that". Recommended and chosen, of four.
  - **The question:** the same answer that finds components and processors also feeds the module `static` refusal,
    which step 5.5 applied to the root module too. Any question kama answers about the root costs what the whole app
    costs, since the root imports the most: the loader now, and from step 7 `run` and the platform.
  - **Measured on `spin`,** relative only, since kama's own tests ran on this machine, alternated over 6 rounds:
    - `--modules cube,view,generated`: 0.09 times the whole package's query;
    - the root alone (`--modules .`): 1.03 times;
    - one root file's outline (`--symbols`): 0.97 times, since kama analyzes what a file imports even for an outline.

    The scoped query's answers for every module but the root are the same as the whole package's.
  - **Decided:**
    - the game's query names every module its manifest lists but the root;
    - the `static` refusal covers those modules, Update's and Output's alike. A `static` in the root is the app's own:
      no fenced module imports the root, so it cannot reach the world, and a `std::app` program may need one (an exit
      status `main` returns after `run`);
    - a processor or a component record in a game's root records file is refused, pointing to a module folder, even
      when the root's `importsOnly` holds the fence. A prefab naming a type only the root declares is refused the same
      way. This enforces step 5's layout: simulation code in module folders;
    - a library's root is its API (the `glow` fixture's components), so a library is not held to it, and a dependency's
      query stays whole and cached.
  - **Considered:**
    - a second query on the root, which costs what the whole app costs;
    - scanning the root's source for `static`, which reads source instead of asking the compiler (step 5.3's
      question 1), and misreads comments and strings without kama's lexer;
    - asking kama for an outline that analyzes no imports, and paying today's cost until it lands.
- **2026-11-10, built: the tool's query leaves out the game's root module** (the decision above, KY-49's answer),
  test-first on kyoten's pin, `0.9.909+g64f011de`.
  - `tools/kyoten/src/index.kama`'s `scopeOf` names every module the game's manifest lists but the root, and a file in
    one of them to start from. The game's query is `kama query <kama.json> <file> --modules <them> --search "" --json`.
    A dependency's stays whole, and cached.
  - `records.kama`'s `refusedInRoot` refuses a processor or a component record in a game's root records file, pointing
    to a module folder, and leaves that file's code out, so the fence and the schedule do not refuse it again with
    advice that no longer fits. A library is exempt: its root is its API.
  - The "no type" refusal now says where a component lives: "an exported `type value` in a module folder, never the
    game's root module".
  - **Tested** on the fixtures:
    - `processors`: its root holds a `static` and a component. The `static` is not refused, counted only when the run
      reached the statics, since `hits` was refused. A prefab naming the root's component is refused, pointing to a
      module folder.
    - `fence`: its root now has an `importsOnly` that holds the fence, so only the new rule can refuse its processor `z`
      and the component record `Zed`. This case replaced "a processor in the root module, which has no list, is
      refused", whose advice, a list, no longer fits. The refusal stays, and it is stricter.
    - `tiers`: a component record in a library's root is not refused.
  - **Mutations caught (5):** the game's query unscoped; the scope naming the root too; no root refusal for a game; the
    library guard dropped; a root component record missed.

- **2026-12-04, fixed: the loader loads a variant that drops a component** (the sixty-first session; kyoten `6a76edb`),
  found by reading while building the default prefabs, and reproduced before the fix. A variant's `null` (2026-11-06,
  answer 2, and the requirements' closure under it) builds a family without the component, and the generated loader
  hands `checkPrefab` that family's keys, so the variant's own `"Spin": null` named a key its family does not hold and
  was refused at load ("names `Spin`, which is no component of its family"): no variant that drops a component could
  load.
  1. **`checkPrefab` reads a `null` by the layer it is in.** In the layer that declares the prefab, its lowest, a
     `null` on a component the family does not hold is the variant's drop, which the build resolved and built the
     family without; on one it holds it is refused, as before. In a higher layer, such as a mod's, a `null` is
     refused, naming the layer it is over, as the generator refuses one in a game's own layers since the default
     prefabs: a higher layer lays its values over a lower one's and drops none of its components.
  2. **A component dropped and added again further down a chain starts from its code's values:** `subtreesOf` drops
     what it gathered before the `null`, where it had kept the base's values past the drop (a variant of `still`,
     which drops cube's `Spin` at rate 6, adding `Spin` back had rate 6, not its code's 1). Unity's prefab variants
     give a component added back after a removal its defaults.

  Red first: the engine's 5 new cases (4 on `checkPrefab`, then 1 on the chain, against the original line); and spin,
  given `stillCube`, which drops `Spin`, refused at load on every run that loads before the fix (32 of the tool's 293
  native cases failing), so every spin run now loads a variant that drops a component. 5 of 5 mutations caught, each
  turning a case red: a declaring layer's `null` on a component its family lacks refused; a higher layer's let
  through; every layer taken as declaring; the declaring layer named as the highest; a drop resetting nothing. The
  gate green in 3,367 s: the engine's 1151 cases natively and on wasm, each debug and release; the tool's 409, 6
  frames held; fps on every leg, and vr checked.
  - **Settled while fixing, for the owner to object to:** a mod's `null` refused at load rather than ignored, as the
    generator refuses one in a game's own layers; a component added back after a drop starting from its code's values.

- **2026-12-06, the owner: a processor reads the scene's zone size from a world component, `ZoneGrid`** (physics.md's
  question 15, the sixty-fifth session's, asked in full in the chat; the owner: "A, as recommended"). It answers what
  question 9's `offsetTo` left "decided when a game first needs `offsetTo` across zones": the physics module is the
  first, its hooks and processors carrying a `Transform` into its frame and back. Laid out from the code: only the
  generated world (`GameWorld.make(zoneSize:)`) and the draw know the size; a processor and a hook are handed neither.
  1. **`kyoten::world::ZoneGrid`, a world component holding the active scene's zone size,** made by the world from the
     scene's record, so it is there before the first row is made at load, and replaced by a scene change when that is
     built.
     - **A processor or a hook reads it as `const ref ZoneGrid`,** as it reads `const ref Time`; a `ref` is refused,
       since the scene sets it.
     - **It offers `offset(from:, to:)`,** `offsetTo` at its size, so a processor never passes a size by hand.
     - **It is not saved:** the scene's record holds it.
     - **Why:** a scene states its own zone size (question 9, item 5), so the size is the world's to hand out, as
       Unreal's World Partition sets its grids' cell size per level, in that level's World Settings. Rejected: (B), one
       zone size per game in the app record, `offsetTo(other:)` losing its parameter, as Minecraft fixes its chunk at 16
       blocks, which drops per-scene sizes; (C), each module stating the size in its own settings, refused at load when
       it differs from the scene's, which every module needing it would repeat, and a scene change would have to
       change in each.
  - **Settled with it, for the owner to object to:** the grid holds the zones' size alone until KYR-61's streaming, the
    first to read their shape, adds it: `ZoneShape` is `kyoten::records`', beside the world tier, not above it, so
    `kyoten::world` cannot name it today.
- **2026-12-07, the owner: the frame guard holds kama's code and C, and vendored C++ is held by its own suites**
  (question 6, choice 5; physics.md's question 16, the sixty-fifth session's, asked in full in the chat; the owner: "A,
  as recommended"). Found building Jolt's adapter for the web: the guard sits in the engine's `cflags`, which reach
  every file a game compiles, Jolt's C++ included, and Jolt's step and deepest queries keep fixed arrays on the stack,
  on purpose, so they never allocate. The question named the first each build met; measured whole afterwards, with
  the guard as a warning over every C++ file of `@kama/jolt` (kyoten's pin; emcc 7.0.3 on wasm, clang 23.1.3 natively), Jolt keeps
  27 frames over 32 KiB on wasm in debug and 4 in release, and 14 and 7 natively on Windows x86-64. The largest is the
  step's own `PhysicsSystem::ProcessBodyPair`, run for each pair of bodies that may touch: 72,448 B on wasm in debug
  and 68,912 B in release. Then EPA's `GetPenetrationDepthStepEPA`, up to 48,256 B in debug,
  `NarrowPhaseQuery::CollideShapeWithInternalEdgeRemoval`, 38,208 B in release, and the height field's and the
  mesh's walks, shapes `@kama/jolt` does not offer yet. No Jolt setting shrinks them.
  1. **The engine's `cxxflags` add `-Wno-frame-larger-than`, gated `!OS_WINDOWS` as the guard is.** `cxxflags` reach a
     program's C++ files alone, after every `cflags` entry (kama `docs/targets.md` § `csources`), so the guard holds
     kama's code and C exactly as before, and C++ leaves it; Objective-C++ (`.mm`), which takes `cxxflags`, leaves it
     too, and Objective-C keeps it. Probed on a 40 KB frame: em++, clang++ 23.1.3 and g++ 16.2.0 each refuse it under
     the guard's flags and build it with this one after them.
     - **Vendored C++ is held by its own suites:** kama-jolt's run the step, dynamic bodies meeting included, and every
       query it offers, characters and casts included, on kama's 256 KiB web stack, debug and release, and its SPEC
       records Jolt's frames over 32 KiB (kama-jolt `bda0817`). A chain of frames that overruns the stack is KY-22's, as for kama's code.
     - **What it costs:** any C++ a game compiles, such as a UI library, leaves the guard the same way and is held by
       its own suites. kyoten writes no C++.
     - **Why:** the guard is the engine's, so its scope is the engine's to set, and the policy lives where the guard
       does. Rejected: (B), the flag in `@kama/jolt`'s `cxxflags`, which reach every C++ file of a program too, so the
       same effect, a package switching off a guard it does not own, and each later C++ library repeating it; (C), the
       guard raised to 64 KiB for the whole program, which loses the bound on kama's code; (D), Jolt's arrays patched
       smaller, a fork of Jolt that changes how its deep queries behave.
  - **Held by the suite:** `tools/fixtures/frame-guard-cxx`, a game whose C++ source has a 40 KB frame, must build on
    every target, natively and on wasm, debug and release; built with `--define KAMA_FRAME` it has a 40 KB kama frame
    too, which must be refused off Windows, and a refusal counts only when no C++ file was refused, so the guard is
    shown holding kama's C with C++ in the same build. Seen red first on the engine before the flag (*"stack frame size
    (40048) exceeds limit (32768) in 'frameguard_cxx_heavy'"* in `heavy.cpp`, on wasm), then green, on kyoten's pin
    `0.9.1073+g07679969`, emcc 7.0.3. Three mutations of the engine's manifest, each caught by the gate's legs and
    restored byte for byte: no `cxxflags` (three legs red), the flag in `cflags` after the guard instead (three: both
    plain fixtures' refusals and the kama frame's), and the flag gated on Windows alone (three). The flag with no gate
    is equivalent: on Windows the guard is off, and the flag quiets nothing there.
- **2026-12-07, the owner: the first-person camera sits on a child of the player, so the transform hierarchy (KYR-62)
  is built for step 12** (the sixty-fifth session's question 17, asked in full in the chat; the owner: "yes we need a
  transform hierarchy"). Found preparing step 12: a `Character`'s `Transform` is at its feet (physics.md § Decided), and
  a `Camera` draws from its own entity's `Transform`, so a camera on the player looks out from the floor, and a pitch
  written into the player's rotation would tilt its body. Nothing built answers it: `Camera` has no offset from its
  entity, a prefab has no children, and no processor reads another entity's `Transform` (`Current<C>` is decided and
  not built).
  1. **(A), the production answer: KYR-62 is brought forward for the player.** The player's prefab holds a child, its
     head at eye height, which carries the `Camera`. A child's `Transform` is relative to its parent's, a world
     transform is computed from the chain each step, parents before children, in a sorted order (question 8,
     2026-11-07), and the draw reads it. Turning turns the body, and looking up and down turns the head.
  2. **Why:** it is what the peers do, read at their source: Godot's first-person demo puts a `Head` node 1.6 m up as
     the body's child and the camera under it, yaw on the body and pitch on the head, clamped at about ±89°; Bevy's
     `first_person_view_model` example makes its cameras child entities of the player; and Unreal's first-person
     tutorial attaches the camera to the capsule at eye height, its pitch the controller's. The FPS demo needs the
     hierarchy again soon after: a weapon held in view, and the glTF level's node tree, flattened at load until it.
  3. **Rejected:** (B) a camera's own offset and pitch, as Unreal's camera location relative to the capsule, a stopgap
     that (A) replaces, with two ways to place a camera until then; (C) a camera entity of its own following the player
     through `Current<Transform>`, general for a third-person or a cutscene camera, but a step behind the body unless
     ordered with care, its pitch still wanting a home.
  4. **Its own questions come first,** laid out from the code when step 12 starts: how a prefab writes its children,
     what a processor sees of a parent and its children, and whether a child may carry a collider. The player walks and
     collides first, held by cases with no window, while they are answered.
- **2026-12-07, the owner: KYR-62's own questions, how a prefab writes its children, what a processor sees of them,
  and the two kinds of transform** (the sixty-sixth session's questions 2 to 4, asked in full in the chat over several
  rounds, each recommendation revised on the owner's replies; question 5, a collider on a child, is
  [physics.md](physics.md) § Decided, 2026-12-07). The peers were read at their source for each round: Unity's prefab
  file (`m_LocalPosition`, `m_Children`, `m_Father`) and its manual, Godot's scene file format, `Node3D.xml` and
  `node_3d.cpp`, Bevy's `bevy_ecs/src/hierarchy.rs` and `bevy_transform`, flecs's query manual, and Unity's Entities
  manual.
  1. **A prefab writes its children in a `children` object keyed by name** (question 2, (A)). Each child is written
     as a prefab is, its components and its own `children`, and `from` in a child makes it an instance of another
     prefab, a nested prefab, by the key a variant already uses. The owner: "I like that prefabs are treated the same
     as any other child and that they are still differentiable with "from"".

     ```json
     "player": {
       "Character": {}, "Actions": { "player": 1 },
       "children": {
         "head": { "RelativeTransform": { "position": { "y": 1.6 } }, "Camera": {}, "Actions": { "player": 1 } }
       }
     }
     ```
     - **A child is overridden by its name:** a variant or a higher content layer lays its own fields over one child,
       and drops one with `null`, as it drops a component. *(Since 2026-12-28, question 57 below, one it adds holds
       `"new": true`.)*
     - **Order means nothing.** Children are made in the order of their names, as placements are. Where an order
       matters, a UI's layout or a 2D draw order, it is a field of its own, as Godot's `index` is.
     - **A child need not have a transform:** grouping is logical, and never forces a place in the world. The owner:
       "I also like that we have "children" vs how Unity uses transform's which always felt a bit forced as some
       things do not have a physical presence in the world."
     - **Why an object and not an array:** the owner: "indexing children by array is error prone and probably
       shouldn't be supported". A name is unique among siblings, so a refusal says `player/head`, a layer overrides
       one child where an array is replaced whole, as `app.start` is, and a child can later be found by its path.
       The peers do both: Godot's and Unity's children are named and ordered, Bevy's `Children` is a list with no
       names, and glTF's is an array. kama's JSON object keeps the written order (`OrderedMap`), and JSON promises none.
     - **Rejected:** each child a reference to another prefab with `values`, as a zone places one, the first
       recommendation, which is nested prefabs alone (the owner: "We are not talking about nested prefabs for this
       particular example but nested prefabs will also be supported"; Unity and Godot write a child in place, and a
       nested prefab or an instanced scene is one kind of child); an array; and a `parent` key on a scene's placement
       alone, which a level's layout may still gain, the glTF level's question.
     - **Settled with it, for the owner to object to:** the link is a component on the child holding its parent's
       handle, filled at load, since records never hold handles (question 8 part a); a prefab that contains itself
       through its children is refused; and destroying a parent destroys its children once `Destroy` is built, as
       Unity, Godot, Bevy (`linked_spawn`) and flecs do.
  2. **A processor sees its own entity, and `Current<C>` and `Send<C>` stay the one way between entities, a compound
     entity's levels included** (question 3). The owner: "I'm not necessarily saying that we need something other than
     Current and Send for a compound instance's interactions with it's children/parent... in some cases granular logic
     at each level makes sense and in some cases where coordinated things need to happen it may be cleaner at the
     root. I don't want to break our ultra concurrency capabilities".
     - **Step 12's player is granular:** the body turns itself and the head tilts itself, each reading the `Actions`
       it carries, which needs nothing new, since the generated passes hand every row with `Actions` its player's.
     - **`Current<C>`, `Send<C>` and a root's way to a child's handle by its name are built right after the head,**
       KYR-62's second part. The owner: "I think it will be needed so we need to build Current and Send as soon as
       possible so we work out what it does and if it satisfies what we need." Their first consumer is the player's
       look written at the root, compared with the granular form. A case they do not serve is brought to the owner
       with its example.
     - **Rejected:** a root processor that writes its own children's components directly, the third round's
       recommendation. It is sound for rows run in parallel, since a child has one parent, but it is a second way to
       do what `Current<C>` and `Send<C>` are decided to do, and it was withdrawn. Also a parameter that reads the
       parent's component, as a flecs query's `.parent()` term does.
  3. **Two explicit kinds of transform under one interface, the owner's design** (question 4). The recommendations it
     replaced: a world transform on every entity, as Bevy's `GlobalTransform`, which every `Transform` requires, and
     Unity Entities' `LocalToWorld` are (the owner: a root's transform is its place, so "I don't see the benifit of
     having each of them gain a redundant node"); one on children alone, as Godot caches a global transform on every
     `Node3D`; and one kept only where the tool finds a reader, first by a list of components that are drawn or
     collide (the owner: ""Collide" is basically just a part of the constraint phase. Physics is just a particular
     type of constraint so I don't know if we can hard code that concept"). Then the owner: "What if we have 2
     explicit transform types... WorldTransform and RelativeTransform... In Kyoten not everything has a transform so
     logically grouping doesn't require physical grouping."
     - **`Transform` is the interface over both kinds:** `world()`, `relative()`, and the movers, `rotateY(by:)` and
       the like, which change the entity's own value. A world transform answers its value to both readers; a relative
       one answers its cached world place and its relative value. So a processor takes `ref Transform` or
       `const ref Transform` and serves either kind, the hello cube's `turn` unchanged, and it names a kind only where
       the kind matters: `Character` wants the world kind. (kama refuses that spelling: the next entry, question 6,
       decides it, `Transform t` to write and `const Transform t` to read, the cube's `turn` taking its first.)
     - **`WorldTransform` is already the world's, and caches nothing.** It sits on a root, and on a child that is
       grouped under a parent and does not move with it, as Godot's `top_level` is ("the node does not inherit its
       transformations from its parent"), which Unity cannot say. It keeps the zone and the cut count.
     - **`RelativeTransform` is relative to the nearest ancestor that has a transform,** ancestors with none skipped,
       and holds its relative value and its cached world place. The engine refreshes the cache at a step's end, where
       its chain moved, parents before children, in a sorted order (question 8), and nothing else writes it. (Since
       2026-12-14, physics.md § Decided, question 28: also before each processor given a relative child, so a read is
       always current.) One with
       no placed ancestor is refused at build. It has no zone and no cut count of its own, its ancestor's.
     - **A read says which space.** The interface has no bare position. Every peer has both readings and a caller
       picks one: Unity's `position` and `localPosition`, Godot's `global_position` and `position`, Bevy's
       `GlobalTransform` and `Transform`; Unity's short name is the world's and Godot's the parent's. The owner: "when
       you are asking for a position are you always considering either world space or relative space anyway and thus
       know which one you want to call? if so it may actually work better than the Unity model anyway as everything
       is more explicit."
     - **A slot is a constraint,** KYR-83: something that is attached and let go, a rifle, keeps its `WorldTransform`
       whether it lies in the level or is held, and a slot drives it each step to the slot's world place, position and
       rotation alone, in the same parents-first pass, so it trails nothing. The owner: "A rifle that is parented to
       another object has one extra level of indirection. The rifle still has only it's WorldTransform but that
       transform is being actively updated by the "slot" or whatever we want to call it that is moving it around."
       It is Godot's `RemoteTransform3D` ("pushes its own Transform3D to another Node3D") and Unity's Parent Constraint
       ("moves and rotates a GameObject as if it is the child of another GameObject", and "doesn't affect scale").
       Picking up and dropping changes no kind, so `RelativeTransform` is for a compound entity's fixed parts: a head,
       a wheel, the slot itself. Built with the first held thing.
     - **What was examined:** something used both as a root and as a child would be written for one kind, which the
       interface's movers and the slot answer; shear, a relative chain under a parent scaled unevenly and turned,
       which a position, a rotation and a scale cannot hold, is asked when the cache is built, with the level's
       stretched boxes as its case (Bevy caches an affine matrix, Unity's `lossyScale` drops it, and a slot handing
       over no scale meets none); and today's `Transform` becomes `WorldTransform` in the records and the code that
       name it.
     - **Settled with it, for the owner to object to:** a component that needs a place, `Mesh` or `Camera`, adds the
       world kind on a root and the relative kind on a child when the record lists neither; a record names the kind,
       `"WorldTransform": { "position": … }`, its fields plain; and `Character` requires the world kind, so one on a
       relative child is refused by the rule that an entity has one kind.
     - **Built at step 12,** after the player walks and collides: a sketch of the interface on kama first, and if kama
       cannot spell it, the spelling comes back to the owner before any engine code. It refines item 1 of the entry
       above, whose "a child's `Transform` is relative to its parent's" is the relative kind.
- **2026-12-07, the owner: a processor writes "any transform" as `Transform t`, and reads one as `const Transform t`**
  (the sixty-sixth session's question 6, asked in the chat from a sketch on kama 0.9.1085; the owner: "A sounds fine to
  me I think"). The entry above wrote a processor taking `ref Transform` or `const ref Transform`: kyoten's rule for a
  component, carried over to the interface and never compiled. The sketch that entry asks for found that kama refuses
  it.
  1. **What kama says.** A contract parameter by `ref` reseats the caller's contract variable, as C#'s does, so a
     concrete kind is refused: *"cannot pass 'WorldTransform' by `ref`/`out` to contract parameter 'transform'; bind it
     to a `Transform` first"*, and `const ref` alike (`.scratch/s66/sketch`, its `probe_*.kama`). Two spellings build,
     and ran over a column of each kind, a relative one's cache refreshed from its parent between the runs.
  2. **(A), chosen: the interface is the parameter's type.** `fn void turn(Transform t, ref Spin s, …)` writes, and
     `fn void report(const Transform t)` reads: kama refuses a mover called on a `const Transform`, *"cannot call
     non-const contract method `rotateY` on a const receiver"*. The scheduler reads a bare `Transform` as a write and a
     `const Transform` as a read. It is the shortest, and it keeps generics out of the hello cube's `turn`. Its cost is
     a second access rule beside a component's `ref` and `const ref`.
  3. **(B), rejected: the interface as a bound,** `fn void turn<T: Transform>(ref T t, …)`, which keeps the one access
     rule and puts `<T: Transform>` on every processor that serves either kind, the first a newcomer reads included.
  4. **Under either,** a processor may name a kind, `ref WorldTransform t`, and serve that kind alone; and through the
     interface only its methods are reached, never a field.
  5. **Measured, and no reason for either:** the engine's `rotateY`, a quaternion product renormalized, called 20
     million times from another module over a column of each kind (`.scratch/s66/sketch/two`, kama 0.9.1085, clang,
     the machine running its gates beside it): in release 37 to 43 ms called directly, 39 to 44 through the bound and
     39 to 42 through the interface; in debug 3.3 s, 3.2 s and 3.2 s.
  6. **The tool refuses `ref Transform` and `const ref Transform` at the processor's own line,** saying what to write,
     since an author from C# or Unity will write it, and kama's own refusal would name the generated passes.
- **2026-12-07, the owner: a relative transform caches its world place as a matrix, skew included** (the sixty-sixth
  session's question 8, asked in full in the chat, the peers read at their source; the owner: "A sounds correct. So I
  assume that chnages the cached type for the RelativeTransform?", answered yes). The entry of questions 4 and 6
  left shear to be asked when the cache is built: a child turned under a parent scaled unevenly, a sign turned 30° on
  a wall scaled 10 × 3 × 0.5, has a world place that a position, a rotation and a scale cannot hold.
  1. **(A), chosen: the cache is a full matrix, as Godot's and Bevy's are.** `RelativeTransform` keeps its own value as
     a position, a rotation and a scale, what a record writes and a mover changes, and caches its world place as a zone,
     a 3 × 3 linear part (its rotation and scale with its ancestors', skew included) and an offset: 12 numbers and the
     zone, where the form decided before held 10. The child is drawn as composed. `WorldTransform` is unchanged: it
     caches nothing, and its world place is its own value.
  2. **A read of the world place says what it can.** Its position is exact. A rotation or a scale read out of a skewed
     place is the nearest fit, and documented so, as each peer's is: Godot's rotation "Assumes that the matrix can be
     decomposed into a proper rotation and scaling matrix as M = R.S" (`core/math/basis.cpp`), Bevy's reads say "The
     transform is expected to be non-degenerate and without shearing, or the output will be invalid"
     (`crates/bevy_transform/src/components/global_transform.rs`), and Unity's `lossyScale` "attempts to match the
     actual world scale as much as it can".
  3. **The peers, read at their source** (Godot's and Bevy's trees as fetched on 2026-12-07, Unity 6000.6's manual):
     - Godot caches a full matrix, `mutable Transform3D global_transform;` (`scene/3d/node_3d.h`), composed as
       `new_global = data.parent->get_global_transform() * data.local_transform;` (`node_3d.cpp`);
     - Bevy's is `pub struct GlobalTransform(Affine3A);`;
     - Unity's `lossyScale` page: a parent's scale under an arbitrarily rotated child "can not be represented correctly
       in a 3 component vector but only a 3x3 matrix", and its manual warns that "a skewed Box Collider doesn't match
       the shape of the rendered mesh accurately";
     - Unreal's `FTransform` is a "Transform composed of Scale, Rotation (as a quaternion), and
       Translation" (its archived 4.27 API page). That composing two drops the skew is inferred: its source
       was not read.
  4. **Rejected:** (B) a position, a rotation and a scale, as Unreal's `FTransform`, which draws a child under a
     stretched parent otherwise than its authoring tool shows it; and (C) refusing at build a relative child turned
     under an unevenly scaled ancestor, which no build can check once a rotation changes as the game runs, and which
     forbids ordinary layouts.
  - **Left to their rows:** a collider under skew is the nearest fit, as Unity warns, settled with moving bodies
    (KYR-82); how a relative child is blended between its two samples, laid out from the code when the cache is built;
    and what a slot hands over, KYR-83's.
- **2026-12-07, the owner: a slot says what it drives, and may hand over its whole world place, skew included** (the
  sixty-sixth session's question 9, the owner's own, asked back on question 8's answer: "Should we also support skew
  on slot bound objects as well?"; answered in full in the chat, the peers read at their source; the owner: "yes, add it
  to KYR-83 as recommended."). Its case is squash and stretch: a cartoon character's hand slot skews as it jumps, and
  the sword it holds may deform with it or keep its shape.
  1. **A slot names what it drives:** position and rotation, its default, as decided (a rifle keeps its own shape);
     scale too, for a thing that grows with its holder; or its whole world place, skew included, where a prop deforms
     with the hand.
  2. **With the whole place, the matrix is the binding's, never the transform's.** The held thing keeps its
     `WorldTransform`, holding the nearest position, rotation and scale, which physics and every read use; the slot
     writes the matrix it is drawn with on the component that binds it to the slot. So only a held thing pays for a
     matrix, and a root's `WorldTransform` stays 10 numbers. Let go, it keeps that nearest fit, and its skew is gone.
  3. **The peers differ, read at their source:**
     - Godot's `RemoteTransform3D` hands over the whole matrix by default: its `update_position`, `update_rotation` and
       `update_scale` are each `default="true"` (`doc/classes/RemoteTransform3D.xml`), and with all three it calls
       `target_node->set_global_transform(our_trans);` (`scene/3d/remote_transform_3d.cpp`). With rotation alone it
       sets each column to `our_col.normalized() * target_col.length()`, which keeps the angle between them, so a
       skewed slot's skew passes then too: read from the code, not documented.
     - Unity's Parent Constraint "doesn't affect scale", and its Scale Constraint "resizes a GameObject to match the
       scale of its source GameObjects" (its manual), a scale a transform holds as three numbers, so a constrained
       object is never skewed.
  - **Built with the first held thing,** KYR-83. Nothing in the hierarchy's work closes it, since question 8's matrix
    is what a slot hands over.
- **2026-12-08, the owner: the frame guard is 64 KiB, a quarter of the web's stack, which the engine pins at 256 KiB;
  and kama is asked to schedule KR-336** (question 6, choice 5; asked in the Mac's session, when kyoten's gate there
  found the `kyoten` tool over the 32 KiB guard: `loaderKama`, 38,352 bytes on macOS arm64, which the Windows box had
  already split that morning, `7e3784e`, from the same finding in CI). The owner, weighing it for the developers who
  will build on kyoten: "I want to give a reasonably good size but still have safety", then "64 KB with the stack
  pinned, and ask kama for KR-336".
  - **Why 32 KiB had been chosen:** friendly-fire-department's number, half of its wasm stack, which it pins at 64 KiB
    (its `docs/WORKING.md`: "half the wasm stack, for one frame"). kyoten pinned no stack, so it ran on kama's own
    256 KiB (kama `docs/SPEC.md` § The stack): the number was inherited, not set for kyoten.
  - **The stacks kyoten's code runs on:** 256 KiB on the web, the main thread and, by inheritance, every isolate, and a
    fiber that states none; 8 MiB natively. The least anything below kyoten runs on is 64 KiB: emscripten's own
    default, the least a stated thread stack may be in kama, and `@kama/audio`'s audio thread reserve, where only that
    package's render runs.
  - **The guard bounds one frame, never a chain** (choice 5's probe: ten 28 KB frames passed 32 KiB and overflowed the
    256 KiB web stack). At 64 KiB four frames at the guard fill the web's stack, where eight did at 32 KiB; a chain's
    real bound is KR-336's (KY-22), a computed depth per entry point, which kama's roadmap holds unclaimed behind its
    KR-79 design pass. Until it lands, a debug build reports an overflow at run time on the web ("Stack overflow
    detected") and natively (kama names the isolate's), so the tests catch a chain on the paths they run.
  - **The stack is pinned** in the engine's `emSettings`, `"STACK_SIZE": 262144`, so the guard stays a quarter of it
    whatever kama's default becomes. A game may still state its own, since a program wins an `emSettings` scalar.
  - **The 2026-12-07 entry's rejected (C)** was the guard raised to 64 KiB *for Jolt*, whose largest frame is 72,448 B,
    so it admitted nothing and loosened kama's code for no gain. Vendored C++ still leaves the guard as that entry
    decided; what moves here is kama's code and C, for its own sake.
  - **Held by the suite:** `tools/fixtures/frame-guard` has a 68,000-byte frame, refused off Windows, natively and on
    wasm, and with `--define WITHIN` a 60,000-byte one, which builds on every target, so the two hold the guard between
    them; its debug web build states `STACK_SIZE (currently set to 262144)`, which the gate reads. The release and C++
    fixtures' kama frames are 68,000 bytes too. Seen red first on the engine at 32 KiB, kama `0.9.1085+g30480394`
    (*"stack frame size (60144) exceeds limit (32768)"* natively, 60,048 on wasm), then green. Three mutations of the
    engine's manifest, each restored byte for byte: the stack at 131072 (the stack's case red), the guard at 131072
    (five refusals red), and the guard at 32768 (both `WITHIN` builds red, the first run). The pin removed is
    equivalent while kama's default is 256 KiB; the case catches the day it is not.
- **2026-12-09, the owner: what a transform's `world()` and `relative()` give, how a drawn mesh is placed, and how a
  relative child is drawn between its two samples** (the sixty-eighth session's questions 3 and 4, asked in full in the
  chat after a sketch on kama 0.9.1103, `.scratch/s68/sketch/place.kama`, as question 8 asked before any engine code;
  the owner: "3 A, 4 A"). The 2026-12-07 entries decided the `Transform` interface's two reads and question 8's cached
  matrix, not what either read returns, and left the blend to be laid out from the code.
  1. **`world()` returns a `WorldPlace`** (question 3, (A), chosen): the zone, a 3 × 3 part and an offset, which is what
     a relative child caches; a `WorldTransform` builds one from its own value. Its reads say what they can, as question
     8's point 2 has it: `position()` and `point(local:)` are exact, `rotation()` and `scale()` the nearest fit, as
     Godot's and Bevy's are documented.
  2. **`relative()` returns the transform's own position, rotation and scale,** the values its record writes and its
     movers change: a relative child's relative to its nearest ancestor with a transform, a world transform's to its
     zone's centre.
  3. **The render list carries a drawn mesh's world place,** the zone, the 3 × 3 part and the offset, a root's and a
     child's alike, and the platform builds from it the `Mat4` that `@kama/graphics` already places a node by
     (`scene.kama`), where today `DrawnMesh` carries a pose and a scale and `draw.kama`'s `poseMatrix` builds the matrix
     from those. Measured on the sketch: the sign turned 30° on a wall scaled 10 × 3 × 0.5 is skewed 53°, and drawn as
     its nearest position, rotation and scale its corner lands 500 mm from where its composed place puts it.
  4. **A camera and a light keep a pose,** read from a world place as the nearest fit, since a view has no use for skew.
  5. **The rotation read needs a quaternion from a matrix, which std::math has not** (KY-81): kyoten writes its own
     beside the transform, Shepperd's method as the sketch's, a stopgap named so, until kama has one.
  6. **A relative child is drawn by blending each level's own value, then composing the chain at the frame's time,
     parents first** (question 4, (A), chosen): position and scale linearly and rotation by slerp, as a `WorldTransform`
     is blended. A hand stays where its chain puts it on every frame, and a root's teleport moves the whole chain at
     once, for one 3 × 3 multiply a drawn child a frame.
  - **Set aside:** for question 3, (B) `world()` returning the nearest-fit `WorldTransform`, with a `worldMatrix()`
    beside it: most reads shorter, but code that passes the place on drops the skew without a word, which question 8's
    matrix was chosen to keep, and the render list would need the matrix all the same. For question 4, (B) a child's
    two cached world places blended as a world transform's are: measured on the sketch, a hand 0.51 m from a
    first-person camera, the head's child, through a flick of 24° a 60 Hz step, is 10.3 mm from where its chain puts it
    at the blend's middle, 9.5 mm nearer the camera, on every step of a turn, a wobble a player sees; and a skewed place
    has no rotation to slerp.
  - **Built with KYR-62's next piece,** test-first: `RelativeTransform`, `WorldPlace`, `world()` and `relative()`,
    `children`, the end-of-step pass, the blend, the render list's place, and fps's head child carrying the camera.
- **2026-12-09, the owner: a world place's rotation is std::math's `Quat.nearestTo`, and kyoten writes no quaternion
  from a matrix** (the sixty-ninth session's question 1, web-and-native.md § Decided, 2026-12-09; the owner: "A:
  0.9.1110"). kama 0.9.1110 (KR-492, `109a5274`) closes KY-81: `Quat.fromMat3` and `Quat.fromMat4` turn a rotation
  matrix back into its quaternion, and `Quat.nearestTo` gives the rotation of a matrix's polar decomposition, `m = R P`,
  by Higham's scaled Newton iteration, for a matrix with scale or shear in it. So the entry before's point 5 is never
  built: **`WorldPlace.rotation()` is `Quat.nearestTo` of its 3 × 3 part,** a mirrored part's sign taken out first,
  since `nearestTo`'s precondition is a positive determinant. It is the nearest rotation in the strict sense, the same
  whichever axis is listed first, where the sketch's orthonormalization, Godot's `Basis::get_rotation_quaternion`'s,
  keeps the first column and bends the others to it, so a skewed place's two answers differ. A camera and a light on a
  relative child are posed from it (point 4).
- **2026-12-09, built: a world place, the reads and `RelativeTransform`** (KYR-62's next piece, the sixty-ninth
  session, `3cef4c2`, `9406f1d` and `cb5dc8b`), test-first on kama 0.9.1111.
  - `kyoten::frame`'s `WorldPlace`, a zone, a 3 × 3 part and an offset, and `RelativePlace`, a transform's own value,
    beside `Pose` and `ZoneCoord`, so the render list can carry one without naming a world type. `then(child:)`
    composes a child's own value after a place, parent first, its skew kept; `position()` and `point(local:)` are
    exact, `rotation()` is `Quat.nearestTo` (the entry above), and `scale()` its columns' lengths, the first signed by
    the determinant.
  - `world()` and `relative()` on the `Transform` interface and on `WorldTransform`, whose world place is its own value
    in its zone.
  - `RelativeTransform`: its own value, and its world place as the step's end left it, which only
    `placeChild(child:, under:)` writes, through a `friend` grant. It blends its own value as a world transform's is
    blended, its place the newer sample's, since what draws a child composes its chain (point 6). It has no zone and no
    cut count of its own.
  - **Settled at the step, for the owner to object to:** the write is named `placeChild` and exported for the generated
    world; and the tool refuses a prefab's own entity naming `RelativeTransform`, a root, until `children` come, as
    decided for one with no placed ancestor. Its record, `"blend": "Linear"`, comes with `children`, the first time a
    case can see it.
  - **Tested:** 23 cases, every expected value worked by hand, each piece red first against stubs; 40 mutations, 39
    caught, two of them after their cases were sharpened, and one refused by kama; the tool's case red without its
    refusal.
  - **Next:** `children` and the link component, the end-of-step pass, the render list's place and the per-level
    blend, then fps's head child carrying the camera.
- **2026-12-10, the owner: the link between a child and its parent is a component, `ChildOf`** (the seventieth
  session's question 1, asked in full in the chat; the owner asked back first, "what are the "nodes" type right now?
  Does it make more sense in kama to have the component as you recommend or to have a property on the "node" as Unity
  and Godot?", then: "A: ChildOf"). The 2026-12-07 entry settled, for the owner to object to, a component on the child
  holding its parent's handle, filled at load, since records never hold handles; its name and its place were open.
  1. **kyoten has no node.** An entity is a `Handle`, 8 bytes, a slot and a generation; a slot in the world's
     `Lookup`, its table, chunk and row; and a row in its family's table, a column per component. No object holds an
     entity's fields, so a property "on the node" would be either a hidden column every table carries, as the row's own
     handle is, or a field in the lookup's slot. Either way every entity pays 8 bytes, roots included, and most entities
     are roots, and no processor can name it, since a processor's parameters are components.
  2. **A component, chosen:** only children pay; being a child is a fact about a table, known at build, so the pass
     that places children and the draw walk the child tables alone, with no per-row test; and a processor names it as
     any component, so the scheduler sees every reader, and the day reparenting comes, an ordinary write.
  3. **The peers, read at their source on 2026-12-10:** the engines built on objects keep it on the object, Godot's
     `Node::Data` holding `Node *parent = nullptr;` and a `HashMap<StringName, Node *> children` (`scene/main/node.h`),
     as Unity's GameObjects have `transform.parent`; every data-oriented one keeps it in a component: Unity Entities
     1.3's `Unity.Transforms.Parent`, "This component specifies the parent entity in a transform hierarchy", with a
     `Child` buffer the engine adds to the parent; Bevy's `pub struct ChildOf(pub Entity)`, read by `parent()`
     (`bevy_ecs/src/hierarchy.rs`, its doc alias `"Parent"`, its earlier name); and flecs's `EcsChildOf`, "Used to
     express parent-child relationships" (`flecs.h`).
  4. **Named `ChildOf`** ((A), chosen): it reads from the entity that holds it, the head a child of the player, so a
     processor's list says what it runs on. **Rejected:** (B) `Parent`, Unity Entities' name and Bevy's before its
     rename, shorter, but on the child "every entity with `Parent`" reads as every parent.
  - **Settled with it, for the owner to object to:** `ChildOf` holds the parent's `Handle`, read by `parent()`; a
    processor may read it and the tool refuses one taking it by `ref`, since reparenting is not designed; children are
    made right after their parent, depth-first by name, before the next placement, so handles follow that order. The
    parent's side, a root finding a child by its name, is KYR-62's second part, with `Current<C>` and `Send<C>`.
- **2026-12-10, the owner: a child that needs a place and names no kind of transform is refused where two kinds fit**
  (the seventieth session's question 2, the owner's own, asked mid-turn: "I wonder if we would want to error on
  required components rather than assume one?"; laid out in full in the chat; the owner: "B: Refuse"). The 2026-12-07
  entry settled, for the owner to object to, that a component needing a place adds the world kind on a root and the
  relative kind on a child when the record lists neither.
  1. **The 2026-11-06 rule stands:** a required component with defaults is added, and one without must be listed
     ("If a comonent doesn't have defaults it must be explicitly added").
  2. **A requirement of the interface has no single default where both kinds fit.** `Mesh`, `Camera`, `Light` and
     `Collider` require a transform, which either kind satisfies, and the kind is a choice of behaviour, not a value:
     `RelativeTransform` moves with its ancestor, and `WorldTransform` stays where it was placed, as Godot's
     `top_level` does.
     - **On a root,** where a relative transform is refused, and **on a child with no placed ancestor,** where it is
       refused too, only the world kind fits, so it is added, as today: the hello cube and fps's prefabs are
       unchanged.
     - **On a child under an ancestor that has a transform,** naming neither kind is refused at build, naming both and
       what each does: "child `player/head/gun` holds `Mesh`, which requires a transform, and two kinds fit: list
       `RelativeTransform` to move with `player/head`, or `WorldTransform` to stay where it is placed". It costs such a
       child one line, and fps's head, which names `RelativeTransform` for its 1.6 m, nothing.
     - `Character` names `WorldTransform` in its own `requires`, so it is added wherever it is.
  3. **Rejected:** (A) the relative kind assumed, every peer's default (a child follows its parent in Unity, in Godot
     unless `top_level` is set, and in Bevy whenever it has `ChildOf`), where a child meant to stay put follows its
     parent, found only by watching it move.
- **2026-12-10, built: a prefab's `children`, `ChildOf`, and a child placed at load** (KYR-62's next piece, part 1,
  the seventieth session, `ecd0dd0`, `5635708` and `0a5e97b`), test-first on kama 0.9.1111, then moved to 0.9.1113
  with every std::math name (`cfb66dd`).
  - **The engine** (`ecd0dd0`): `kyoten::world`'s `ChildOf`, a `type value` holding the parent's `Handle`, read by
    `parent()`, 8 bytes on every target, its record with no blend; and `RelativeTransform`'s record,
    `"blend": "Linear"`. `kyoten::content` reads `children` as a prefab's own key: each child's subtrees by its path,
    `player/head`, through the layers, lowest first; what a child starts from, its written `from` (a nested prefab) or
    its parent's origin's child of the same name (a variant's child, laid over its base's by name); a variant's `null`
    dropping a child in its declaring layer; and every entity a prefab makes, the prefab, then each child by name, each
    child's own before the next (`entitiesOf`, `entityNames`). `addPrefab` is the one reading of a layer's prefab with
    its children, exported so the `kyoten` tool reads the same records in the same words.
  - **Refused as read, by path:** `children` that is no object; a child that is neither an object nor `null`; a higher
    layer's `null` on a child, naming the lower layer it is over, since a higher layer lays its values and drops none of
    its children; and a prefab that would hold children without end, once, left out with what it would hold.
  - **The tool** (`0a5e97b`) reads `children` through that reader, so build and load refuse a prefab's children in the
    same words. Each child is an entity named by its path, whose generated names spell it `player_head` (`identOf`):
    a child's name is a lowerCamel identifier, which has no underscore, so no two paths, and no path and prefab, give
    one name. A child's components are its own keys laid over what it starts from, and it joins its base child's
    family when their sets match; each child holds `ChildOf` in a column of its own beside its row. The transform's
    kind is as decided (the entry above): a requirement of the interface adds `WorldTransform` on a root and on a child
    with no placed ancestor, and under one is refused naming both kinds. A reader of the interface, `const Transform`,
    is handed each family's own kind, blended, and `RelativeTransform` is blended `Linear` as `WorldTransform` is.
  - **Refused besides, by path:** a child naming `RelativeTransform` with no placed ancestor; an entity holding both
    kinds, which covers `Character` on a relative child, since it requires `WorldTransform`; a record naming
    `ChildOf`; a child's name that is no lowerCamel identifier, naming the fix; a child `from` no prefab; and a
    processor taking `ref ChildOf`.
  - **The generated loader** makes each placement's entity, then its children depth-first by name (`tree_<entity>`),
    each child's link its parent's handle, a relative child placed under its nearest placed ancestor by `placeChild`
    before it is made, so its gain hooks, a `Collider`'s among them, see its place.
  - **Settled at the step, for the owner to object to:**
    1. **The end of a nesting.** A child is refused when it is made as the same entity one of its ancestors is made
       as, where "made as" is the nearest member of its chain, itself first, that some layer writes. It replaces a first
       rule, "a child's chain reaches its ancestor", which recursed without end on a variant of a self-holding prefab
       and refused a finite nesting, a variant dropping the child it would repeat through; both have cases.
    2. **A child's declaring layer** is the lowest that writes it as an object, in the reader of its components and
       in the names of its children alike, so a child a variant dropped and a higher layer writes again is declared by
       that layer, and its `null` drops a grandchild (`5635708`). Found by the mutations below: the two readers had
       counted it differently, so that `null` was neither refused nor obeyed.
    3. **Not built yet:** a `Collider` whose chain moves is refused only once the end-of-step pass says what moves
       (part 2).
  - **Tested:** the engine's cases from 1,220 to 1,266, each red first, a variant of a self-holding prefab hanging
    before its fix; the tool's `children` fixture, 13 entities made and run, their links and places, a variant laying
    over and dropping a child, a nested prefab, a group with no transform and the interface's reader, 17 cases each red
    without the code it holds, the blend's without its record; and the `nested` and `kinship` fixtures, each
    refusal's exact line, 14 cases. The engine's 24 mutations, on a worktree (a copy freezes the package junctions, so
    its mutations falsely survive): 17 caught at once, two malformed and caught when rewritten, and of five that
    survived, four caught by new cases with `5635708`'s fix, whose own mutation is caught, and one equivalent
    (made-as-null-counts: a chain reaches a member every layer drops only past one a layer writes as an object, since a
    child is inherited only where no layer drops it). The tool's 27 mutations, run in the seventy-first session on a
    worktree, each on its own fixture's group: 21 caught at once; one refused by kama (`DynamicArray` has no `insert`)
    and rewritten with `pop`, then caught; one survived, a placed parent counted only when it holds the world kind, since every
    placed parent in the cases did, sharpened by a grandchild under a relative parent (`4f82482`), then caught; three equivalent
    (a child's start read from its written `from` before its parent's origin, which `originOf` already does, and the
    interface's blend and its held kind read as the world kind's, since both kinds' records blend `Linear`); and one
    not reachable by any build the tool makes today (child-layer-not-laid: a child's values laid from a layer under
    the game's, where the only such layer is the engine's, which declares no prefab), left open until a layer below a
    game's declares one.
  - **The web code** grew with it: the hello cube's 351,391 B to 357,109 B and fps's 605,021 B to 610,911 B on emcc
    7.0.4, the content reader reading a prefab's children, linked into every game, and the loader's tree functions,
    built together with the std::math rename and not bisected; each record is written with that reason.
  - **Next:** the end-of-step pass (part 2), drafted test-first; the render list's place and the per-level blend
    (part 3); then fps's head child carrying the camera (part 4).
- **2026-12-10, built: the end-of-step pass** (KYR-62's next piece, part 2, the seventy-first session, `090be16`, its
  fixture sharpened by `4f82482`), test-first on kama 0.9.1113, as the 2026-12-07 entry's question 4 and the
  2026-12-09 entry's questions 3 and 4 shape it. With it, physics.md § Decided's items 1 and 2 of 2026-12-07 are built
  (its entry of 2026-12-10): a collider at its world place, and one whose chain moves refused at build.
  - **The generated world's `pass_place`,** called last in Constraints, after every processor of the step, so what
    reads a child after it, Output's processors and the render list, sees the step's place. By depth, parents first,
    each family holding `RelativeTransform` is walked, and a row is placed by the engine's `placeChild` under its
    nearest ancestor that has a transform, where its own value was handed to a writer at the step or that ancestor's
    place moved.
  - **`place_above`** follows a child's `ChildOf` to that ancestor, past a group with no transform, and says whether
    its place moved: a world transform's column handed to a writer at the step, or a relative one this pass placed at
    it, which its chunk's `placed_step` records.
  - The place is written through `placeChild` alone, so a column's stamp and its previous sample, the blend's, are
    untouched. The pass is generated only where a family holds the relative kind, so fps and the hello cube regenerate
    byte for byte as before.
  - **Settled at the step, for the owner to object to:**
    1. **What moved is known by chunk,** as the stamps know it: a column handed to a writer at the step counts every
       row of its chunk as moved, whether or not the writer changed it. Placing a row that did not move gives the
       place it had, so it costs work and never a wrong place.
    2. **A family whose members sit at several depths is walked whole at each,** since a row does not record its
       depth; placing a row again under its parent's final place gives the same place, so it ends on its chain's.
  - **Tested:** the `children` fixture gains `Slider` and two movers, `slideRoot` on its roots in Update and
    `slideChild` on a relative child in Constraints, run one step, and four cases hold the places after it, each red
    before the pass: a root's mover moving its children and grandchildren; a child under a group with no transform
    moving with its nearest placed ancestor; a variant's mover moving the child it lays over and that child's own; and
    a child's own mover moving it and its child in another family under an ancestor that did not move. A fifth,
    drafted with them, a world-kind entity nothing moved keeping its place, held nothing the pass could change and was
    dropped. The group 21 cases. Its eight mutations, on a worktree after the push, all caught: the pass run at
    Update's end by `slideChild` in Constraints (`4f82482`), sharpened for it.
  - **Next:** the render list's place and the per-level blend (part 3); then fps's head child carrying the camera
    (part 4).
- **2026-12-11, built: the render list's place and the per-level blend** (KYR-62's next piece, part 3, the
  seventy-second session, `9e92f7f` and `6f775cd`), test-first on kama 0.9.1113, as the 2026-12-09 entry's points 3, 4
  and 6 shape it.
  - **A drawn mesh carries its world place** (`9e92f7f`). `DrawnMesh` carries a `WorldPlace`, its zone, 3 × 3 part and
    offset, where it carried a `Pose` and a scale, so a mesh whose chain skews it, a child turned under a parent's
    uneven scale, is drawn as its chain composes it. The platform's `keepMesh` lays the place out as the `F32Mat4` an
    instance is placed by, `placeMatrix`: the part's columns, each with w 0, and the offset with w 1, in its zone's
    cell. A camera and a light keep their `Pose` (point 4), and `poseMatrix` stays for them. The tool's extract writes a
    mesh's entry from its world transform blended at the frame's time, made a world place.
  - **A relative child is drawn** (`6f775cd`). The extract lists each family holding `RelativeTransform`, by depth,
    parents first, as `pass_place` walks them. A row's own value is blended at the frame's time, its nearest placed
    ancestor's place is found and blended the same way, and the two are composed with `WorldPlace.then`: each level
    blended, then its chain composed, so a child turning with its parent is drawn on the arc it turns through, never on
    the chord between two composed places (point 6). A mesh carries that place; a camera's and a light's pose is read
    from it as the nearest fit, its zone, position and rotation (point 4).
  - **What a relative family keeps for it:** each row's frame place and its root's cut count, `shown_place` and
    `shown_cuts`, as the last list that wrote them drew them, and per chunk that list's number, `shown_list`; the world
    counts its lists. `shown_above` climbs from a child's link to its nearest ancestor with a transform, past a group
    with none, as `place_above` does: a world-kind ancestor's place blended at the frame's time, a relative one's the
    frame place its depth's walk kept before its children's. The code is generated only where a family holds the
    relative kind, so fps and the hello cube regenerate byte for byte.
  - **Settled at the step, for the owner to object to:**
    1. **An ancestor's blended place is the frame place its depth kept,** reached by one lookup, or a climb past a
       group with no transform, as the peers keep a world matrix per entity (Bevy's `GlobalTransform`, Unity's
       `LocalToWorld`). Climbing the whole chain for each row and blending each level, the other way, keeps nothing but
       costs a lookup a level for each child every frame and repeats its siblings' work. An undrawn middle level is still
       walked, since it carries the place to its drawn children.
    2. **What lists a child again is known by chunk,** as the end-of-step pass's moves are: a world-kind ancestor's
       column handed to a writer since the last list or still blending, a relative ancestor's chunk whose frame places
       this list rewrote, or its own value moved or still blending. Listing a row that did not move costs work and
       never draws a wrong place.
  - **Tested:** the engine's `skewCases`, the sixty-eighth session's sketch's sign, turned 30° on a wall scaled 10 × 3
    × 0.5: its corner, carried through the instance's matrix, lands where its composed place puts it, 530 mm from where
    its nearest position, rotation and scale put it; and its matrix is its part's columns and its offset, bit for bit, in
    its zone's cell. Both red on a stub building the matrix from the nearest fit, then green; the engine's 1,269 cases.
    The `children` fixture gains a crane turning a quarter turn a step, its boom a relative mesh with a slider of its
    own, the boom's hook a light and an eye a camera; a still shed with a roof; and a lift teleported each step, with a
    cage. Lists at four frame times hold the boom on the arc at its own value and its root's turn, each blended, the
    still hook listed under its moving parent, the hook's light and the eye's camera posed from their places, the cage
    carrying its root's cut count, the roof listed in the whole list alone, and the last list empty: the group 28 cases,
    six red before the extract listed relative families, and 32 once sharpened for the mutations (`0a2c394`).
  - **Its mutations,** on a worktree after the push. The engine's four, on the first commit, all caught: the matrix
    built from the nearest fit, its columns transposed, its offset dropped, and the origin's cell. So was the tool's
    mesh place taken unblended, on the `drawn` fixture. Of the tool's 23 on the extract of a relative child, 16 were
    caught at once, and seven survived for want of an entity the fixture lacked:
    - five were caught once the `children` fixture gained them (`0a2c394`): a rider under the cage, a relative parent's
      cut count; a still porch whose group holds no transform and whose lamp slides by its own value, the climb past the
      group, a child's own move and its own blend; and a cart moved at 30 Hz, an ancestor handed out once since the last
      list, which has no sample before its newest, so its blend says nothing and only its step does;
    - one is equivalent (own-whole-ignored): at the first list every row is entering, and at a later whole list each
      row's kept place is still right, since a row whose chain changed was placed again;
    - one is not reachable by any build the tool makes today (entering-ignored): no row enters after load until
      `Create<P>` is built, and the first list is whole. It stays open until a row can enter.
  - **The web code** grew with the first commit: the hello cube's to 357,409 B (+300 B) and fps's to 612,071 B (+431 B)
    on emcc 7.0.4, each written with its reason (fps `98b3e16`); the second regenerates both byte for byte.
  - **Next:** fps's head child carrying the camera (part 4).
- **2026-12-11, built: fps's head carries the camera** (KYR-62's next piece, part 4, the seventy-second session; fps
  `97a3e4e`, its cases kyoten `e941d34`), as the 2026-12-09 entry's questions 3 and 4 shape it.
  - **The player prefab's `children`** hold `head`, a `RelativeTransform` 1.6 m above the player's feet, and the
    `Camera` moves to it from the player's own entity. Its place is the body's, turned and blended at the frame's time,
    composed with the head's (part 3), and the camera's pose is read from that place. Nothing in the engine changed for
    it: fps names the head in its records alone, and the tool generates the rest.
  - **Tested** in kyoten's tool tests (`example_tests.kama`): four of fps's cases rewritten for the eye, their bounds
    from the yard's geometry and the camera's 60° field of view. In the air at the second frame, the eye 2.6 m up, the
    crate's middle is at row 572 of 720; landed, the floor is in sight and the crate's middle at row 453; at the crate's
    face the crate fills the frame, natively and on the page. Each was red natively on the camera at the feet, at rows
    358 and 203 with no floor and half the frame at the face, then green: 38 cases natively and 68 with the page in Edge,
    Firefox 160 and Chrome for Testing, debug and release.
  - **The records:** fps's lines 41 to 42, and its web code 612,071 B to 617,555 B on emcc 7.0.4, 5,442 B of wasm and
    42 B of JS: fps holds a relative family for the first time, so its generated world gains the loader's children, the
    end-of-step pass and the extract's frame places. Each is written with its reason.
  - **Next:** the player's look granular, the head tilting itself by the `Actions` it carries, which needs nothing new
    (the 2026-12-07 entry, item 2); then KYR-62's second part, `Current<C>`, `Send<C>` and a root's way to a child's
    handle by its name, first used by the player's look written at the root and compared with the granular form.
- **2026-12-11, built: the player's look, granular** (KYR-62, the seventy-third session; fps `fcd9215`, its cases kyoten
  `f0b5167`), as the 2026-12-07 entry's item 2 shapes it: the head tilts itself by the `Actions` it carries, and the
  body turns itself, as before. Nothing in the engine or the tool changed for it.
  - **The head carries the player's actions and its own pitch.** fps's player prefab's `head` child gains
    `"Actions": { "player": 1 }` and `Head`, a component of the game's own: the radians it tilts for each unit of look,
    its limit and its pitch. `tilt`, a processor in Update beside `walk`, adds `look.y` times the turn to the pitch,
    holds it within the limit with std::num's `clamp`, and makes the head's `RelativeTransform` rotation from it, about
    its X axis. The pitch is kept as a number and never read back from the rotation. The generated passes hand the
    head's family its player's actions as they hand the body's, and the end-of-step pass and the extract place and
    draw the tilted head as parts 2 and 3 built them. The binder turns the mouse's and a stick's Y over, so up is a
    positive `look.y`, and a positive turn about X looks up.
  - **Settled at the step, for the owner to object to:**
    1. **The bound is ±89°**, `Head`'s `limit` by default, as Godot's first-person demo clamps (the 2026-12-07 entry,
       item 2); Bevy's `first_person_view_model` holds π/2 − 0.01, and Unreal's camera manager ±89.9°. Short of
       straight up and down, a turn of the body never rolls the view.
    2. **The names:** `Head` for the component, on the entity named `head`, and `tilt` for the processor, as `Walker`
       and `walk` are the body's.
    3. **The head's own sensitivity,** `Head.turn`, 0.002 radians a unit, as `Walker.turn`: granular, the head reads only
       its own entity. Both are in radians, as the game's maths is; the engine's `Camera.fov` is in degrees.
  - **Tested** in kyoten's tool tests (`example_tests.kama`), natively, debug and release, each band worked from the
    yard's geometry, the eye 1.6 m up and the crate's face 4 m ahead, 0 to 2 m high, through the camera's 60° field of
    view: the mouse moved up 50 units, a tenth of a radian, puts the crate's middle from 70% to 75% of the way down
    (row 523 of 720, the geometry's 523), and moved down from 51% to 56% (row 384, the geometry's 385); looked up hard,
    then down by 89°'s worth, 776.6715 units, the crate's middle is where it was at rest, within 2 rows (row 452, rest's
    452, a bound 1° off putting it 12 rows away), and the same looked down hard; and a pad's right stick pushed up for
    two frames tilts it as the mouse does (row 523). On the page in each browser, debug and release, the mouse moved up
    is held to the same band, a share of the frame (row 784 of 1080). The up, down and pad cases were red natively,
    debug and release, on fps `97a3e4e`, the crate's middle at row 452 with nothing tilting, and the page's in Edge, at
    row 679 of 1080; then green: the example group's 48 cases natively and 102 with the page in Edge, Firefox 160 and
    Chrome for Testing, debug and release, Firefox's debug leg run again alone after its first web build ran out of
    memory beside a build of kama on this machine. The two clamp cases were green on `97a3e4e`, where nothing tilts, so
    they are proved by mutation.
  - **Mutations,** run after the push, natively, on fps's group alone, with the code restored byte for byte after each:
    the four under the two clamp cases were all caught, each by those cases alone, in debug and release. With the upper
    bound gone, a hard look up and then back down left the crate's middle at row 0, and with the lower bound gone the
    mirrored look did the same. With the limit at 90° the crate's middle ended at rows 464 and 440, and at 88° at 440
    and 464. The other seven mutations `.scratch/s73/mutate.py` lists were not run, because the cases over that code
    were red first: the sign turned over, the pitch not kept, the turn about Y, `turn` ignored, `look.x` read, `tilt`
    not scheduled, and the head's actions dropped.
  - **The page's run** is a helper of its own now, `pagePlayed`, so each browser plays the walk into the crate and the
    look up; the gate counts each leg by the walk's "the frame written is a PNG" case, and the look's own size case is
    worded apart. The look adds about 40 s a browser and mode.
  - **The records:** fps's lines 42 to 58 (`player.kama`'s `Head` and `tilt`, the records naming them on lines they
    had), and its web code 617,555 B to 619,626 B on emcc 7.0.4, each written with its reason.
  - **Next:** KYR-62's second part, `Current<C>`, `Send<C>` and a root's way to a child's handle by its name, first used
    by the player's look written at the root and compared with this granular form.
- **2026-12-12, the owner: KYR-62's second part, a root's way to its child and `Current<C>` and `Send<C>`'s details**
  (the seventy-fourth session; asked in full in the chat, each with its example, its problem and the peers read at
  source). The owner on the first: "I thought we store a list of children already?... In unity when you write a
  monobehavior you can selectively store a reference to anything. It is also dynamic as it is a variable", then
  "basically holding handles is probably the best default", then "2 confirmed"; on the second, after asking whether
  these rules are what keep the engine parallel and whether each is the production answer, "3 yes".
  1. **A root reaches its child through a `Handle` field of its own component, filled from the child's path at load.**
     - **What a game writes:** a component of its own declares a field of type `Handle`, and the prefab's record writes
       the child's path there, as a string: `"Looker": { "head": "head" }`. The loader turns the path into the child's
       handle when it makes the entity, at load or by `Create<P>`, as it fills `ChildOf`, so records still hold no
       handles. A field the record leaves out holds no entity.
     - **It is a variable:** code may point it at any entity, a turret's target or a held item, as a Unity
       `MonoBehaviour`'s serialized reference is filled before the code runs and is a field all the same. A handle that
       names no entity, or one since destroyed, answers `Gone` through `Current<C>`, which the reader's `match` must
       handle, so it never crashes.
     - **Checked at build:** the tool refuses a path that names no child of the prefab that holds the component,
       variants and content layers applied.
     - **What is stored:** one handle where a component asks for it, and nothing elsewhere. The engine keeps no list of
       an entity's children today: only `ChildOf`, the link up, on the child.
     - **Peers, read at source:** Unity's DOTS character sample bakes the view entity into an `Entity` field
       (`GetEntity(authoring.ViewObject, …)`); Unity's Starter Assets hold a serialized reference to the camera target;
       Godot resolves `$Head` once, at ready (`@onready var head`). flecs offers a lookup by name (`ecs_lookup_child`).
     - **Rejected:** a fixed `Child` type no code could reassign, the first recommendation, which checked one thing more,
       a field the record leaves empty, at the cost of the variable; a generated list of every child on each root
       (`PlayerChildren { Handle head; }`), which ties a processor to one prefab and stores every child's handle read or
       not; and a lookup by name while the game runs, a string matched at each call and a typo found only in play.
     - **Later, each its own row:** a list of an entity's children, to visit them, with `Destroy`, which must find them;
       a find by name on that list, for a name not known at build, a mod's tool or a console; and the run-time queries
       a game asks the world, by component or by name, as Unity's `FindObjectsByType` and Godot's groups are: none is
       built, the world matches processors to tables at build (question 2), and the world tier's query contracts are a
       raycast's and a nav path's (REFERENCE's tiers).
  2. **`Current<C>` and `Send<C>`'s five details, as recommended.** Each keeps a processor's rows free to run in parallel
     with a serial run's bits: a processor writes only its own entity directly, reads another live only after that
     component's writers, and changes another only by a send, applied at the phase's end in a fixed order. None is a
     stopgap.
     1. **A read:** `get(of:)` answers `Found<C>`, `Here(value:)` with a copy of C, `Gone` for an entity destroyed or
        holding no C, or `Unloaded`. A read is one handle lookup, one indirect call and the copy, and no allocation:
        `Current<C>` is a contract the tool implements over the game's tables and hands over as a borrow (probed on
        0.9.1126, `.scratch/s74/probe-current-b`).
     2. **A send replaces the whole C** at the phase's end: `add(to:, value:)`. To change one field of another entity a
        processor reads its C, changes the field and sends it back; a game may instead send a small component of its own
        for the receiver's processor to apply. A component sent must state a `combine` (decided at question 8), and the
        engine's `RelativeTransform` and `WorldTransform` state `First`, so a game can send them.
     3. **`First` is the lowest sender's handle, then the order of its `add` calls,** as ties break by handle (question
        4); a send that loses is dropped whole.
     4. **A send that cannot land is dropped:** its target gone, unloaded or holding no C, which is ordinary play (a
        bullet whose target died this phase). The engine counts the drops of each step by reason, a lost `First`
        among them, for tooling, so none is invisible. Once side stores are built, a send of a `Side` component makes it
        on its target.
     5. **A processor may read `Current<C>` and send C:** the read runs after C's direct writers, and the send lands at
        the phase's end. One taking `ref C` and `Current<C>` stays refused, since its rows run in parallel.
     - **The price:** the look at the root is longer than the granular form, its read, its `match` and its send; fps's
       comparison measures it.
     - **Not in this row:** `Previous<C>`, which needs the last step's copy kept, and side stores.
- **2026-12-12, built: `Current<C>`, `Send<C>` and the handle that names no entity** (KYR-62's second part, step 1,
  the seventy-fifth session), test-first on kama 0.9.1126, as the entry above shapes it. This is the engine's half: the
  tool classifies and schedules them in step 2, and generates a reader and a queue per C in step 3.
  - **`kyoten::world::Current<C>`** (`engine/src/world/current.kama`): a contract `for resource` whose `get(of:)`
    answers `Found<C>`, `Here(value:)` with a copy, `Gone` or `Unloaded`. A processor takes it by `const ref`, the
    generated reader handed over as a borrow (probe b, 0.9.1126). Nothing answers `Unloaded` until zones unload (KYR-61).
  - **`kyoten::world::Send<C>`** (`engine/src/world/send.kama`): a contract `for resource` holding `add(to:, value:)`
    alone, and **`SendQueue<C>`**, the engine's implementation, which the generated world holds per C:
    - it names each row with `from(sender:)` before handing the queue over;
    - at the phase's end, `settle()` sorts the sends in place, by target, then sender's handle, then add order, which
      allocates nothing; it keeps the first send for each target and counts each other `LostFirst`;
    - the world lands the kept sends in target order through `targetAt(index:)` and `valueAt(index:)`, and reports each
      that cannot land with `dropped(why:)`;
    - `drops(of:)` answers the step's count for each `SendDrop`: `LostFirst`, `Gone`, `Unloaded` and `NoComponent`;
    - `clear()` empties it at the phase's end and keeps its buffer and the step's counts; `startStep()` sets the counts
      to zero.
  - **`Handle::none()`, `Handle`'s default ctor,** is the handle that names no entity: the last slot, which the lookup
    asserts it never issues, at generation 0. It orders after every handle issued, so a send to it comes last and lands
    as `Gone`. A `Handle` field a record leaves out holds it, once step 4 fills fields from records.
  - **Settled at the step, for the owner to object to:**
    1. **A processor sees `Send<C>`, never the queue,** so it cannot name a sender and move its sends ahead of another's.
       kama refuses the queue's members through the contract: *"the contract `Send<Head>` has no method `from`"*
       (probed on 0.9.1126). kama passes a resource to a `ref` contract parameter only once it is bound to a local of
       the contract's type, `Send<C> s = q;`, a borrow, which the generated code writes.
    2. **The handle that names no entity takes the last slot,** as Bevy's `Entity::PLACEHOLDER` takes the last index.
       Every handle the lookup issues, and every hash keyed by one, is as it was.
    3. **A send made before any row is named carries no sender,** as a processor over world components alone makes one,
       so it loses `First` to any row's.
  - **Found and fixed on the way:** `Lookup.locate` cast a handle's `uint32` slot to `isize` before comparing it. On
    wasm an `isize` is 32 bits, so the cast traps for any slot from 2^31 on, the handle that names no entity's among
    them: *"value 4294967295 does not fit the target range [-2147483648, 2147483647]"*. It now compares the slot as a
    `uint32` first.
  - **Tested:** 18 cases. Four in `lookup_tests.kama` hold the handle that names no entity: it is itself and no issued
    handle, the lookup answers gone for it, it orders after every issued slot, and it is a field's default. In the new
    `send_tests.kama`, three hold `Current<C>` over a hand-written reader standing for step 3's, and eleven hold the
    queue:
    - a lone send;
    - the lowest sender winning though its row ran last;
    - a sender's first of 48 adds winning;
    - the same winners in any order of rows;
    - target order, a send to no entity last;
    - each lost send counted once;
    - drops counted by reason;
    - a phase's end emptying the queue and keeping the counts;
    - the next phase's sends landing alone;
    - a step's counts starting at zero;
    - a send from no row losing.

    The engine's tests: 1,297 natively in debug and 1,291 on wasm under node in debug, none failed.
  - **Mutations:** 26, one at a time, on a fixture holding these cases alone (`.scratch/s75/mut`, built and run in
    3 s). 24 were caught. One more was caught by a case sharpened for it: a reported `LostFirst` not counted. One was
    shown equivalent and dropped: `clear()` keeping the add order, which ranks only the sends one `settle()` sees, and
    the queue is empty after `clear()`. The lookup's old cast was caught on wasm alone, where it traps. The lookup's
    refusal to issue the last slot is an assert no test reaches, since reaching it takes 2^32 - 1 issues.
  - **Next:** step 2, the tool.
- **2026-12-12, built: the tool's checks of `Current<C>` and `Send<C>`** (KYR-62's second part, step 2's first half, the
  seventy-fifth session), test-first on kama 0.9.1126. kama resolves the type argument, so the tool reads a parameter's
  `C` from its path (`kyoten::world::Current<game::Aim>`). The checks are in `tools/kyoten/src/schedule.kama`'s
  `classify` and `signature`.
  - **`Current` and `Send` leave the list of parameters decided and not built.** A processor taking one is checked, and
    each misuse is refused naming its fix:
    - `ref Current<C>`, or one by value, names `const ref`, and `const ref Send<C>` names `ref`;
    - `Current<Transform>` names the two kinds;
    - a world component names the read of the one W;
    - a type that is no `type value` is refused as no component;
    - Output's own state outside Output is refused, as it is when taken directly;
    - a send in Output is refused, since it writes at the phase's end and Output never writes the simulation;
    - `Current` or `Send` written without its import names the import, `kyoten::world::Current`.
  - **A processor taking `ref C` and `const ref Current<C>` is refused,** naming the send: its rows run in parallel. The
    interface's `Transform t` counts as writing either kind.
  - **A component sent states its `combine`:**
    - one whose record states none is refused, naming `"combine": "First"`;
    - one stating `Sum`, `Min` or `Max` is refused as not built yet, since those come with their first use.

    The engine's `WorldTransform` and `RelativeTransform` records state `First`, so a game may send them.
  - **One that passes every check is still refused, as decided and not built yet,** naming step 3. Until then the
    tool's `Access` and the generated code are as they were, and no game's generated code changes.
  - **Moved to step 3:** the reader of `Current<C>` scheduled after C's writers, with the conflict rule taught that a
    live read and a send conflict with nothing. The schedule's order is observed by running the generated game, as the
    `schedule` fixture is, so it is tested once the generated reader and queue exist.
  - **Tested:** 17 cases in the `processors` fixture (`refusal_tests.kama`): 14 refusals, each red before the change,
    and 3 checks of absence, each proved by mutation:
    - a valid read refused for nothing else;
    - a component stating `First` not refused for its `combine`;
    - `ref C` with `Current<C>` refused once, not as not built too, added for a mutation that survived.

    The fixture runs 66 cases.
  - **Mutations:** 20, one at a time on the `processors` fixture (`--only refusal:processors`, about 25 s each), the
    engine's `WorldTransform` record among them. All 20 were caught. One, `Current` and `Send` put back on the
    not-built list, was caught only after its case was added: written without the import, which the tool now names.
- **2026-12-13, built: the generated reader of `Current<C>`, run after C's writers** (KYR-62's second part, step 3's
  first half, the seventy-sixth session), test-first on kama 0.9.1126. The tool's `Access` gains `LiveRead`, and a
  `Current<C>` that passes step 2's checks is no longer refused. A send still is, until the generated send queue, step
  3's second half.
  - **What the tool generates, for each C some processor reads live, and for no other C.** fps, vr, the hello cube and
    31 fixtures regenerate byte-identical:
    - **A lookup function** in the passes file, `current_<C>(w:, of:)`, finds the handle's place. It answers
      `Here(value:)` with a copy of the row's C when the handle's family holds C, and `Gone` when the handle names no
      entity or its family holds no C. The world and the tables grant their fields to it alone, by `friend`. Nothing
      answers `Unloaded` until zones unload (KYR-61).
    - **A reader, `Current_<C>`,** implements `Current<C>` over a read-only pointer to the world. It is made once, at
      the top of each phase's pass that reads C live, and handed to each row's call as a borrow, `Current<C>`.
    - **It is sound in C:** kama emits no `restrict`, so the world can be read through the pointer while a row's chunk
      is borrowed. A processor never writes the C it reads live, which step 2 refuses. Probed on 0.9.1126,
      `.scratch/s76/probe-reader`.
  - **A live read runs after C's writers in its phase, with no order stated.** A writer of C is a processor taking
    `ref C`, or `Transform t` when C is a kind of transform. Each is ordered before each processor reading
    `Current<C>`: inside a group when both are in it, and otherwise between their places at the top of the phase.
    - **A live read conflicts with nothing,** since every writer of C runs before it.
    - **A circle those orders close is refused,** naming each live read in it: "since `ringB` reads `Moon` live, which
      `ringA` writes". Its fix is a send, which lands at the phase's end and orders nothing. When an order a record
      states is in the circle too, the message also names dropping one of the orders.
  - **Settled at the step, for the owner to object to:**
    1. **In Output, a live read of a C that blends answers C blended at the frame's time,** as Output's own `const ref C`
       is (frame-phases § Decided, 2026-11-04). It has its own lookup, `shown_current_<C>`, which blends the row's
       previous sample with its newest at the frame's alpha. So a camera reading its parent's `WorldTransform` sees the
       parent where it is drawn.
    2. **A hook taking `Current<C>` is refused,** by the hook rule: a hook runs as a row is made or removed, outside a
       step, and reads only the row it runs for. The message names a processor as the place to read another entity's
       component live.
  - **Tested:** 15 cases.
    - **The new `live` fixture** (`requires:live`, 8 cases). In Update a child's `peek` reads its parent's `Aim` live.
      `raise` writes it, and its path sorts after `peek`'s with no order stated. Frame 1 reads pitch 2 and frame 2
      pitch 3, each this step's value. A parent holding no `Aim` reads `Gone`, and so does `Handle::none()`. In Output
      a child reads its parent's `WorldTransform` live, and midway through step 2 it sees x 3000 mm, the parent's own
      read, never the newest sample's 4000.
    - **In the `processors` fixture**, now 70 cases:
      - the valid read refused for nothing, and in no conflict while two writers of C still conflict;
      - a circle of two live reads, refused naming both reads and the send, and no order to drop;
      - a circle a stated order closes with a live read, refused naming the read, the orders and the send;
      - a circle the interface's writer closes, `Transform t` ordered before a live read of `WorldTransform`, added
        for the mutation that drops the interface from C's writers, which no other case would catch.
    - **In `mishooked`:** the hook refused.
    - **Red before the change:** on the tool before it, the `live` fixture was refused as not built, and so were the
      circles' and the hook's. The checks of absence are proved by mutation.
  - **The smoke:** the engine's tests, 1,297, and the tool's, 562, natively in debug, none failed. The orbit case,
    added after, runs green on the same tool with its fixture's other 69. `kyoten check` holds the engine's fence, tiers
    and platform rule.
  - **Mutations:** 13 on these fixtures alone, run on a worktree of the commit, each caught. They were:
    - the orders from C's writers dropped, all of them, inside a group, or at the top level;
    - the interface's `Transform t` not counted as a writer of a kind of transform, caught by the orbit case alone;
    - Output's live read answering the newest sample, handed the step's reader, or blending from that sample to itself;
    - `Here` answered as `Gone`;
    - the family's table left unchecked;
    - a hook let read live;
    - a circle refused without naming the read that ordered it;
    - "drop one of the orders" offered for every circle, or for none;
    - a live read taken for a read of the processor's own table.
  - **Next:** step 3's second half, the generated send queue.
- **2026-12-13, built: the generated send queue of `Send<C>`, landed at the phase's end** (KYR-62's second part, step
  3's second half, the seventy-sixth session), test-first on kama 0.9.1126. The tool's `Access` gains `SendTo`, and
  step 2's refusal of a send as not built goes, so step 3 is whole: a processor may read another entity's component
  live and send it one.
  - **What the tool generates, for each C some processor sends, and for no other C.** fps, vr, the hello cube and 31
    fixtures regenerate byte-identical:
    - **The world holds a queue,** `send_<C>`, the engine's `SendQueue<C>`. `pass_input` starts each step's drop counts
      at zero, and the world answers them, `drops_<C>(of:)`, for tooling.
    - **Before each row's call, the pass names the row's handle as the sender,** and lends the queue to the call as
      `Send<C>` in a block of its own. Before a call that runs once, not per row, it names the handle that names no
      entity, so the last row's sender never carries over.
    - **At the end of each phase that sends C,** before `pass_place` in Constraints, `land_<C>` settles the queue by
      `First`. It writes each kept send over its target's C as a writer's write is: the column is stamped at the step,
      so the extract lists it and `pass_place` places a relative child, and a blending column's previous sample is
      kept at the step's first write, so Output blends from it. A send whose target is gone is counted `Gone`, one whose
      target holds no C `NoComponent`, and the queue is cleared. Nothing counts `Unloaded` until zones unload (KYR-61).
  - **A send orders nothing and conflicts with nothing:** it lands after every processor of its phase, so a writer of
    C needs no order with a sender of C, and a processor later in the phase reads C as it was before the sends.
  - **Settled at the step, for the owner to object to:**
    1. **A processor that runs more than once a step sends nothing,** by its own iterations or its group's: its sends
       land once, at the phase's end, so no round would see another's, and each target would keep its first round's.
       It is refused naming why. Lifted when a solver needs sends that land each round.
    2. **A hook taking `Send<C>` is refused:** a hook runs as a row is made or removed, outside a step, where no
       phase's end lands a send.
    3. **The collider stopgap counts a send as a mover** (physics.md § Decided, 2026-12-07, item 2, until KYR-82). A
       send of a kind of transform may land on any entity holding that kind, so a collider on such an entity, or on a
       relative child under one, is refused, naming the sender and the kind. KYR-82's moving bodies replace it.
    4. **The world answers each sent C's drops by a method named for it,** `drops_<C>(of:)`, as it names each table
       and queue, until tooling asks for one surface over every queue.
  - **Tested:** 18 cases.
    - **In the `live` fixture** (`requires:live`, now 12 cases), mast's bell is rung by sends in Constraints:
      - `toll` sends from mast to the handle that names no entity;
      - `bang` runs once and sends to mast, as no entity;
      - `ring` sends from `ark`, whose handle is the highest and whose row runs first, and from mast's eye, each twice
        to mast and once to itself, which holds no bell.

      The eye's first send lands, 11 at step 1 and 12 at step 2. Every other rule gives another number: the first add
      overall 7, the last 911, the once-run processor keeping mast's handle 7. `listen`, later in the phase, hears the
      bell as it was, 0 then 11. Each step drops 4 sends as lost, 1 as gone and 2 as holding none, counted from zero.
      Post's eye sends itself its relative transform, 1 m higher each step: it is placed under post that step, at Y
      2 m and then 3 m, and Output draws its own Y midway at 2.5 m, from the sample it replaced.
    - **In the `processors` fixture**, now 73 cases: a send of `Beat` and of the engine's `WorldTransform` refused for
      nothing; a writer of `Beat` in no conflict with its senders; a sender that runs twice a step refused, and one in
      a group that runs three times, naming the group.
    - **In `mishooked`:** a hook that sends refused.
    - **In `physical`**, 7 cases on records written for one run: a processor sending `WorldTransform` refuses the
      wall's collider and its post's, under it; one sending `RelativeTransform` refuses the post's alone.
    - **Red before the change:** on 3a's tool the `live` fixture was refused, sends not built, and so were the
      senders' cases, the hook's and the colliders'. The checks of absence are proved by mutation.
  - **The smoke:** the engine's tests, 1,297, and the tool's, 578, natively in debug, none failed. `kyoten check` holds
    the engine's fence, tiers and platform rule.
  - **Mutations:** 17 on these fixtures alone, run on a worktree of the commit after its push, each caught. They were:
    - in the schedule:
      - a send counted by the conflict rule;
      - a sender that runs twice a step let through, or one in a group that runs three times;
      - a hook let send;
      - a send of a kind of transform not counted as a collider's mover, or a relative child's collider left out of
        what a sender moves;
    - in the generated code:
      - the sends never landed;
      - no sender named before a row's call;
      - a once-run call keeping the last row's sender;
      - the queue never settled, or never cleared;
      - the column never stamped, or its previous sample not kept;
      - a send to a gone target uncounted, or one to a target without C;
      - the counts never restarted at a step;
      - the sends landed after `pass_place`, not before.
  - **Next:** step 4, a `Handle` field written in records as a child's path.
- **2026-12-13, the owner: step 4's three questions** (the seventy-seventh session, asked in full in the chat; the third
  asked twice, the second time in plain terms with the peers read at source, after the owner asked "I'm not sure I
  understand the pros and cons here... You looked at bevy, Unity, and Godot?"). Planning step 4 found two things the
  entry of 2026-12-12 did not settle. kama's query answers a field with no type, so the tool cannot tell which of a
  component's fields are `Handle`s. And a root is made before its children, since each child's `ChildOf` holds its
  parent's handle, so a root's `Handle` field naming its child cannot be known when the root's row is made.
  1. **The tool learns a field's type from kama** (KY-83, filed the same day; the owner: "Why doesn't kama report the
     type? that is very strange to me as it is a type safe language and yes it sounds like option 1 is to report the
     type"). kama checks every field's type, and its completion spells it (`src/kama.query.cpp:2961`), but its query
     makes a field's entry with no signature, where a function's, a method's, a ctor's and a type's each build one
     (`:771`). The ask is a field's type, the path that type resolved to, and its serialization marks, as a parameter's
     answer carries its type. The tool's half of step 4 is built on the bump that carries the fix. **Rejected:** the
     tool reading a field's declaration out of its source, a stopgap that breaks on a declaration split over lines or an
     import renamed with `as`.
  2. **A tree's handles are reserved before its rows are made** (the owner: "A: reserve first"), so every row is whole
     when its gain hooks run.
     - **How:** the lookup gains `reserve()`, a handle that answers gone until `place(who:, at:)` gives it its row. The
       loader reserves every handle of a prefab's tree depth-first, in the order it makes them today. Then it makes each
       row with its `ChildOf` and its `Handle` fields already set.
     - **What it changes:** nothing a game sees today. Handles are issued as before, so every hash and generated file
       stays as it is. A reserved handle whose row is refused stays gone until `Destroy` frees slots; at load any
       refusal fails the load.
     - **Peers, read at source:**
       - Bevy 0.16's `DynamicScene::write_to_world_with` (`bevy_scene/src/dynamic_scene.rs`) spawns every entity of the
         scene empty first: "First ensure that every entity in the scene has a corresponding world entity". Then it
         writes each component, mapping its entity references before inserting it (`bevy_ecs/src/reflect/component.rs`,
         `apply_or_insert_mapped`: `C::map_entities`, then the insert), so its `on_add` and `on_insert` hooks see them.
       - Unity's Entities 1.3, `EntityManager.Instantiate`: "the entire group is cloned as a new set of entities. Entity
         references on components that are being cloned to entities inside the set are remapped to the instantiated
         entities", in the one call.
       - Godot's `SceneState::_instantiate` (`scene/resources/packed_scene.cpp`) makes every node, then sets each
         exported node reference ("Replace properties stored as NodePaths with actual Nodes"), before `_ready` runs.
       - Unity's manual does not state the order for a GameObject's `Instantiate` and `Awake`, so it is not cited.
     - **Rejected:**
       - filling each field after the tree is made, where a gain hook would see the handle that names no entity;
       - Godot's order, every gain hook run after the whole tree is made, where a hook refusing the root would have to
         unmake the rows below it.
  3. **The bump waits for KY-83's fix** (the owner: "B: one bump later"): one bump, to the kama that fixes KY-83, which
     carries KY-82's fix (0.9.1134) too, and the four packages by version follow it ([web-and-native.md](web-and-native.md)
     § Decided, 2026-12-13).
  - **Settled at the step, for the owner to object to:**
    1. **A path is relative to the entity whose component holds the field,** `/`-separated, and names any entity below
       it, `head` or `head/eye`, as content names children by path.
    2. **A placement may re-point a `Handle` field** the same way, its path relative to the placed prefab, checked at
       load against the prefab's children.
    3. **A `Handle`'s own wire form is its slot and generation, which a record never writes.** The loader lifts a
       `Handle` field's path out of a record and puts the wire form of the handle that names no entity in its place,
       before kama's strict reader merges the rest. It refuses anything but a string there, naming the path form. A
       save, when one is designed, remaps the handles it reads.
    4. **`Create<P>`, not built yet, fills `Handle` fields** when it is built, through the same tree functions.
- **2026-12-13, built: step 4's engine half: the reserved handle, and a `Handle` field's path lifted out of its trees
  and found in its tree** (KYR-62's second part, the seventy-seventh session), test-first on kama 0.9.1126. The tool's
  half is built on the bump that carries KY-83's fix (the next built entry). Nothing a game generates calls the engine
  half by itself, so fps, vr, the hello cube and every fixture build as before.
  - **The lookup reserves** (question 2). `reserve()` issues the next slot at generation 0 with no row, and
    `place(who:, at:)` gives it the row its entity was made at. `issue(at:)` is the two at once, so every handle issued
    is as it was. A reserved handle answers gone until it is placed. Placing a handle the lookup did not reserve, or
    placing one twice, fails an assert.
  - **A `Handle` is written as its slot and generation** (settled 3): `{ "slot": 3, "generation": 1 }`. So a game's
    `@generate`d component may hold a `Handle` field, which kama refused while `Handle` had no wire form.
  - **kyoten::content's `liftPath(trees:, key:, component:, whole:, no:)` lifts a `Handle` field's path out of a
    component's trees,** one a layer, lowest first:
    - It answers the highest layer's path, or "" when no layer sets the field.
    - Each tree that sets the field is laid as setting the handle that names no entity, in the field's place, so kama's
      strict reader merges the rest.
    - A component read whole gets that handle in its first tree where the record leaves the field out.
    - A value that is not a string is refused, naming the path form, and so is an empty path. Each is lifted all the
      same, so the reader does not refuse it a second time.
  - **`targetOf` finds where a lifted path points** (settled 1): the place of the entity it names in its root's tree,
    the entities that tree makes in the order its handles are reserved, the path read from the entity holding the field.
    "" names none. A path naming no entity below its holder, `..` included, is refused, naming those that are: "the
    entities below it are `ear` and `head`", or, below an entity with none, "none is below it, so leave the field out to
    name none".
  - **`pick` sets a field as its tree is made:** its target's handle, from the handles the tree reserved, or the handle
    that names no entity where `targetOf` found none. **`rootOf`** names an entity's tree, the first name of its path.

    The content module imports `kyoten::frame` for them (`importsOnly`).
  - **Tested:** 20 cases.
    - **In `lookup_tests.kama`, 5:**
      - reserved handles issued slot by slot from generation 0, before any row;
      - one answering gone until it is placed;
      - a placed handle locating its row while one not yet placed stays gone;
      - an issue after reserves taking the next slot;
      - reserving then placing, in any order, giving what issuing gives.
    - **In the new `handle_field_tests.kama`, 15:**
      - the wire form written, read back, and a path refused by kama's own reader;
      - the highest layer's path lifted, `head/eye` over `head`;
      - every lifted tree holding none, with the rest merged;
      - a field no layer sets lifting nothing and keeping the handle the default ctor gave it;
      - a component read whole;
      - a handle written as an object refused once, with its message;
      - an empty path refused;
      - a path found from the root and from a child, by its place in the root's tree;
      - no path naming none and refusing nothing;
      - a path naming no entity below its holder refused, naming those that are;
      - `..`, and a path below an entity with none, each refused in its own words;
      - an entity's root;
      - a field's handle picked from the tree's, and none for none.
    - **Red before the change:** kama refused the fixture's `Handle` field before its wire form. On stubs, 4 of the 5
      lookup cases failed, 5 of the 6 lift cases, the 5 cases of `targetOf` and `pick`, and `rootOf`'s. The two green on
      the stubs, reserved handles issued slot by slot and a field no layer sets, are each proved by mutation.
  - **The smoke:**
    - the engine's tests: 1,317 natively in debug, and 1,311 on wasm in debug under node;
    - the tool's: 578, on the tool as it was natively in debug;
    - none failed. `kyoten check` holds the engine's fence, tiers and platform rule.
  - **Web size,** measured at `--release`:
    - the hello cube's web code: 358,087 B, 234 B under its record;
    - fps's: 620,632 B, 264 B under its own.

    Both records are left as they are, since the tool's half moves them again.
  - **Mutations:** 30, run on a worktree, 29 caught and one shown equivalent. The lookup's own asserts caught three.
    - **In the lookup, 7:**
      - a reserved handle given a real row;
      - `locate` answering one not yet placed;
      - `place` keeping no row;
      - `issue` never placing;
      - `reserve` skipping a slot, or starting at generation 1;
      - the unplaced row naming table 0.
    - **In the wire form, 2:** the slot or the generation written under another name.
    - **In the lift, 9 caught:**
      - the lowest layer's path taken;
      - a tree that sets the field left unlifted;
      - `whole` ignored;
      - the first tree lifted when the component is not read whole;
      - a value that is not a path let through;
      - a tree lifted only when it holds a path;
      - an empty path let through;
      - the field dropped rather than set to none;
      - none written as `null`.
    - **In `targetOf`, `pick` and `rootOf`, 11:**
      - no path looked up as one;
      - a path read from the root, not its holder;
      - every entity of the tree listed as below the holder;
      - a bad path let through;
      - one entity below said as many, or none below said as many;
      - a place one past its target's;
      - none picked as the tree's first handle, or every field picked as the first;
      - an entity's root its whole path, or its root keeping its `/`.
    - **Equivalent:** every tree lifted when the component is read whole, not the first alone, since the first then
      holds none and every tree that sets the field is lifted anyway, so none is only laid over none.
    - **Removed, not counted:** a thirty-first, the old member not skipped before none is put, showed the skip was dead
      code, since kama's `OrderedMap.put` replaces a present key's value where it stands. The line is gone.
- **2026-12-13, built: step 4's tool half: a `Handle` field's path checked at build, and set by the loader as it makes
  the tree** (KYR-62's second part, the seventy-seventh session), test-first on kama 0.9.1136, whose query answers a
  field's type, path and wire key (KR-520, closing KY-83).
  - **The index learns each type's `Handle` fields** from the one `--search` per package it already makes: a field
    whose type resolves to `kyoten::frame::Handle` and that its serialization reads, its `wire.name` the key a record
    writes it under (`@field(name: "farther")`), and whether it is public. A `@skip`ped field answers no name, and is no
    record's. The cache's format is 6, so an answer cached before is asked again.
  - **The build checks each path as the loader reads it,** through the engine's own `liftPath` and `targetOf`,
    variants and content layers applied, each refusal said once:
    - a path naming no entity below its holder, naming those that are;
    - a value that is not a path, or an empty one, under the key the record writes;
    - a placement's path, read from the placed prefab, at build as well as at load;
    - a `Handle` field its serialization reads that is not public, which the loader could not set: "make it `public`,
      or `@skip` it to keep it out of records";
    - in a family holding one, a component whose field would be `targets`, which its prefab type holds.
  - **The generated code** (settled 1 and 2, question 2):
    - a family holding a `Handle` field carries `<Family>Targets` in its prefab type, `targets`, each field's target's
      place in its tree, -1 for none, as a prefab's references to its own entities travel with it in Bevy's scenes and
      Unity's prefabs. Its `of` points each at none;
    - its `prefab_` function lifts each path from the prefab's layers and finds its target, and its `lay_` function
      re-points one a placement writes;
    - a tree holding an entity of such a family reserves every handle of the tree first, in the order the tree makes
      its entities, so the handles are the ones issuing them would give. It then sets each field with `pick` before its
      row is made, so a gain hook sees it filled, and makes each row at its own reserved handle (the world's `reserve()`
      and `place_<family>`, a table's `addAs`);
    - an entity of a family placed so, made in a tree that reserves none, reserves its handle as it is made.

    A game holding no `Handle` field generates the same bytes. Each game here was generated by the tool before and
    after, from the same records: the 13 that generate, fps and the hello cube among them, are the same byte for byte,
    and the 24 refused, vr among them, refuse in the same words, the new tool asking again for the answers the old
    one cached. `Create<P>`, not built yet, fills such fields through the same tree functions when it is built
    (settled 4).
  - **Tested:** 20 cases, 19 on two new fixtures and one on `children`.
    - **`aimed`, 11, run:** a root's field naming the entity below it, read live through `Current<C>`; a child's path
      relative to the child; a field left out reading as gone; a gain hook seeing each field filled before the rows it
      names are made; a variant and a placement each re-pointing one; a component read whole holding none or its
      target; a tree whose child alone holds a field reserving first, the child's field filled before its gain hook;
      and a variant that drops that child reserving none, its root and its other child each made at a handle reserved
      as it is made, since their families are placed at reserved handles in the other tree.
    - **`misaimed`, 8, refused at build:** each refusal above in its words, and each said once, a variant's base's bad
      value and a private field two families hold among them.
    - **`children`, 1:** a game holding no `Handle` field reserves no handle, makes no row at one and lifts no path, its
      generated code holding none of them.
    - **Red before the change:** on the tool as it was, `aimed` failed 8 of its first 9 cases, its records refused, and
      `misaimed` 7 of its 8, nothing refused. The cases added since, `aimed`'s two that reserve, the two said once and
      `children`'s, are proved by mutation.
  - **The smoke, on 0.9.1136:**
    - the engine's tests: 1,317 natively in debug;
    - the tool's: 596 natively in debug, the two cases that hold the cache's format raised to 6 with it, each run
      again in its group;
    - none failed. `kyoten check` holds the engine's fence, tiers and platform rule.
  - **Web size,** measured at `--release` on 0.9.1136 and emcc 7.0.4: the hello cube's web code is 358,360 B, 39 B
    over its record, and fps's 621,236 B, 340 B over its own. Neither is this half's, which generates both games the
    same bytes, nor the bump's, the same sources measuring the same bytes on 0.9.1126. It is the engine half's
    (`acc28b5`), measured apart by adding each of its files in turn to `15082f3`'s engine, which measures each record
    to the byte:

    | Added | the hello cube | fps |
    |---|---|---|
    | the lookup | 105 B less | 285 B more |
    | `Handle`'s wire form | nothing | nothing |
    | `rootOf` | 57 B more | 412 B less |
    | the lift, `targetOf` and `pick` | 87 B more | 467 B more |

    Neither game calls `rootOf` or the lift, so what each moves, either way, is the optimizer's and brotli's layout,
    not its own size. Both records are written with that reason.
  - **Mutations:** 32, on a worktree, on `aimed`, `misaimed` and `wrongstage` alone, whose case holds the cache's
    format, and `children` once it held a case, each fixture with no `Handle` field regenerated and compared byte for
    byte. Every one is caught, 26 by a case at once and six once the cases were sharpened, as the rule asks:
    - **In the index, 6:** no field read as a `Handle`; a field's key its name, not its wire name; every field public,
      or none; another type's fields read as `Handle`s; the cache's format left at 5.
    - **In the build's checks and which trees reserve, 9:** a tree holding every entity, not those below its root; no
      family holding a `Handle` field; no family placed at reserved handles; a variant's base's bad value refused
      again, or a private field; a private field let through; a path, or a placement's, not checked; a placement's
      path read from its own name, not the placed prefab.
    - **In the generated code, 11:** the prefab type's `targets` not exported; a table's `addAs` that places nothing;
      the world's `place_<family>` written for every family; a field never set, a target not kept, a component never
      read whole; every placement re-pointing; a placement's path read from its name; a tree one handle short; every
      row made at the root's handle; an entity made by `create_`, not placed at its handle.
    - **Four changed only what a game holding no `Handle` field generates:** every tree reserving its handles, the
      world's `reserve` always written, a table's `addAs` always written and the lift's imports always written. Each
      made the same handles, so every case stayed green, and only the comparison, which is no case of the suite, saw
      them. `children` now holds its generated code to none of it (`a47f57b`), and each turns it red.
    - **One survived:** a tree that reserves none, making an entity of a family placed at reserved handles in
      another, reserving no handle for it. `aimed`'s case for it never reached that branch: it took `pole`'s tip, which
      holds the components `mast`'s eye holds, for an entity of the eye's family, but a family is an entity and its
      variants' counterparts, so the tip's was its own, placed at no reserved handle. Rebuilt (`bf384cb`), `rack`'s
      arm alone holds the field and `stripped`, a variant dropping the arm, reserves none, its root and peg of
      `rack`'s families. On it the mutation is caught: the game it generates no longer builds, since an entity of
      such a family is made only at a handle given it.
    - **One kama refused to compile,** a component that would be `targets` let through by a bare `continue`, its next
      line unreachable. Rewritten to compile, it turns `misaimed`'s case red.
  - **Next:** step 5, fps's look written at the root through a `Handle` field, played beside the granular form.
- **2026-12-13, the owner: step 5's comparison, the root form built in the granular form's place** (KYR-62's second
  part, the seventy-eighth session, asked in full in the chat; the owner: "Many unity applications for example use
  place the majority of scripts on the root. In theory the non-root approach works as well... I'm fine with option
  A"). The root form is the one item 2 of 2026-12-07 already decided to build; what was open is how fps holds two forms.
  The generated `run` places the first scene alone, so fps cannot hold both and pick one at run.
  - **(A), chosen.** The granular form is measured as it stands (fps `116838a`): its lines, its web code and a step's
    cost natively. The root form is then built in its place and played by the same cases, natively and in each
    browser, debug and release, and the two are written side by side. The granular form stays in fps's history
    (`fcd9215`), and the owner picks the form fps keeps once the numbers are in.
  - **The root form, settled for the owner to object to:** `Aim` on the player's root, its `head` a `Handle` written
    `"head"` in records, with the head's `turn`, `limit` and `pitch`; a processor in Update that holds the pitch within
    the limit, reads the head's `RelativeTransform` through `Current<RelativeTransform>`, sets its rotation from the
    pitch and sends it whole through `Send<RelativeTransform>`, which keeps the head's 1.6 m; the head drops `Head`
    and `Actions`; `walk` is unchanged. The send lands at Update's end, the step the granular write lands in, so the
    look's cases should see the same rows. Godot's voxel demo writes the look so, read at source
    (`godot-demo-projects`, `3d/voxel/player/player.gd`): the player's script turns itself and sets its `Head` child's
    pitch in one `_process`.
  - **Set aside, (B):** both forms in fps at once, which needs a scene or a content layer chosen at run, engine work
    off the FPS path.
- **2026-12-13, built: the player's look written at the root, compared with the granular form** (KYR-62's second
  part, step 5, the seventy-eighth session; fps on kama 0.9.1136), as the entry above settles it. Nothing in the engine
  or the tool changed for it: `Current<C>`, `Send<C>` and a `Handle` field served the look as built.
  - **The root form** (fps's `src/player/player.kama` and `content/fps.records.json`): `Aim`, on the player's root, holds
    the head's handle, written `"head"` in records, its `turn`, its `limit` and its `pitch`; `tilt` takes `ref Aim`, the
    player's `Actions`, `const ref Current<RelativeTransform>` and `ref Send<RelativeTransform>`, holds the pitch within
    its limit, reads the head's place, sets its rotation about X from the pitch and sends the place back whole. The head
    holds its `RelativeTransform` and `Camera` alone. The generated code reserves the player's two handles before its
    rows, so `Aim`'s field is filled as the root is made, reads the head's place after its writers, of which there are
    none, and lands the send at Update's end, as the granular form's direct write landed.
  - **The two compared,** each measured the same way, the granular form at fps `116838a`:

    | | granular | at the root |
    |---|---|---|
    | the game's lines | 58, `player.kama` 40 | 71, `player.kama` 53 |
    | its web code at `--release`, emcc 7.0.4 | 621,236 B (wasm 599,305, JS 21,931) | 625,482 B (wasm 603,537, JS 21,945) |
    | 60,000 steps natively at `--release`, no window, nothing drawn | 6,786 to 7,027 ms, median 6,870 | 6,774 to 6,917 ms, median 6,883 |
    | the frames the native cases write, debug and release | 66 | the same 66, byte for byte |

    - **Lines, 13 more,** all in `player.kama`: a line of imports, `Aim`'s handle, and `tilt`'s read, its `match` and
      its send, 11 lines where the direct write was one, the price item 2 of 2026-12-12 named. The records name `Aim`
      on the player's own line and drop the head's `Actions` and `Head` from its, each line kept.
    - **Web code, 4,246 B more,** 4,232 of it wasm: the code a `Handle` field, a live read and a send link into the
      game, which the granular form links none of: the loader's lift and its reserved handles, the reader of
      `RelativeTransform` and its send queue, settled and landed each step. Not measured apart.
    - **A step costs the same:** five runs of each, interleaved, each on its own content, differ by 0.2% at the median,
      inside either form's own spread, 2% and 4%. A first set of five 6,000-step runs, the granular form's taken an hour
      before the root form's, differed by a third, and interleaved the difference went away: the machine had slowed
      between them.
    - **The same frames:** every one of the 66 frames fps's native cases write, debug and release, is the granular
      form's byte for byte, the look's six cases among them.
  - **Tested:** fps's 48 native cases, debug and release, every one passing on both forms, and its 102 with the page
    in Edge, Firefox 160 and Chrome for Testing, debug and release, 9 a browser and mode, every one passing on the root
    form, as on the granular one at the seventy-third session. No case is new: the look's cases hold the root form as
    they held the granular one, so they are proved on it by mutation, after the push: the sign turned over, the pitch
    not kept, each bound of the clamp dropped, the send dropped, the head's place not kept, and the path left out of
    the records.
  - **The records:** fps's lines 58 to 71 and its web code 621,236 B to 625,482 B, each written with its reason.
  - **Its mutations, each caught** (the seventy-ninth session, on a worktree of fps at `c6db8a7`, fps's group alone,
    natively, debug and release, its 48 cases green first; each file restored byte for byte). Four turn the three tilt
    cases red, the mouse's two and the right stick's: the sign turned over, the pitch not kept, the send aimed at no
    entity, and the head's path left out of the records. The upper bound dropped turns "looked up hard" red, and the
    lower bound put out of reach (`0.0 - aim.limit * 100.0`) "looked down hard". The head's place not kept turns five
    red: the air's, the landing's, the crate's face and the two mouse tilts. The lower bound's first form,
    `0.0 - 100.0`, kama refused to compile, so it was not a catch; the refusal is a kama bug, KY-84.
- **2026-12-13, the owner: fps keeps the look at the root** (the seventy-eighth session, asked in full in the chat with
  the comparison above: "1 yes your rec"). The two forms play the same, draw the same frames and cost the same step, and
  the root form costs 13 lines and 4,246 B of web code. It is kept as the form peers' templates write, Godot's voxel
  demo turning its body and tilting its head from one script at the root (read at source, the comparison's entry
  above), and the habit the owner names from Unity, where most of a character's scripts sit on its root; and it keeps
  `Current<C>`, `Send<C>` and a `Handle` field running in a real game on every CI run, not in fixtures alone. The
  granular form stays open to any game, needing nothing the engine lacks. fps holds the root form since `029047b`, its
  records as the built entry gives them.

- **2026-12-13, the owner: `Sum` adds with the component's `+`** (the eightieth session, physics question 22, asked in
  full in the chat for KYR-82's pushes, the first use of `Sum` on a whole component: "22 C"). A component whose
  record states `"combine": "Sum"` is folded with its type's `+`:
  - **its own,** where the type implements kama's `Additive<This>`, as std's vectors and every number do;
  - **otherwise derived field by field** by the tool, each `@field` added with its own type's `+` by the same rule.
    A field whose type has none, a `bool`, an enum, a `Handle` or a `string`, is refused at build, naming the field.

  So a push of two vectors writes no code, and a sum that is not field by field is written once, on the type. The
  queue folds its sends in its settled order, as it does for `First`, so a sum of floats is the same on every run and
  platform; a case holds it when it is built.
  - **Peers:** Avian gathers a body's pushes field by field in its own code ("It is common to apply many individual
    forces and impulses to dynamic rigid bodies, and to clear them afterwards"); Rust's `std::iter::Sum` is a trait a
    type implements ("Trait to represent types that can be created by summing up an iterator"), and Swift's
    `AdditiveArithmetic` the same, which kama's `Additive` follows. flecs and Bevy's events declare no combine: the
    reader sums.
  - **What it leaves:** a field that should not add, a point a force acts at, is added all the same where the sum is
    derived, and a build cannot tell. Its author writes the type's `+`, or sends the parts that do add.
  - **Rejected:** (A), field by field alone, which has no place for a sum that is not; (B), the type's `+` alone,
    which makes every summed component write `operator+`, and `operator-` too, which `Additive` asks for and the fold
    never calls.
  - `Min` and `Max` on a whole component are KYR-87's, built in their turn (the owner's rule of 2026-12-14, physics.md
    § Decided, 2026-12-14, question 24).
- **2026-12-14, the owner: a send that loses `First` prints in a debug build** (the eighty-first session, asked in full
  in the chat after physics question 25, as question 26: "B (Recommended)"). The owner, of `SetVelocity`: "should we log
  when an attempt is made to apply a velocity that loses?"
  - **Counted already:** every lost send is counted each step by its reason, `LostFirst` among them, and the world
    answers the counts for tooling (2026-12-12, item 2's fourth detail), so none is silent. Unity's, Godot's and Bevy's
    last write wins with neither a count nor a word.
  - **Also printed, in a debug build alone:** the first send of each component to lose `First` in a run prints one line
    naming its target and both senders ("`SetVelocity` sent to `crate` by `jumpPad` lost to `cannon`"), as the glTF
    loader prints each notice once (rendering.md § Decided, 2026-12-14). A release build prints nothing, and the counts
    stay.
  - **Only a loss prints:** a send whose target is gone, unloaded or holding no C is ordinary play, a bullet whose target
    died this phase, and stays silent.
  - **How kama marks a line for a debug build alone** is probed when it is built; if kama has no such mark, the owner is
    asked before that piece is built.
  - **Rejected:** (A), the count alone, which a developer sees only through tooling.
- **2026-12-14, built: `Sum` on a whole component, and the debug build's line for a lost `First`** (KYR-82's second
  part, the eighty-first session, `4d3016a` and `167f487`), test-first on kama 0.9.1152, as the two entries above
  decided. Its first use is physics' `Push` (physics.md § Decided, 2026-12-14, its built entry).
  1. **The engine** (`4d3016a`), in `kyoten::world`:
     - **`Adder<C>`**, a contract a value implements with `add(a:, b:)`. `SendQueue<C>.settleSum(by:)` folds each
       target's sends by it, in the order `First` settles them: target, then sender's handle, then add order. So a sum
       of floats is the same whatever order the rows ran in.
     - **`settle()`, `First`'s, keeps the run's first lost send**, its target and both senders, as a `LostSend`. It is
       never overwritten, and `takeFirstLost()` takes it once.
     - **`lostLine(component:, lost:)` words it in a debug build** and words nothing in a release build, so a release
       build carries none of its text:

       > kyoten: a send of `live::kin::Bell` to entity 0 from entity 1 lost to its own earlier one: of one sender's
       > sends to one entity in one phase, its first lands (`First`), and each other is dropped. Printed once a run, in
       > a debug build; the world counts every lost send by step

       A send lost to another sender's is worded "… from entity 3 lost to one from entity 1: of the sends to one entity
       in one phase, the lowest sender's lands (`First`), …".
     - **`kyoten::platform::sayInDebug(line:)`** prints a line in a debug build alone, by kama's `@compileFor(DEBUG)`
       and `@compileFor(RELEASE)` on two bodies of one function. `kyoten::world` may not print, so the generated world
       calls it.
  2. **The tool** (`167f487`):
     - **`Sum` is no longer refused.** `Min` and `Max` are, naming KYR-87.
     - **A summed C has its own `+`** where the index's `implements` names `Additive<C>`, inherited contracts included,
       so `Arithmetic<This>` counts.
     - **Otherwise its `+` is derived field by field,** and each field is checked at build, the refusal naming the
       field and the fix, "give `Mixed` its own `+`, implementing `Additive<Mixed>`, which says what a sum does with
       each field":
       - a number primitive adds;
       - a type of the game's or a dependency's adds where it implements `Additive` of itself;
       - a type of kama's own library, `std::math::F32Vec3`, adds where kama says so. The tool asks once, only when a
         sum needs it: `kama query <the package's kama.json> <a file of the component's module> --deps --search
         <name>… --json`. `--deps` is needed because `--search` answers for one package alone without it. The answer
         is kept for the kama that answered, in the game's `out/kyoten/library.json`;
       - a `bool`, an enum, a `Handle`, a `string` and a type of the library's without `Additive` are refused as having
         no `+`;
       - a `@skip` field is refused, since a sum cannot tell whether to keep it, take the send's or add them;
       - a field that is not public is refused, since the sum is written outside its type;
       - **a generic field is refused, a stopgap, named:** "a generic type, whose `+` a sum field by field does not read
         yet". kama answers a generic's `implements` with the bounds each holds under (`"when"`), which the index does
         not read yet. Reading them is KYR-87's, with `Min` and `Max`. A std generic is never a component's field
         today: neither `Fixed` nor `Duration` serializes.
     - **The index keeps every field of a component:** its type's path, whether it is public, and whether it is
       `@skip`ped, from kama's KR-520 answer. Its cache's format is 7, so every game asks again once.
     - **The generated world,** for each summed C:
       - declares `Sum_<C>` implementing `Adder<C>`: `a + b` by C's own `+`, or `C sum = a; sum.f = a.f + b.f; …`
         field by field;
       - its `land_<C>` settles the queue by it and adds each target's sum onto its C, stamped as a writer's write is.
     - **For each C landed by `First`,** after settling, the generated world takes the queue's first lost send and
       prints `lostLine`'s words through `sayInDebug`, naming C by its full path.
  - **Settled at the step, for the owner to object to:**
    - **The line names each entity by its handle,** "entity 3", with its generation past the first, since the world
      keeps no entity's name. The decided example named `crate` and `jumpPad`. A debug build's names for entities, the
      prefab's path each was made from kept by the generated loader, is KYR-88's row, and the line names them then.
    - **kama's library is asked from the component's own module, with `--deps`,** not from kama's own
      `lib/kama.json` as the plan had it. The module imports the type, so the answer is the one that module compiles
      against.
    - **A field that is not public is refused,** where the decision named the field types alone, since the generated
      `Sum_<C>` cannot reach it. A C with its own `+` keeps its fields private, as `Coins` does.
  - **Tested:**
    - **The engine's send cases**, eleven new:
      - a lone send landing as sent;
      - three senders summed, none lost;
      - the same sum in any order of rows, float32's `1e8`, `1` and `-1e8` adding to 0 in senders' order;
      - each target its own sum, a send to no entity last;
      - one sender's adds all added;
      - a lost send kept once, never overwritten, and taken once;
      - the line's words, a sender's own earlier send, and a generation past the first;
      - a release build words nothing.

      The engine has 1,339 cases.
    - **The `live` fixture** (`requires:live`, now 18 cases): `stoke`, once a step, as no entity, sends mast
      `-1e8` joules of `Heat`. Then `warm` runs from ark, whose row runs first, and from mast's eye. Each sends `Heat`,
      summed field by field (`float32`, `int32` and `F32Vec3`), and two `Load`s by its own `+`, which counts its
      additions. The cases hold that:
      - the heat adds to 0 joules, from 3 sources, flowing (1, 2, 3) m: in senders' order, where its rows' order would
        give 1;
      - the load is 100 g by 4 additions, three in the fold and one onto mast's;
      - each lands onto what the step before left, 200 g by 8 at step 2;
      - a debug run prints the bell's lost send once, naming `live::kin::Bell`, entity 0 and its own earlier one;
      - a release run prints no such line, and lands the same values.

      Before the change, 16 of the 18 were red, the fixture refused as `Sum` not built.
    - **The `processors` fixture** (`refusal:processors`, now 84 cases):
      - `Push` and `Coins`, its own `+` over a private field, are refused for nothing;
      - `Mixed` is refused by field: `lit` a `bool`, `shade` an enum, `who` a `Handle`, `turn` an `F32Quat`, which kama
        says has no `+`, `cache` `@skip`, and `hidden` not public. Its `fine`, an `int32`, is not refused;
      - `Hoped`'s `Optional<int32>` is refused as generic;
      - `Low`'s `Min` and `High`'s `Max` are refused, naming KYR-87.

      Before the change, 11 of the 84 were red. "Refuses no field that a sum can add" was green before, and is proved
      by mutation.
    - **The `physical` fixture's pushes** are physics.md's.
  - **The smoke:** natively in debug, none failed:
    - the engine's 1,339 cases and physics_jolt's 32;
    - the tool's thirteen groups, 631 cases. Two cases that pin the tool's cache format, in `spin` and `staged`, move
      to format 7, the second now holding a type's fields among its keys.

    `kyoten check` holds the engine's fence. CI runs the browser and release legs.
  - **Mutations,** on a worktree of `b9c524f` after the push, each on the fixture of the case it proves: 27 of 27
    caught, one after its case was sharpened. Physics' 13 are physics.md's.
    - **The send queue's nine,** in the engine's cases: the sum unsorted, or keeping the first or the last send; the
      lost send overwritten, naming the kept sender, taken twice, or its own earlier send left unsaid; a generation
      dropped; and a release build wording a line.
    - **The debug line printing nothing,** in the `live` fixture.
    - **The tool's eleven.** In the `processors` fixture: a number read as having no `+`; a `@skip`ped field or a
      private one not refused; a generic one's words; a type's own `+` ignored; the game's own type or a library type
      not checked; `Min` let through; and `@skip` never read. In the `live` fixture: kama's answer about its library
      learned as having no `+`, and a kept answer never read.
    - **The generated code's six,** in the `live` fixture: a field taking the send in place of the sum, a type's own
      `+` made field by field, a sum settled by `First`, a sum replacing its target, the lost send never taken, and
      the line naming another component.

    The answer learned with no `+` first survived. The fixture kept kama's answer in `out/kyoten/library.json` from the
    baseline's run, for the same kama, so the tool never asked again, and nothing showed it: the tool prints no line
    for its library as it does for a dependency's components. The `live` group now erases the kept answer first, so
    each run asks. It holds the answer kept, `F32Vec3` with a `+`, and a kept answer read: one kept as having no `+`
    refuses `Heat`'s `flow`, and once it is erased kama is asked again and `Heat` summed. 21 cases, 3 more. The
    mutation turned 18 of them red, and the kept answer never read, written with them, turns its case red.
- **2026-12-16, the owner: a send and its read are named for the values they carry, and a component may name a value
  hook** (the eighty-sixth session, physics questions 33 and 34, each (A), asked in full in the chat as physics' layers
  were laid out; physics.md § Decided, 2026-12-16, holds the questions, the owner's words and the peers). For what this
  doc decided:
  - **`Send<C>` is `SendValue<C>`, `Current<C>` is `CurrentValue<C>`,** and the decided `Previous<C>` is
    `PreviousValue<C>`: a processor reaches another entity only through a whole value of one of its components, read
    or sent. A send is "delivered" at the end of its phase, the word "landed" in the entries above.
  - **A component's hooks are `onAdd` and `onRemove`,** in place of `onGain` and `onLose`, and the decided structural
    commands `Gain<C>` and `Lose<C>` are `Add<C>` and `Remove<C>`.
  - **A third hook, `onValueReceived`,** a function of the component's module, runs for each entity a send of the
    component reached, right after the delivery writes the settled value, so a module that keeps a copy outside its
    components, as physics keeps a body's layers in Jolt, is told of the one entity that changed. A processor taking
    `ref C` of such a component is refused at build, naming `SendValue<C>`, so the value changes only by a send once
    its row is made.
  - **Built** (the eighty-sixth session, `7bc4656` and `095677d`, `live`'s cases sharpened in `62cb68d`): the
    renames, every fixture and game generating as before, and the value hook, checked at build and called from the
    generated delivery; physics.md § Decided, 2026-12-16, its built entry, holds the cases and the mutations.
- **2026-12-19, the owner: step 13's question 1, (A) with (C): a model is a file a record places, never a prefab, and
  its parts become that entity's children** (the eighty-ninth session, asked in full in the chat over three rounds;
  questions 2 to 5 are in [physics.md](physics.md), [content-delivery-tool.md](content-delivery-tool.md) and
  [rendering.md](rendering.md) § Decided, 2026-12-19). This amends question 8 part b (2026-11-07), which flattened a
  glTF level's node tree at load until KYR-62. KYR-62 is done, and a model's nodes are kept.
  - **The owner's question back,** on the first framing, a model as a prefab of its own: "A prefab is typically more
    than just a 3d model isn't it? it typically is an engine file format that is an abstraction right?" Then, on the
    second framing: "1 sounds good so far".
  1. **A model is a 3D file, a glTF or a GLB, and never a prefab.** A prefab is kyoten's own: records of components,
     which may place models, other prefabs, or both. `from` still means a prefab.
  2. **A record places a model with `"model": "<path>"`,** on a prefab, a child or a placement, the path inside the
     content folder (question 3). The file's nodes become that entity's children. Each is an entity named by its
     node's name under its path (`house/door`), placed relative to its parent as the file places it
     (`RelativeTransform`), and a node with a mesh is drawn with its `Mesh` and `Material`.
  3. **A part is laid over by its name, as a child is:** beside `model`, the record's `children` adds components to a
     part (a `Body`, a game's `Door`), changes its place, or drops it with `null`.
  4. **One prefab places several models and prefabs:** a level is a prefab whose children place its platforms, its
     buildings and its props, each a model or a prefab. The owner asked: "the level can be composed of multiple
     platforms, terrain, etc. I assume A supports that?" Yes. A heightmap terrain is the world store's (question 9;
     [physics.md](physics.md) § Decided, 2026-12-19).
  5. **A part that a record names and the file no longer holds is refused at build,** naming the record, the part and
     the parts the file holds, since a re-export can rename or remove a part. The peers load without the edit: Godot
     warns at load that a node vanished (`scene/resources/packed_scene.cpp`), and the others keep the edit, orphaned,
     or drop it without a word.
  6. **(C) beside it: a record may place one mesh out of a model,** `"Mesh": { "model": "models/kit.glb", "mesh":
     "crate" }`, a kit of parts in one file, which is Unreal's everyday case. `Mesh`'s form is in
     [rendering.md](rendering.md) § Decided, 2026-12-19.
  - **The peers, each read for this question:**

    | Peer | A model in a level | An edit to one of its parts |
    |---|---|---|
    | Unity | a Model Prefab, read-only ("You can't edit Model Prefabs"), nested in a prefab or made a variant of | an override on the instance, or a variant's |
    | Godot | an imported scene, instanced, its parts opened by Editable Children | an override in the instancing scene, by the node's path |
    | PlayCanvas | a template made from the model | an override on the template's instance |
    | Unreal | a `StaticMeshComponent` naming one mesh, the file split into meshes on import | a component of the actor, not a part of the file |
    | Bevy | a scene spawned at run time from the file | code that finds a part after the spawn |

  - **Rejected:** (B) a model as a prefab of its own, the first framing, which the owner questioned; flattening a model
    into world places, question 8 part b's stopgap, which loses the parts a processor moves; and a part-name
    convention, since one way says a thing.
  - **Its own questions come when its part is laid out:** a node with no name, two siblings of one name, a file's
    cameras and lights, and a scene other than the file's default.
  - **Built in KYR-10's part 4,** on the node tree `@kama/graphics`' loader gives ([rendering.md](rendering.md)
    § Decided, 2026-12-19).
- **2026-12-28, the owner: questions 53 and 54, a model's parts with no usable name, and a file's lights, cameras and
  scenes** (the 106th session, laying out KYR-10's part 4, asked in full in the chat with question 55, which is
  [physics.md](physics.md)'s). To 53: "I think that is a good default to be strict... I feel like we MAY want an opt-in
  to number them?" To 54: "sounds good so far".
  1. **Question 53, (A): every part of a model is placed and drawn, and a record naming one it cannot tell apart is
     refused at build,** listing the names the file holds. A part cannot be told apart when its node has no name, shares
     its name with a sibling, or has a `/` in it, a path's separator. It is question 35's rule for a mesh
     (content-delivery-tool.md § Decided, 2026-12-22). The opt-in to number them is question 56, below.
  2. **Question 54: the file's own lights, cameras and scenes.**
     - **A light** becomes kyoten's `Light`. The engine draws a directional one alone today; a point or a spot light is
       reported as not drawn until `@kama/graphics` has them (its GFX-4).
     - **A camera's node is placed, and is no active `Camera`,** since kyoten refuses two cameras claiming one view and a
       camera left in a prop could keep a game from starting. A record that adds `"Camera": {}` to that part makes it
       one, starting from the file's lens.
     - **The scene** is the file's default, else its first. `"scene": "<name>"` beside `"model"` names another.
  - **The peers,** read at source:

    | Peer | No name | Two of one name | Lights | Cameras | The scene |
    |---|---|---|---|---|---|
    | three.js | empty | numbered across the file, `door_1` | on | in the scene, drawing when chosen | the default, else the first |
    | Godot | the type's name, `Node` | made unique across the file | on | made | the default, else the first, with a warning |
    | Bevy | `GltfNode12`, by index | both kept | on | the first one active | not checked |
    | PlayCanvas | `node_12`, by index | not checked | made disabled | made disabled | not checked |
    | glTFast (Unity) | the mesh's name, else `Node-12` | numbered among siblings, `door_0` | on | made disabled | the default |

  - **How each refers to a part of a repeated name,** read on 2026-12-28 for question 56. glTF: names "are not guaranteed
    to be unique" (its spec, § 3.3).
    - glTFast keeps the file's names by default (`NameImportMethod.Original`) and numbers siblings as an option on the
      whole import (`OriginalUnique`), which it turns on by itself for a file with an animation.
    - Bevy's `named_nodes` holds one node a name, so the last of a name replaces the others with nothing said.
    - Unity, saving over a prefab, matches its parts by name, and with a repeated one "you cannot predict which will be
      matched... you must ensure all GameObjects within the Prefab have unique names" (`PrefabUtility.SaveAsPrefabAsset`).
    - Blender never writes two objects of one name ("there cannot be two local objects named the same in a blendfile"),
      so such a file comes from another tool or a converter.
  - **Rejected:** names made up for every such part by default, as most peers do. The numbers follow the file's order,
    so a re-export can move them, and an edit then falls on another part with nothing said.
- **2026-12-28, the owner: question 56, (A), one part of a repeated name written by its number** (the 106th session,
  asked twice in the chat, the second time with each way's pros and cons and its peers). The owner: "yes add door#2
  numbering". It is the opt-in question 53 left open, and is built with KYR-10's part 4.
  1. **`"door#2"` is the second part named `door` among its siblings,** in the file's order, counted from 1. A part with
     no usable name, none at all or one holding a `/`, is `"#2"`, the second of those among its siblings. A number may
     stand anywhere in a path: `house#2/door`.
  2. **Unique names in the file stay the way to do it,** and the number is for a file its author cannot change. A plain
     `door` that could be any of three is still refused, and the refusal lists each part as a record would write it, so
     the number is copied and never counted by hand.
  3. **The same form names one mesh out of a model:** `"mesh": "crate#2"`, and `"#2"` for a mesh with no name, which
     question 35 refuses today. Built with it.
  - **Settled with it, for the owner to object to,** each refused at build, since each says the file is not the one the
    number was written for:
    - a number past the last of its name;
    - a number on a name only one part has, which is written plain;
    - `door#2` where a part's own name is `door#2` and three are named `door` too, which could mean either.
  - **What it cannot see:** a re-export holding as many parts of the name in another order. The number then means
    another part, with nothing said. Only the parts a record numbers carry that risk.
  - **Rejected:** (B) `"numberParts": true` beside `"model"`, as glTFast's `OriginalUnique` numbers a whole import: every
    numbered name carries the risk, and the strict check is off for the whole model; and no way to name one, which
    leaves a file its author cannot change with parts no record reaches.
- **2026-12-28, the owner: question 57, (A), a child a record adds to something says it is new** (the 107th session,
  asked in full in the chat). The owner: "mark new children everywhere as recommended... I assume that is the production
  answer?" It is built with KYR-10's part 4.
  - **What it settles:** beside `model`, `children` names the file's parts, and a name the file does not hold is refused
    (2026-12-19, item 5), so a lamp added to a house could not be told from a part a re-export took away. A prefab
    holding the house and the lamp side by side is no answer for a door's handle, which must be the door's child to swing
    with it. And a variant had the opposite gap: `haed` written for `head` made a second child, nearly empty, with
    nothing said (2026-12-10, built).
  1. **A new child holds `"new": true`:**

     ```json
     "house": { "model": "models/house.glb",
                "children": {
                  "door": { "Door": { "opens": 90 }, "children": { "handle": { "new": true, "from": "handle" } } },
                  "lamp": { "new": true, "from": "lamp" } } }
     ```
  2. **It holds wherever a record builds on something:** a model's file, the prefab it starts `from`, a nested prefab's
     own children, and a lower content layer's record. Where nothing is underneath, as in a prefab of its own, each child
     is new and none is marked.
  3. **Both mistakes are refused at build,** and by the loader as a content layer is read: a child with no mark that is
     not there, naming those that are and saying to write `"new": true` for one of its own; and a marked one whose name
     is taken, as when a re-export brings a `lamp`, naming where.
  - **What it changes in what is built:** a variant's or a higher layer's own child is written with the mark. No record
    in kyoten or its two games has one, of the 45 children they write, and one case of the engine's does. *(Two do, as
    built below: the second is a child a variant dropped that a higher layer writes again.)*
  - **Settled with it, for the owner to object to:** a mark where nothing is underneath is refused, as a number on a name
    only one part has is (question 56), since it says something is there; and `true` is its only value.
  - **What it cannot see:** a name mistyped in a child that is marked.
  - **The peers,** read on 2026-12-28:

    | Peer | How an added child differs from an edit | A name taken, or gone |
    |---|---|---|
    | Godot | on the node: one with a `type` or an `instance` is new, one with neither edits what is there (`resource_format_text.cpp:222-226`) | taken: the editor warns and renames one; gone: a warning at load, in a debug build (`packed_scene.cpp:592-613`, `:381-384`) |
    | USD | on the prim: `def` makes one, `over` edits | an `over` with nothing under it is passed over, silently |
    | Unity | a list of its own, `m_AddedGameObjects` | not checked |
    | PlayCanvas | an override of its own kind, "New Entity" | not checked |
    | Unreal | a component attached to the mesh, at a socket by name (its sockets page alone) | not checked |
    | Bevy | code finds the part once the model has spawned (its glTF example alone) | the code's own |

  - **Rejected:** (B) a list of its own, `"added"`, which puts a thing's children in two places at every level; and (C)
    the bigger prefab alone, under which nothing hangs from a part that moves.
  - **Built** (the 108th session, `d446dd7`, the engine's half, and `5b0899e`, the tool's), for prefabs and content
    layers; a model's parts come with part 4's own reading. `Content.checkChildren` is a pass of its own once every
    record is read, since a base may be read after its variant: `readContent`'s end, and the tool's as it reads the same
    records, so a build and a load refuse in the same words. Each refusal names what is there and where it is from:

    ```
    child `actor/haed` is not there to lay over: `actor` has `hand` and `head` from prefab `player`, so write one of
    those, or `"new": true` on it for a child of its own
    ```
  - **Settled as it was built, for the owner to object to:**
    - **a new child starts from nothing but its own `from`.** A child a variant drops and a higher layer writes again is
      new, so it no longer starts from the base's child of that name, as it did;
    - **a `null` that drops no child is refused too,** `"hadn": null` for `hand`, which left the hand there with nothing
      said, as a model's part the file no longer holds is (2026-12-19, item 5);
    - **each layer's children are held to what its author had underneath,** so a mod that gives a game's prefab a `from`
      refuses none of the children the game wrote before it had one;
    - **one mistake is named once:** nothing below a refused child is refused for it, nor over a `from` naming no
      prefab.
  - **Its mutations,** 33 of them, found one fault: over three layers a refusal named the lowest, the engine's file for a
    child the game's holds. It names the file each child there is in now. 31 are caught; one showed a line that
    did nothing but hide a second mistake, and it is dropped; and one changes a refusal's wording only where every child
    below was refused already.
- **2026-12-28, the owner: question 58, a table is as large as what the records place** (the 109th session, asked in
  the chat and explained twice, then the session's plan approved with it). The owner: "is option 2 an add on to option
  1? if we go with option 1 we still will get to option 2 just later?" Yes to both: the count comes now, and a budget
  record's own number later, on top of it.
  - **The problem:** question 7's default (2026-11-08) gives each table one chunk, at most 128 rows and fewer where a
    row is large, and refuses a zone that places more, naming a budget record to add. A model placed whole makes a row a
    node, so an ordinary building would be refused until its author wrote a number the build already knows.
  1. **The build counts the rows each table is given at load** and reserves the chunks they need, at least one. Nothing
     is written by hand, and a record added or taken out moves the count with it.
  2. **What question 6 decided stands:** the memory is reserved up front, the ceiling is known at build, so the footprint
     can be computed, and a table that is full refuses.
  3. **What a game makes while it runs is the budget record's,** its `max`, built with `Create<P>` (KYR-7) and counted on
     top of what the records place. Nothing can be made while a game runs today, so nothing needs it yet.
  - **The peers grow a table as it fills, with no ceiling:** Unity's `EntityManager` makes a new chunk when the existing
    ones are full (its manual), Bevy reserves more of each column (`bevy_ecs`' `storage/table/mod.rs`), and flecs grows a
    table's data (`flecs_table_grow_data`, `table.c`). Unreal's MassEntity page does not say. kyoten keeps its ceiling,
    question 6's reason: a spawn that succeeds on one machine and fails on another breaks a match.
  - **Rejected:** the budget record alone, now, a number a person keeps in step with a file an artist re-exports.
- **Built, a model placed whole** (the 109th session; KYR-10's part 4, its first step): questions 1 (2026-12-19), 53, 54's
  scenes, 56, 57 and 58 (2026-12-28), for a prefab, a child and a placement. A file's lights and cameras are the entry
  below, and its collision, `collide`, is [physics.md](physics.md)'s built entry of 2026-12-29.
  - **How it goes.** The build reads each placed model with no GPU and keeps its parts in the model's asset manifest entry,
    so the loader makes every entity before the file itself is in. `Content.placeModels` holds what the records say to
    those parts, for the build and the loader alike, so the two refuse in the same words.
    - **A part a record names is an entity of its own,** with a family by its path, `house/door`, starting from what the
      file gives it: its `RelativeTransform`, and its `Mesh` where it draws.
    - **Every other part is a row of one of two families,** `placedModel/drawnPart` and `placedModel/part`, four since
      a file's lights, made by one function over a list of them. A file of thousands of parts is four tables at most, and
      no code of its own.
    - **The world places those parents first by depth:** a chunk of theirs holds parts of one depth, and nothing is walked
      while nothing above them moved.
  - **Settled as it was built, for the owner to object to:**
    - **The parts are in the asset manifest,** every scene's, and only for a model a record places whole.
    - **`model` and `scene` are read as one:** the last layer that writes `model` writes both, and a `scene` alone is laid
      over the model it inherits. A `model` that is no string, is empty or is `null` is refused.
    - **A part a record names may itself hold `from` or `model`,** and two children of one name under an entity, one the
      file's and one the prefab's, are refused.
    - **A variant naming another file** has its base's edits and drops held to that file, and a part it lacks is refused.
    - **A placement writes `model` in place of `prefab`,** and no `children`: laying over a part is a prefab's. It is made
      from a prefab of the engine's named `placedModel`, a name no game's prefab may take, and its values may set its
      `WorldTransform` alone.
    - **A root placing a model has a `WorldTransform` with none written.** A child under an entity with a transform names
      its kind, as one with a `Mesh` does, since both fit there.
    - **The parts records name are made first, by name, then the others in the file's order.**
    - **A `Handle` reaches a part once a record names it,** since the others have no name in the game's code.
    - **A name ambiguous or unwritable is refused with the names as a record would write them,** 40 of them at most.
    - **A mod is held to the tables this build made:** one placing a model where the build placed none is refused at load,
      and so is a file whose named part draws where the build's did not, or the other way.
    - **A file refused stops the generation there,** since what hangs under it is not known.
    - **A variant drops, with `null`, a part its base names that its own file lacks** (the 110th session). Nothing let it
      before, short of changing the base. A part the base itself *drops* is still held to the variant's file.
  - **What a game that places none carries** (the 110th session, `e7b2949`): `Content` holds what the files gave behind
    two contracts, `PartNames` and `PartsGiven`, that `placeModels` alone makes, so the hello cube's web code is 5,664 B
    less and fps's 2,708 B. What stays is the manifest's list of parts, a placement's `model`, and, where a game names a
    mesh, the names' reader.
  - **Its mutations** (the 110th session): of the engine's 72, 49 were caught, one changes nothing but
    its own time (a model two placements name listed again, to the same list), one kama refused, and 21 were not caught. Six
    of those 21 are held by `part_names_tests`, which the run had left out, and each of the others has a case since; writing
    them found three faults, mended in `e7b2949` (FIRST-SLICE, the 110th session). **Run again by the 111th
    session, the 21 and `e7b2949`'s nine are each caught,** two of them by a case sharpened for it: a control character in a
    part's name, and a child a lower layer dropped. **The tool's 12 are each caught too** (the 111th session), nine at
    first and three by cases added since: two for parts three deep that move with their entity, and one for a tree taken
    back out when a part of it is refused.
- **Built, a placed model's lights and cameras** (the 110th session; KYR-10's part 4, its second step): question 54
  (2026-12-28), on `@kama/graphics`' GFX-26.
  - **A directional light in the file is its part's `Light`,** in its colour and its lux, shining along the part's own −Z as
    both glTF's and kyoten's do. A record lays over it as over any component, or drops it with `null`.
  - **A camera's part is only placed.** `"Camera": {}` on it makes it a view, which starts from the file's lens: its field of
    view, turned to degrees, and its planes.
  - **The parts no record names share four families,** by whether each draws and whether it shines, each made only where the
    build has such a part: `placedModel/part`, `drawnPart`, `lightPart` and `drawnLightPart`.
  - **Settled as it was built, for the owner to object to:**
    - **A colour is kept in sRGB in the manifest,** as a record writes one, where the 109th session's layout said linear: the
      loader then lays it with nothing to convert.
    - **A lens with no far plane sees 1,000 m,** as kyoten's own camera does, and ten times its near plane where that is
      past it.
    - **A file's width over height is not taken:** a view fills what it is drawn in.
    - **An orthographic camera's part made a view is refused,** by the build and the loader, naming `@kama/graphics`' GFX-7;
      placed alone it is a part like any other. A prefab's variants do not repeat the refusal.
    - **A file whose light the build did not know is refused at load,** as one whose mesh it did not is, and so is a part of
      a kind the build made none of.
    - **A point or a spot light is no light here,** and the loader's reading says so at each start, until GFX-4.
  - **The manifest's format is 5,** and the tool's hash cache's.
  - **Held by** the engine's cases, and natively by `meshed`'s `dusk`, a scene lit by its own green sun and seen by its
    own camera alone, and `dark`, the same with the sun's light dropped. No page draws either yet.
  - **Its mutations:** the engine's half's 41 are each caught, 36 at first and five once a case was sharpened (the 111th
    session). The tool's 8 are each caught too, seven at first and one by a case added since: a hash cache of the format
    before, which the tool must not trust.
- **2026-12-31, the owner: question 68, (A), creating and destroying entities is built right after fps's first weapon,**
  before slice B (the 113th session, asked in full in the chat with physics questions 65 and 66 and examples' 67: "All as
  recommended").
  - **What it is:** `Create<P>` and `Destroy`, decided on 2026-11-07 (question 8) and refused by the tool as not built yet
    since. No row held them on their own, so they are **KYR-105** now, split from KYR-7, which keeps `Add<C>`, `Remove<C>` and
    the side stores.
  - **Why then:** bullet marks, sparks, projectiles and enemies that die all stand on them, and slice B measures replay and
    the world hash, which a world whose entities come and go tests harder. What it costs is that slice B starts later.
  - **Rejected:** (B), before the weapon, which puts off having something to play; and (C), after slice B.
- **2027-01-01, the owner: questions 69 to 73, how entities are created and destroyed while a game runs** (KYR-105; the 114th
  session, asked in full in the chat). The owner: "I assume your recs are the production grade solutions? if so all as
  recommended", so each is its (A), and none is a stopgap. None is built yet. This adds to 2026-11-07's queues (question 8):
  processors run on many threads, so a create or a destroy is queued and applied as its phase ends.
  1. **69: `add` answers the new entity's handle at once, the same on every machine.** `l.flying = missiles.add(prefab: m);`, for a
     launcher that must know its own missile.
     - **How:** each block of rows draws handles from its own share of the numbers, dealt before its processor runs, so which
       thread ran first changes nothing. **A probe proves this before anything is built on it,** serial against parallel; if
       it does not hold, the question comes back to the owner.
     - **The handle answers `Gone` until the phase ends,** as a reserved one does (2026-12-13, question 2), and for good where
       the table was full. Refusals are counted by step, and a debug build prints one line a run, naming the budget to raise.
     - **Rejected:** an `add` that answers nothing, with which no launcher finds its missile. One shared counter, as Bevy and
       flecs have, numbers entities by which thread came first, and randomness is keyed by handle and ties break by it.
  2. **70: a prefab may state its own budget, and a scene's layer lays over it.** `"bulletMark": { "budget": { "max": 64,
     "whenFull": "EvictOldest" } }`, in `BudgetRecord`'s fields, which a layer's `budgets` already has.
     - **With none written, a prefab some processor creates gets one chunk past what the records place:** up to 128 entities,
       fewer where a row is large, so a first spawner works with nothing written. `whenFull` stays `Refuse` by default.
     - **Why the prefab:** how many of a thing there may be is mostly a fact of the thing, said once, as its layer is
       (2026-11-07). **Rejected:** the scene alone, with the build refusing a prefab that has none: every scene repeats it.
  3. **71: the engine ends an entity after a time, by a component,** `"Lifetime": { "seconds": 20 }`.
     - It counts the simulation's steps, so it stops while the game is paused and replays exactly. A game that names it
       nowhere carries none of it. **Rejected:** each game's own processor, the same few lines in nearly every one.
  4. **72: one is created as another's child through a queue of its own,** `ref CreateChild<BulletMarkPrefab> marks` and
     `marks.add(prefab: m, parent: hit.collider, at: place);`, for a mark on a crate that is then pushed.
     - **The place is the world's,** as a ray's hit gives it, and the engine works out where that is on the parent.
     - **The prefab's record says it is made to be attached,** so the build refuses the queue that does not fit it.
     - **A parent destroyed in the same phase** leaves its child not made, its handle `Gone`, and counted.
     - **Rejected:** one queue with an optional parent, where a parent forgotten shows only in play.
  5. **73: as a phase ends, destroys apply first, then creates, then sent values.**
     - A row freed is there for the new entity of a full table; a value sent to an entity destroyed in the phase is dropped
       and counted as `Gone`, as one to an entity already gone is; and one sent to an entity created in it arrives.
     - **Rejected:** the order the processors asked in, which makes the result hang on how they are ordered; and sent values
       first, whose last hit on a dying entity does nothing unless a hook reads it.
  - **Peers, read at source or in their manuals** (2027-01-01):
    - **Bevy 0.16.1** (`bevy_ecs`' `commands/mod.rs`, `entity/mod.rs`): `spawn` reserves the entity at once, from a counter
      every thread shares. `despawn` takes its children too, and warns where the entity is gone already.
    - **flecs 4.0.5** (`docs/Manual.md` § Deferred operations): a new entity's id is answered at once, from the world's one
      counter. A change to an entity deleted meanwhile is ignored, and a child made for a deleted parent is deleted.
    - **Unity:** Entities 1.4's command buffer answers a stand-in, replaced by the real entity at playback, with "no way to
      determine" the real one after; its commands play back by a sort key, whatever the threads did. `Object.Destroy(obj, t)`
      ends one after a time, by the game's own time scale; `Instantiate` takes a place in the world and a parent.
    - **Godot 4.4:** `queue_free` deletes a node and its children as the frame ends; a `SceneTreeTimer` gives the time.
    - **Unreal:** Mass reserves handles in batches (`BatchReserveEntities`) and applies its command buffer as a processing
      batch ends. An actor's life span is *(from memory, not checked)*.
- **2027-01-01, the owner: question 74, when the files of an entity created while a game runs load** (KYR-105; the 115th session,
  asked in full in the chat, then asked again corrected once the owner had asked "Is your rec the production grade answer? what do
  other engines do?"). The owner: "yes, build it that way as recommended." Not built yet: until it is, the build refuses a processor
  that creates a prefab naming a model, a file or a sound.
  1. **By default they load with the layer the entity will be created in,** its prefab's `layer`, else its creator's (2026-11-07),
     and only in a scene that can create it, which the build works out from what the scene places and what its processors create.
     With one scene and one layer, as today, that is before the first step, which waits for them as it does for the start's.
  2. **`"appears": "Entity"` on the prefab: the game does not wait for them.** They are asked for at the same time, and the first
     step runs without them. The key is there already, for what the records place (content-delivery-tool.md § Decided, 2026-12-19,
     question 14).
  3. **`"load": "WhenCreated"` on the prefab: nothing is asked for until one is first created,** for a game of hundreds of items or
     skins of which a run uses few. `load` is a new key, `WithLayer` (the default) or `WhenCreated`.
  - **It follows from what is decided:** one created before its files are in is not in the world until it appears (question 28), so its
    handle answers `Gone` until then; the step a simulated one appears on is recorded, so a replay matches (question 14); and a file
    refused after the first step fails its entity and the run goes on (question 31).
  - **Loading ahead is a layer switched to `Loaded`** (question 13), KYR-61's. **When a loaded file's memory is freed is not decided:**
    it is KYR-61's too, since a long run with `WhenCreated` otherwise only grows.
  - **Rejected:** every file at the game's start whatever the scene, as first recommended, which would load a game's last boss before its
    first level; each file always when first created, where the first bullet mark of every game is late; and no `WhenCreated`, a layer
    for each such thing instead, since layers are declared at design time and a catalogue of items is not one layer each.
  - **Peers** (their own pages, read 2027-01-01):

    | Peer | By default | When asked |
    |---|---|---|
    | Unity (its blog, "Saving memory with Addressables") | direct references: "When the scene is loaded, all objects in the scene are also loaded into memory along with their dependencies" | an asset reference, loaded by code |
    | Unreal (Asynchronous Asset Loading) | a hard pointer's asset "will be loaded when the object containing the property is loaded"; "If you are not careful, you can end up loading 100% of your assets at game startup time" | `TSoftObjectPtr`, loaded in the background |
    | Godot stable (Logic preferences, Background loading) | `preload`, "as early as possible to front-load" | `load` at its line, which "can cause slowdowns", or `load_threaded_request` |
    | Bevy (`AssetServer::load`) | none early: it "will not block on the asset load", and returns a handle | the same |
- **2026-12-19, the owner: each level of the world reports its loading, and each layer says where its entities appear**
  ([content-delivery-tool.md](content-delivery-tool.md) § Decided, 2026-12-19, question 14, the asynchronous load's,
  with its reasons and peers). This adds to 2026-11-06's scenes, zones and layers:
  - **Each level that loads reports its state:** the asset, the entity, the block (one layer in one zone), the layer,
    the zone and the scene, each waiting, loaded, or failed and why, with its progress. A layer group reports none.
  - **A layer's record gains `appears`:** `Zone`, `Layer` (the default) or `Entity`, and a prefab or a placement may
    override it.
  - **The first step waits** for what appears whole in the zones a game starts in, **a streaming source may hold the
    simulation** while its own zone loads (off by default), and **a simulated block or entity appears on a recorded
    step**, a drawn-only layer's on each machine as it arrives.
  - **Since 2026-12-21** ([content-delivery-tool.md](content-delivery-tool.md) § Decided, 2026-12-21, questions 28 to
    31): an entity is out of the world until it appears, its tree made with its gain hooks once its files are in; only
    Output reads the states, as `const ref Loading`; what has appeared is drawn, and Output runs, while the first step
    waits; and a refusal after the first step fails its levels and the run goes on. A streaming source's hold may also
    stop the source alone at the edge of what has loaded, as Minecraft's player is.
- **2026-12-28, built: the generated `run` keeps the world on the heap** (question 6, choice 5: "the world sits behind
  `Owned`"). `run` held `GameWorld` by value and moved it into the loop, three copies in a debug build's frame, each as
  large as the game's tables and stores make it, so any game that grew would have been refused by the 64 KiB guard in a
  file it did not write. The physics fixture was the first: its `run` came to 66,016 bytes as the records gained their
  sounds.
  - **`play` and `Play` take an `Owned<W>`,** and `run` makes the world with `new`, which builds it where it stays, with
    no copy on the stack (read in the frame's layout, clang's `-Rpass-analysis=stack-frame-layout`). A processor pays
    nothing for it: the passes take the world by `ref` as before.
  - **What is left in `run`'s frame** is of a size no game's records change: the platform, the bindings' reader, and each
    world component made before the world.
