# Physics: Jolt as `@kama/jolt`, under kyoten's own interface

**Status:** draft. Its six questions are decided (2026-12-05, below), and the Jolt package's first part is built.

## What the vision asks

- **Physics runs in the Constraints phase,** which is "a more general term than "physics"" ([../VISION.md](../VISION.md);
  [frame-phases.md](frame-phases.md) § What the vision asks).
- **Determinism across platforms is a promise to every game** ([replay-and-determinism.md](replay-and-determinism.md) §
  Decided, question 1): the same inputs give the same world hash in the browser and natively, in debug and release, on
  every CPU, so the physics backend runs in its cross-platform mode.
- **A borrowed backend first, kyoten's own later, and the module's interface stays** (the owner, 2026-11-05;
  [../REFERENCE.md](../REFERENCE.md)'s tiers). The owner again, on 2026-12-05: "I don't think we should be married to
  jolt in kyoten though... eventually we probably want our own physics system so kyoten should probably have it's own
  abstraction around kama jolt up front".

## What already exists

- **The decided model.** Physics is an engine module, `kyoten::physics`. A game touches only its records, its
  components, its processors in Constraints, and query contracts in the world tier, such as a raycast
  ([architecture.md](architecture.md) § Decided, 2026-11-04, the module rule). Jolt owns its world and a component
  holds a body id. Replacing Jolt with kyoten's own solver changes no game ([components.md](components.md), question 3,
  choice 5).
- **The player is decided** ([examples.md](examples.md) § Decided, 2026-12-05, question 4): Jolt's `CharacterVirtual`
  against the level's boxes and ground as static bodies. The engine gives the body and the game writes the movement.
- **the-mallow-man's `physics/` package** (TMM `70fe7ef`, the owner's code, so no credit line):
  - 1,878 lines of kama:
    - `native/jolt.kama` (401 lines), the extern binding over joltc's header;
    - `world.kama` (1,195), a safe world over it;
    - `types.kama` (282).
  - `jolt_seam.cpp` (37 lines) pins layouts the kama side cannot check (`static_assert`s) and brings the C++ runtime
    into the link.
  - **Native only:** Jolt and joltc are prebuilt static archives, made by its Makefile through CMake.
  - **Determinism off,** since only TMM's host simulates.
  - **Pins:** `tools/fetch-jolt.sh` pins Jolt `v5.6.0` (`e77f175`) and joltc `886e088` ("Update to official
    JoltPhysics v5.6.0"), the two moving together. joltc has no tags, so it is pinned by commit and verified.
- **Licences, read in those trees at the pins:** Jolt is MIT ("Copyright 2021 Jorrit Rouwe") and joltc is MIT ("Amer
  Koleci and Contributors"). Each is notice only. Jolt's `Assets/` folder holds third-party scenes under their own
  grants; it is sample data and is never vendored.
- **Jolt's own determinism** (`Docs/Architecture.md` § Deterministic Simulation, at the pin):
  - **What `CROSS_PLATFORM_DETERMINISTIC` covers.** The simulation is deterministic "regardless of" compiler, Debug or
    Release configuration, OS, architecture and word size. It is "approximately 8% slower".
  - **What Jolt's CI verifies on every build:** x86 with SSE2 and with AVX2, ARM with NEON, and WASM32 and WASM64
    under emscripten in node.
  - **Its caveats:**
    - the same source and the same defines on every platform;
    - API calls in the same order;
    - broadphase queries are not deterministic;
    - narrowphase results arrive in no fixed order;
    - listeners are called from several threads in no fixed order;
    - `GetActiveBodies` returns no fixed order.

    So kyoten's module sorts what it hands a game.
- **How the peers put physics behind an interface:**
  - **Godot:** its `PhysicsServer3D` has Godot Physics and, since 4.4, Jolt behind it, chosen in Project Settings
    ([Godot's docs](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html)).
  - **Unity:** Havok Physics for Unity uses Unity Physics' own components and data, so the two backends swap without
    changing assets or code ([Unity's docs](https://docs.unity3d.com/Packages/com.havok.physics@1.2/manual/index.html)).
  - **O3DE:** its PhysX gem implements the engine's `AzPhysics` interfaces
    ([O3DE's API](https://docs.o3de.org/docs/api/gems/physx/class_phys_x_1_1_phys_x_system)).
  - **The cost of a swap:** behaviour is "similar but not identical" across the swap, Unity's docs say, so tuning moves.
    Godot's Jolt page lists where its server's API and Jolt differ.

## The questions

1. **The package: its name, its shape and its home.** (The sixty-third session's question 5.)
2. **joltc, or a C seam of our own.** (Question 6.)
3. **How kama builds Jolt, and how fast a debug build runs it.** (Question 7.)
4. **Threads.** (Question 8.)
5. **How determinism is held.** (Question 9.)
6. **The seam inside kyoten's physics module.** (Question 11.)
   - **Already decided:** games touch kyoten's interface, never Jolt.
   - **Asked:** whether the module holds a backend contract that Jolt's adapter implements, in a package a game opts
     into, or calls `@kama/jolt` directly from its own files.
7. **The physics world and its backend: how the module holds one, and how a game names it.** (The sixty-fourth
   session's question 2.)
8. **Jolt's adapter: its package's name and its home.** (Question 3.)
9. **The first components a game writes.** (Question 4.)

**KYR-82's, moving bodies** (asked in the seventy-ninth session, 2026-12-13, numbered on from question 16, the last
decided below; each decided the same day, with question 21, a ragdoll row: § Decided, 2026-12-13):

17. **How an entity becomes a moving body:** a `Body` component naming its motion, dynamic or kinematic, beside its
    `Collider`; a collider whose chain moves becoming kinematic with nothing written; or a component per motion.
18. **How a game pushes a dynamic body:** pushes sent to the body, summed and spent each step, the module answering its
    velocity in a component of its own; a force component the game writes and zeroes; or the velocity written by both.
19. **Mass:** from each collider's shape and density, a mass written on the body overriding the total; or a mass on
    the body, 1 kg by default.
20. **Named collision layers:** one layer per collider and a table of which layers meet, in the game's root records;
    per collider, the layers it is in and those it meets; or both, the table the plain case.

**KYR-82's parts 2 and 3** (asked in the eightieth session, 2026-12-13, once part 1 was built; decided the same day:
§ Decided, 2026-12-13, its last entry):

22. **How `Sum` adds a component that is a struct,** a push's two vectors: field by field, generated; the component's
    own `+`; or one rule over both.
23. **Which place a kinematic body on a relative child follows:** the one its chain composes this step, before the
    bodies move; or the one the last step's end left.

**KYR-82's part 2's shape** (asked in the eighty-first session, 2026-12-14, before part 2 was built; decided the same
day: § Decided, 2026-12-14):

24. **What one push carries:** a force and a torque, spread over the step, and an impulse and an angular impulse, at
    once, in one component; two components, a force and an impulse; or impulses alone.
25. **How a velocity command says that nothing was sent:** each part optional; both vectors and a flag; or two
    commands.

**KYR-82's part 3's mechanism** (asked in the eighty-third session, 2026-12-14, as part 3 was laid out from the code;
decided the same day: § Decided, 2026-12-14, question 28):

28. **How the generated step knows to compose a relative child's place before the bodies move:** every read current,
    composed before each processor given a child; a processor asking for it in its record; or the tool composing before
    `moveBodies` alone.

**JOLT-13's object layers' trees** (asked in the eighty-fourth session, 2026-12-14, as the layers were laid out from
`@kama/jolt`'s code; decided 2026-12-15: § Decided, 2026-12-15, question 29):

29. **Which of Jolt's broad-phase trees a layer's bodies sort into:** the tree the program names with each layer, as
    `Layers.assign` names a table layer's; trees chosen by group, as Jolt's `BroadPhaseLayerInterfaceMask` chooses
    them; or the binding choosing by each body's motion.

**KYR-82's part 4, named layers** (asked in the eighty-fifth session, 2026-12-16, as part 4 was laid out from the code,
JOLT-13's object layers built; decided the same day: § Decided, 2026-12-16, questions 30 to 32):

30. **Where a body's layers are written, and what an entity holds:** a component of its own, `CollisionLayers`, beside a
    `Collider` or a `Character`, holding the number of one of the game's layer sets; fields on `Collider` and on
    `Character`; or the sets' bits in the component, a count fixed.
31. **What a collider that names no layer is in, once a game names layers:** a `Default` layer every game holds, first,
    meeting what its row says; refused at build; or a default the root records name.
32. **How a body's layers change while the game runs:** a `SetLayers` the game sends, applied at the next Constraints as
    `SetVelocity` is; the game writing `CollisionLayers`, each body read each step; or in KYR-86's row, after part 4.

**KYR-82's part 4's mechanism** (asked in the eighty-sixth session, 2026-12-16, as part 4 was laid out from the code;
decided the same day: § Decided, 2026-12-16, questions 33 and 34):

33. **How a change of layers reaches physics without reading every body each step:** a hook a component's record names,
    run where a send is delivered; a change filter on each chunk, as Unity's Entities and flecs have; every entity's
    `SetLayers` read each step; or bodies and characters alone, on the passes they already have.
34. **The names of a send, its read and the new hook:** `SendValue<C>`, `CurrentValue<C>` and `onValueReceived`;
    the same with `Current<C>` kept; or `onValueChanged`, the delivery comparing old and new.

**KYR-82's part 4, a body's collision layer** (asked in the eighty-seventh session, 2026-12-17, as part 4's tool half
was laid out from the code; decided the same day: § Decided, 2026-12-17, questions 35 and 36):

35. **How a body's collision layers are written:** one collision layer a body, the collision matrix alone saying what
    meets what; or a collision layer, or the collision layers a body is in and those it meets, each record writing one
    form whole.
36. **The names:** "collision layer" always, the "collision matrix" and `CollisionLayer`; or `CollisionLayers` and a
    record's `"layer"` kept.

**KYR-82's part 5, several shapes on one body** (asked in the eighty-eighth session, 2026-12-18, as part 5 was laid out
from the code; decided the same day: § Decided, 2026-12-18, questions 37 and 38):

37. **Whether a body's shapes may all be on its children:** `Body` no longer requiring `Collider`, a body with no shape
    anywhere refused at build; or the body's own entity always holding its first shape.
38. **When a body is reshaped as a shape joins it:** at once, each time; or at its next step.

## Decided

- **2026-12-05, the owner: the Jolt package** (the sixty-third session's questions 5 to 9, asked in full in the chat).
  1. **Question 1, (A): `@kama/jolt`,** a general binding of Jolt for any kama program, in a repository of its own.
     - **Its home:** `kama-jolt`, seeded locally first, as `@kama/image` was; `cosmic-canopy/kama-jolt` is created by
       the owner. Whether it is first-party is kama's to rule, relayed by the owner.
     - **What it binds:** bodies, shapes, the character controller and queries, following Jolt's own names, with
       ownership in kama's types.
     - **Its notices:** Jolt's and joltc's MIT notices travel in its `THIRD-PARTY-NOTICES.md`, and into the engine's
       notices for a game that uses physics.
     - **The owner:** "I think kama jolt is probably fine for the package that is a jolt wrapper for kama assuming jolt
       is open source and commercil friendly". Both are MIT, read above.
     - **kyoten's side, the owner's "not married to jolt",** is the decided model above. How the seam sits inside the
       module is question 6.
  2. **Question 2, (A): joltc,** vendored at `886e088` with Jolt `v5.6.0`, the two pins moving together, as TMM's
     `fetch-jolt.sh` holds them.
     - **What joltc lacks** goes in a small C++ seam beside it, and is reported upstream.
     - **Why:** joltc tracks Jolt's releases and is MIT, and TMM's binding already stands on it. A seam of our own
       would be smaller at first, but every Jolt release would be ours to follow.
  3. **Question 3, (A): kama builds Jolt from its vendored source,** natively and for the web, with no CMake.
     - **What is built:** the package's `csources` are Jolt's own sources without its compute shaders, its debug
       renderer and `ObjectStream`, plus joltc's.
     - **The vendor script:** `tools/vendor-jolt.sh` writes the tree and the list, as `@kama/window`'s
       `tools/vendor-sdl.sh` vendors SDL3.
     - **Debug speed:** a debug build compiles at `-O0`. kama's `debug.optimize` raises a package to the release
       level, but only the root manifest's applies, by kama's design ("How a program is debugged is the program's
       choice", its `docs/targets.md`). kama ruled a package's own level a non-goal on 2026-11-15 (its ROADMAP_DETAIL
       § Verdicts), as Cargo's floor is a hint any root setting overrides.
     - **So the game names `jolt`:**
       - `kyoten new`'s template and the examples write it;
       - `kyoten check` warns a game using physics without it, naming the line, never refusing, since stepping into
         Jolt at `-O0` is a fair choice;
       - the package's README says it, as kama's verdict points a package to.
     - **The gap the question proposed is not filed:** kama has already ruled on it. Bevy gives Cargo's users the same
       advice for their dependencies in a dev build.
     - **Measured when built:** whether a root's entry can name a package the game reaches only through the engine.
  4. **Question 4, (A): threads.**
     - **Natively:** Jolt's `JobSystemThreadPool`.
     - **On the web:** no thread, Jolt's single-threaded job system, until kyoten's threaded web build
       ([web-and-native.md](web-and-native.md)).
     - **Later:** the engine's own job system through joltc's job-system callbacks, which replaces the pool. The pool
       is the stopgap, named as one.
     - **Why the thread count is free:** Jolt's own determinism check runs each scene on all of a runner's threads,
       whatever the runner has, against one hash (below), and its conditions name no thread count.
  5. **Question 5, (A): determinism held by a committed hash** ("sounds reasonable so far").
     - **The test:** a fixed scene stepped a fixed number of times. The hash covers every body's position, rotation and
       linear and angular velocity, field by field, never struct bytes. It is equal on every leg: native debug and
       release, wasm debug and release, and the Mac's arm64.
     - **A change re-records it** with a written reason, as the size ratchets are.
     - **Jolt holds itself the same way:** its `.github/workflows/determinism_check.yml`, at the pin, commits one hash
       per scene (`CharacterVirtual`'s among them) and checks it on every platform it builds, emscripten in node
       included, each run with `-t=max`.
     - **The configuration:**
       - `JPH_CROSS_PLATFORM_DETERMINISTIC`;
       - single precision;
       - 32-bit object layers, which joltc requires;
       - no asserts, profiler or debug renderer;
       - every platform's own vector unit, and SIMD128 on wasm, Jolt's CI having verified SSE2, AVX2, NEON and
         WASM32 alike.
     - **"So far":** the configuration reopens if a build measures otherwise.

- **2026-12-05, the owner: question 6, (A), a backend contract inside `kyoten::physics`** (the sixty-third session's
  question 11, asked in full in the chat; the owner: "I think your rec on question 11 is what I was thinking").
  - **The contract:** a `type contract` in the module holds what it needs of a solver: make and remove bodies, update
    a character, step, read state, and later queries. It grows only by what a step of work needs, step 12's player
    first, and each addition is checked against PhysX's, Rapier's and Havok's concepts, so it is not shaped like Jolt
    alone.
  - **Its implementations:**
    - Jolt's adapter is the first, in a package of its own that a game opts into, as architecture question 2 puts
      anything gated;
    - a fake backend serves the engine's tests, as the clock and the window are faked (AGENTS.kyoten.md § Rules,
      dependencies are injected);
    - kyoten's own solver, later, is a second implementation run beside Jolt against the same cases.
  - **Chosen at build time:** the game's generated wiring names the backend, so nothing is dispatched at run time. A
    game without physics compiles no Jolt, since kama compiles a package's C only when the program reaches it; measured
    when built.
  - **Order is the module's own:** what it hands games, such as contacts, is sorted (by body id), so no result depends
    on the order a backend answered in.
  - **The rule is checked:** `kyoten check` refuses a game module that imports `@kama/jolt`, as it holds a module to the
    fence and the tiers (KYR-53), so "games never touch Jolt" is the tool's, not a convention.
  - **Why:** the owner's "not married to jolt" and "our own physics system eventually". Godot puts its own solver and
    Jolt behind one `PhysicsServer3D`, O3DE's PhysX gem implements its `AzPhysics` interfaces, and Unity's Havok
    package works on Unity Physics' own components. Rejected: (B), the module calling `@kama/jolt` from its own files,
    less code now, but replacing Jolt would rewrite the module's insides and its tests would need Jolt.

- **2026-12-05, the owner: a Jolt character may carry an inner rigid body** (the sixty-fourth session's question 1,
  JOLT-1's open question, asked in full in the chat; (A), as recommended). Recorded with its reasons in kama-jolt's
  `AGENTS.jolt.md` § Decided, 6.
  - **The problem:** a `CharacterVirtual` is not in Jolt's broad phase, so with nothing more a ray, a falling body and
    a trigger all pass through it. Jolt's inner body is a kinematic body the character moves with itself, which they
    then meet, and which the character's own sweeps skip.
  - **The binding offers it as Jolt does:** a character's settings may carry one, its shape and object layer, and
    carry none unless asked. The hash's scene gives its character one, as Jolt's determinism scene does.
  - **kyoten's player:** the physics module decides at step 12. Expected then: one, so an enemy's ray hits the player.

- **2026-12-06, the owner: kyoten's physics module, its backend, its adapter and its first components** (the
  sixty-fourth session's questions 2 to 4, asked in full in the chat: "2 A, 3 A, 4 A", each as recommended). They shape
  what question 6 decided, laid out from the code: the tool refuses a component record that names no `type value`
  (`tools/kyoten/src/schedule.kama`), and schedules no dependency's processors, which are their package's
  (`records.kama`).
  7. **Question 7, (A): the physics world is a world component that owns its backend,**
     `kyoten::physics::Physics<B implements PhysicsBackend>`, the first world component that is a `type resource`: the
     generated world owns it and never copies it.
     - **The game names its backend in its records,** as `"backend": "physics_jolt::Jolt"`. Which record holds it is
       settled when built, and reported.
     - **Refused by the tool:** a game that uses physics components and names no backend, and a backend that names no
       type implementing the contract.
     - **The module's processors are generic over the backend,** and the generated world calls them with the one
       named, so nothing is dispatched at run time, as question 6 decided.
     - **What the tool learns for it:** to schedule an engine module's processors, as REFERENCE has the engine's
       scheduled as a game's are; to hold a world component that is a resource; and to fill in the backend's type.
     - **Why:** the choice is written where a reader sees it, as Godot's "Physics Engine" project setting and Unity's
       simulation type are. Rejected: (B), the backend chosen by the package a game depends on, its records declaring
       it one, as O3DE's gems are: one line less, but the choice implied by a dependency.
  8. **Question 8, (A): Jolt's adapter lives in kyoten's repository,** `physics_jolt/` beside `engine/`, package
     `@kyoten/physics_jolt`, imported as `physics_jolt::`.
     - **Its name:** kama takes a package's import name from the part after its scope, so `@kyoten/jolt` would import
       as `jolt::`, which is `@kama/jolt`'s, a dependency of the adapter.
     - **Its home:** it implements kyoten's contract and changes with it, so kyoten's gate tests the two together, as
       it tests `tools/kyoten`. Godot keeps its Jolt module in Godot's repository since 4.4, and O3DE its PhysX gem in
       O3DE's.
     - **The workspace:** it joins `kama_workspace.json`'s members, and so does `../kama-jolt`, cloned beside kyoten,
       since kama admits a path dependency below the top level only between members of one workspace.
     - **Rejected:** (B), a repository of its own, versioned alone, as Unity's Havok package is.
  9. **Question 9, (A): the first components are split by who writes them,** as bevy_rapier's character controller
     splits what it is asked (`KinematicCharacterController`) from what it answers
     (`KinematicCharacterControllerOutput`):
     - **`Collider`:** a shape. On an entity with only a `Transform`, a static body.
     - **`Character`:** its capsule and walking settings: the maximum slope, the step height, and whether rays and
       bodies meet it, yes by default, so an enemy's ray hits the player. That settles question 1's "expected then":
       kyoten's player carries Jolt's inner body.
     - **`CharacterMotion`:** the velocity the game asks for, written by the game in Update.
     - **`CharacterGround`:** the module's answer: on the ground, on steep ground or in the air, and the ground's normal
       and velocity, written by the module in Constraints, as the `Transform` is.
     - **Later, when a game first needs them:** moving rigid bodies (a `Body`, its motion type and mass) and named
       collision layers.
     - **Why:** the scheduler learns who writes what from processors' signatures, so a component with one writer orders
       itself, and what the game asks never shares a component with what physics answers. Rejected: (B), one component
       per object, as Godot's `CharacterBody3D` and Unity's `CharacterController` are, the game and the module each
       writing some of its fields, the line between them a convention only.

- **2026-12-06, the owner: the backend's record, how the physics world starts, and what a save keeps** (the
  sixty-fifth session's questions 1 to 3, asked in full in the chat). The owner: "I assume all as recommended is the
  production answer? if so I agree with your rec." Answered: yes, each is the production answer and none a stopgap; the
  two stopgaps in this work are the settled items below, each named. Laid out from the code: every world component is a
  field the generated `GameWorld` makes by its `default()`, in a constructor that cannot fail
  (`tools/kyoten/src/emit_world.kama`); `@kama/jolt`'s `PhysicsSystem.create` returns a `Result`, refusing settings
  outside Jolt's limits; and every dependency's world component enters every game.
  10. **Question 10, (A): the game's root records file holds its wiring,** `src/<game>.records.json`, as
      `"backends": { "kyoten::physics::Physics": "physics_jolt::Jolt" }`: keyed by the world component the backend
      fills, naming the type that implements its contract, and refused in any other module's records.
      - **The platform's choice per configuration** ([target-platforms.md](target-platforms.md) § Decided, question 2)
        joins the same file when it is built.
      - **Why:** the root module holds the generated world and `run` the choice shapes, so a reader finds what a game
        plugs in in one file, as Godot's "Physics Engine" is one project setting. Rejected: (B), any game module's
        records tuning the engine's component record by its full path
        (`"components": { "kyoten::physics::Physics": { "backend": "physics_jolt::Jolt" } }`), closer to question 7's
        spelling, but the choice could sit in any module's file, the tool refusing a second.
  11. **Question 11, (A): the physics world is made before the world, by its constructor, which may fail,** in the
      generated `run`: the world record's `kyoten::physics::Physics` entry is laid over its settings, the contract's
      constructor makes the backend from them, a refusal is printed as a load refusal (`kyoten: refused at load: …`)
      and the run ends with 1, and the world takes it in its own constructor, as the binder is made and handed to
      `play`.
      - **No world holds a physics world without its backend,** so no processor checks for one. A world written by
        hand for a game with physics, a test's, is handed it.
      - **REFERENCE's world component entry** says so: a world component that is a resource is made from its record's
        values before the world.
      - **Rejected:** (B), started in `startWorld` from an empty default, as every other world component starts:
        uniform, but a world that never starts it holds one with no backend, and every processor must check. And a
        backend that cannot fail, clamping or panicking: a bad value in a record, which a content layer can change,
        would end the program instead of being refused.
  12. **Question 12, (A): a save keeps the backend's own state, through the contract, built with saves** (KYR-6's
      saves in `KNUM`, slice B). The backend writes and reads its state, so a loaded world steps bit for bit as the saved one would
      have, as Jolt's `StateRecorder` does (`SaveState`, `RestoreState`). Nothing is built for it now, and its record
      leaves `saved` at its default.
      - **Why:** the physics world holds state no component derives: Jolt's contact cache, which warm-starts its
        solver, and a character's active contacts. Rebuilt from components, a loaded world would step differently from
        the saved one, which breaks replay from a save and rollback (KYR-12). Rejected: (B), never saved
        (`saved: false`), rebuilt from the entities' components at load.
  - **Settled with them and reported, for the owner to object to:**
    - **Physics is in a game when its records name the backend.** A game reaching a physics component with none is
      refused (question 7), so a game without physics compiles no Jolt.
    - **The frame physics runs in** (components § Decided, question 9, round 2, item 6): `Physics<B>` keeps its
      frame's centre zone, the origin's, and positions cross into the backend as `Transform.offsetTo` the centre and
      come back by `place(zone:, position:)`, so a body in another zone of a level lands where it is. **A stopgap,
      named:** the rebase as the centre moves (past a margin since 2026-12-15, below), the decided answer, is built
      with KYR-61's streaming sources, the first thing that can move it.
    - **A kama gap, KY-75:** kama's query cannot say that a type implements a contract another package declares, nor
      a generic type's kind or bounds. **A stopgap, named:** until it does, the tool refuses a backend naming no type
      kama lists, and kama's own check of the generated world refuses one that implements no `PhysicsBackend`, naming
      the generated file rather than the record's line. The tool takes the check over when the gap closes. **Gone on
      2026-12-09:** kama 0.9.1086's `kama query --json` schema 2 lists the contracts a type implements and a generic
      type's own kind and type parameters with their bounds (its KR-482), the pin moved to 0.9.1103, and the tool
      refuses a backend that does not implement the bound of the type parameter it fills at the record's line, once for
      each world component it is named for, which the tool's tests' `wrongstage` case holds.

- **2026-12-06, the owner: question 13, (A), how the module learns which entities gained or lost a body** (the
  sixty-fifth session's question, asked in full in the chat; the owner: "A, as recommended"). Laid out from the code:
  `Physics<B>` owns the backend's bodies, an entity's `Collider` and `Character` each needing one made when it appears
  and removed when it goes, and the scheduler runs a processor over every row holding its components, with no notion of
  a row that gained one since it last ran. Entities are made only at load today; `Create<P>`, `Destroy`, `Gain<C>` and
  `Lose<C>` are decided.
  13. **Lifecycle hooks named in a component's record,** `"Collider": { "onGain": "addBody", "onLose": "removeBody" }`:
      each a processor of the component's module, its parameters checked as a processor's are, such as
      `addBody<B>(ref Physics<B> physics, Handle me, const ref Collider collider, const ref Transform transform)`.
      - **The gain hook runs for each row that gains the component,** in handle order: at load, and, when they are
        built, where `Create<P>` and `Gain<C>` apply, at the end of their phase.
      - **The lose hook runs for each row about to lose it,** where `Destroy` and `Lose<C>` apply, its components still
        read.
      - **General:** a module that keeps state per entity outside its components, such as audio voices or network ids,
        meets the same need the same way. Built now as far as load, since nothing else makes or removes a row yet.
      - **Why:** it runs when the change happens, sees the row as it goes, and costs nothing on a step where no row
        changed, as flecs' `OnAdd` and `OnRemove` observers and Bevy's hooks do (Bevy 0.14: hooks run "in response to
        'component lifecycle events', such as when that component is added, overwritten, or removed", and the team
        intends "to use hooks and observers to replace RemovedComponents"). Rejected: (B), change detection,
        processors taking `Added<C>` and `Removed<C>` each step, a stamp per row and component and a log of removed
        rows, a removal seeing only its handle; (C), a sweep each step, adding a body for any `Collider` the module does
        not hold and removing those not seen, a lookup per collider every step, a stopgap; (D), stateless, the backend's
        world rebuilt from the components each step, as Unity Physics "forgoes this caching in favor of simplicity and
        control", which question 12 already rules out, since the backend keeps state.

- **2026-12-06, the owner: question 14, (A), what a backend's refusal of a body does at load** (the sixty-fifth
  session's question, asked in full in the chat; the owner: "A, as recommended"). Laid out from the code: a hook
  returns nothing as built; `@kama/jolt`'s `addBody` refuses a body past its `maxBodies` (`BodyLimit`, 10,240 by
  default) and its shapes refuse a size Jolt cannot hold (`ShapeFailed`); and the loader gathers every refusal and ends
  the run with 1, as it refuses a row whose table is full.
  14. **A gain hook may fail:** it returns nothing, or `Result<Unit, E>` with `E` an `Error`. At load, a refusal joins
      the load's refusals, naming what made the row and its file, as a full table does
      (``placement `crate_10241`: `Collider`'s gain hook `kyoten::physics::addCollider` refused it: the physics world
      holds its `bodies` already: raise `Physics`' `bodies` in the world record``), and the run ends with 1.
      - **Where `Create<P>` and `Gain<C>` run hooks,** the refusal is that command's own, decided when they are built.
      - **A lose hook returns nothing,** since removing a body never fails.
      - **Why:** kama makes the hook handle its backend's refusal, and content, which a layer can change, is refused at
        load rather than played with a body missing, as question 11 refuses a bad setting. Peers mostly play on: Godot's
        Jolt module prints an error once, naming its "max bodies" setting, and leaves the object with no body; Bevy's
        hooks and flecs' observers cannot fail; Rapier and PhysX grow with no limit to meet.
      - **Rejected:** (B), the row kept without its body, the refusal printed once and listed by `Physics<B>` for a
        processor to read, as Godot does: play goes on, with things falling through what has no body. (C), the program
        ended, which question 11 rejected for content a layer can change.

- **2026-12-06, the owner: question 15, (A), how the module learns the scene's zone size** (the sixty-fifth session's
  question, asked in full in the chat; the owner: "A, as recommended"): from the world component
  `kyoten::world::ZoneGrid`, which its hooks and processors read as `const ref ZoneGrid`, as
  [components.md](components.md) § Decided, 2026-12-06, records with its reasons.

- **2026-12-07, the owner: question 16, (A), Jolt's C++ under the engine's 32 KiB frame guard** (the sixty-fifth
  session's question, asked in full in the chat; the owner: "A, as recommended"): the guard holds kama's code and C,
  and vendored C++ leaves it, held by its own suites on the web's 256 KiB stack, as [components.md](components.md)
  § Decided, 2026-12-07, records with its reasons and the frames Jolt keeps.

- **2026-12-07, the owner: any entity may carry a collider, and moving bodies are built right after the player** (the
  sixty-sixth session's question 5, asked in full in the chat with KYR-62's, [components.md](components.md) § Decided,
  2026-12-07). The first recommendation refused `Collider` and `Character` on a child. The owner: "I would imagine any
  node cuold have a collider... In unity you could have a collider on the hand of a character for example right?"
  1. **Any entity may carry a `Collider`,** placed in physics at its world place, a relative child's read through
     `Transform`'s `world()`. One whose chain never moves, a glTF level's child node, is a static body as today.
  2. **One whose chain moves is refused at build, naming what moves, until moving bodies are built:** a stopgap, named
     (the owner: "So basically a stopgap until we build it?"), in place of a collider left where it was made. What
     replaces it is KYR-82: question 9's `Body`, its motion type and mass, kinematic and dynamic, and several shapes
     on one body, `@kama/jolt`'s JOLT-3. `@kama/jolt` already adds static, kinematic and dynamic bodies; the
     `PhysicsBackend` contract has `addStatic` alone. Since `Send<C>` is built, a send of a kind of transform counts as
     a mover too: it may land on any entity holding that kind, so a collider on one, or under one, is refused, naming
     the sender ([components.md](components.md) § Decided, 2026-12-13, its second built entry).
  3. **KYR-82 is built right after the player, its head and `Current<C>` and `Send<C>`, before the glTF level** (the
     owner: "Yes, right after the player", and "I agree we build what we need as soon as reasonable"), its own
     questions asked at its start: who writes a moving body's transform, mass, and named collision layers.
  4. **What the peers do with a collider on a child,** read in Unity's manual and Godot's scene format: under a
     Rigidbody on the root it is part of that body, a compound collider ("When physics forces move the Rigidbody
     parent, the child colliders move along with it", with "only one Rigidbody, which should be on the root"); on a
     node with a kinematic Rigidbody of its own it follows that node, a hand or a hit box; with no Rigidbody it is a
     static collider, which Unity says is "not designed to be moving". Godot's `CollisionShape3D` is always its
     body's child.
  5. **The character already collides** (the owner asked): with every static `Collider` and with other characters,
     the adapter's 31 cases. Only a `Collider` that itself moves is not built.
  6. **`Character` stays on a world-placed entity:** it requires the world kind of transform, which the module writes.
  - **Rejected:** (B) moving bodies built before the player walks, which the player does not need; (C) a child's
    collider read once at load, right for a level that never moves and silently wrong the moment a parent does.

- **2026-12-10, built: a collider at its world place, and one whose chain moves refused at build** (items 1 and 2 of
  2026-12-07, the seventy-first session, `a8c6ef9` and `d9498d6`, a fixture sharpened by `4f82482`), test-first on
  kama 0.9.1113, after KYR-62's children and its end-of-step pass ([components.md](components.md) § Decided,
  2026-12-10, its two built entries).
  1. **A collider at its world place, of either kind of transform** (`a8c6ef9`). `Collider`'s gain hook,
     `addCollider`, takes the transform's interface, `const Transform transform` (components.md § Decided, 2026-12-07,
     question 6), and hands the physics world its world place: `Physics.addCollider` takes a `WorldPlace`, the box half
     its scale's magnitudes, at its zone and position in the world's frame, turned by its rotation, std::math's
     `nearestTo` of its 3 × 3 part. A relative child's place is its chain composed, which the loader writes before the
     child's row is made, so its gain hook reads it.
     - The kyoten tool's check that a component's hooks are handed what its family holds read a parameter's type as
       written, so a hook taking the interface was refused; it reads the kind the family holds, as a processor's
       parameters are matched.
     - **Settled at the step, for the owner to object to:** a place's mirrored scale is read with its sign on its first
       axis (`WorldPlace.scale()`), so a world transform scaled (2, 4, −6) is the same box turned a half turn about Y
       from its own rotation. The engine's case that held the body's rotation equal to the transform's, bit for bit,
       now holds each axis of the box along the transform's, either way round: the same box.
  2. **A collider whose chain moves is refused at build, naming what moves** (`d9498d6`), the stopgap until KYR-82:
     the tool's `refuseMovingColliders`, run once the schedule is built. An entity's chain moves when a processor that
     writes a transform (`Transform t`, `ref WorldTransform` or `ref RelativeTransform`, an engine module's processors
     among them) is handed the family of one of its members: the entity itself, then, while a member holds a relative
     transform, its nearest ancestor that has a transform, past a group with none, and on up. A world transform stays
     where it was placed, so the chain ends with it.
     - **Settled at the step, for the owner to object to:** the words, "prefab `player` holds `Collider`, and
       processor `kyoten::physics::moveCharacters` writes its transform: a collider that moves is not built yet, so
       hold one only where nothing moves it", and for a child "child `player/hand` holds `Collider`, and moves with
       `player`, whose transform processor `kyoten::physics::moveCharacters` writes: …"; a processor that writes a
       transform counts as moving it whether or not it changes it, as a build can only know; and the first such
       processor the schedule holds is the one named.
  - **Tested:** the engine's case, a collider on a relative child under a crate turned a quarter about Y gaining its
    box at (44, 1, −2), 2 m along the world's −Z, its axes its parent's turned, worked by hand and red on a stub that
    read the child's own value; the engine's 1,267 cases. The tool's `physical` fixture: the fake prints each static
    body's place, and a wall's relative child `post` is made at load with its body at its wall's place composed, two
    cases red before; then a content record holding colliders on the player, which `moveCharacters` moves, on
    `player/hand`, on `player/hand/tip`, on `player/kit/pin` past a group with no transform, and on `player/badge`, a
    world transform: the four moving ones each refused in its words, the badge and the walls not, and a processor
    reading a collider's transform (`looked`, `4f82482`) moving nothing. Six cases, each red before the refusal but
    the walls', which the refusal's mutations hold. The group 21 cases. The tool's nine mutations, on a worktree after the
    push, all caught: a reader counted as a mover by `looked`, sharpened for it. The engine's four, the hook
    handed no place, the zone dropped, the scale's sign kept in the box and the rotation dropped, all caught.
  - **fps's web code** is 611,640 B on emcc 7.0.4, 729 B over 610,911 B, written with its reason (fps `2edcc95`):
    the hook's place and `nearestTo`, linked in through its walls' colliders. The hello cube holds no collider and
    holds its record.

- **2026-12-13, the owner: KYR-82's questions, moving bodies** (the seventy-ninth session's, numbered on from question
  16, asked in full in the chat with the peers' own docs read). The owner first: "17 A sounds good so far", "18 A
  sounds good so far", "19 A sounds good so far. I'm not sure if we want mass to be explicitly specified yet... but I
  guess a sane default is good to start", and "20 C sounds good so far", asking what dynamic and kinematic are and
  whether an impact may move an actor, even turn it ragdoll "if the developer so chooses". Then, those answered, 19
  narrowed and 21 added: "All sounds good to me".
  17. **Question 17, (A): a `Body` component names its motion, `Dynamic` or `Kinematic`, beside its `Collider`.**
      - A `Collider` with no `Body` stays a static body. A collider whose chain moves and holds no `Body` stays refused
        at build, its words naming the fix: give it `"Body": { "motion": "Kinematic" }`.
      - **Dynamic:** the simulation moves it, by gravity, contacts and pushes, and the module writes its place in
        Constraints, as a character's.
      - **Kinematic:** the game decides where it is: a processor, an animation or its parent chain. Each step the module
        moves its body to its entity's world place over the step, Jolt's `MoveKinematic` setting its velocity "such that
        it will be positioned at" the target, so it pushes dynamic bodies aside and carries what stands on it, never
        passing through them. Gravity and pushes do not move it.
      - **Peers:** bevy_rapier's `RigidBody` (`Dynamic`, `Fixed`, `KinematicPositionBased`, `KinematicVelocityBased`),
        Avian's (`Dynamic`, `Static`, `Kinematic`), Unity's Rigidbody with Is Kinematic, and Godot's `RigidBody3D` and
        `AnimatableBody3D` ("When moved manually, it affects other bodies in its path").
      - **Later, in KYR-86's row, each built in its turn** (the owner's rule of 2026-12-14, below): a kinematic body
        driven by a velocity the game writes, bevy_rapier's second kind; and a motion changed while the game runs,
        kinematic to dynamic, with ragdolls (question 21) or KYR-83's slots, whichever comes first.
      - **Rejected:** (B), a collider whose chain moves made kinematic with nothing written: one line less, but the
        build counts any processor that writes a transform as moving it, so a body could turn kinematic though nothing
        moves it, its records not saying so, and no peer infers it. (C), a component per motion, as Godot's node kinds
        are: a change of motion becomes a lose and a gain and its body remade, where (A)'s is one field.
  18. **Question 18, (A): a game pushes a dynamic body by sending it pushes.** Any processor sends an impulse or a force
      to a body by its handle (`Send<C>`). Each body's pushes from every sender are summed, applied at the next
      Constraints and spent. An outright velocity, a thrown grenade's, is a command of its own, one send winning by
      `First`. The module answers in `BodyMotion`, the body's linear and angular velocity after its step and whether it
      sleeps, written in Constraints with its `WorldTransform`, so what the game asks and what physics answers never
      share a component (question 9's split).
      - A push sent to a kinematic body is dropped and counted, as a `SendQueue` counts its drops by reason, since the
        game places it.
      - It builds `Sum` on a whole component, which KYR-62's second part left for its first use.
      - **Peers** gather pushes and spend them each step: Avian's `Forces`, "cleared automatically after the step is
        complete", Unity's `AddForce` and Godot's `apply_impulse`.
      - **Rejected:** (B), a force component the game writes, as bevy_rapier's `ExternalImpulse` is, "applied once, and
        whenever it is modified" and zeroed by the game's `reset()`: a forgotten reset pushes again, and a pusher on
        another entity needs a send to reach it all the same. (C), the velocity written by the game and by the module,
        Unity's `rb.velocity` and Godot's `linear_velocity`: their plain case, but two writers of one component.
  19. **Question 19, (A) narrowed: mass from each collider's shape and density.** `density` is on `Collider`, 1,000
      kg/m³ by default, Jolt's own (`mDensity = 1000.0f`); several shapes on one body sum, with their inertia and centre
      of mass. **A mass written on the body is KYR-86's, built in its turn** (the owner: "I'm not sure if we want mass to
      be explicitly specified yet... but I guess a sane default is good to start"; and the rule of 2026-12-14, below),
      as Jolt's `CalculateInertia` takes one.
      - **What the default means:** a 1 m crate weighs a tonne, which the player cannot shove, since Jolt's character
        pushes with at most 100 N (`mMaxStrength`, v5.6.0). A game that wants crates its player pushes writes a lower
        density, about 50 kg/m³ for an empty wooden crate.
      - **Peers:** Jolt, Avian (`ColliderDensity` "Defaults to `1.0`", `Mass` overriding) and bevy_rapier
        (`Density(1.0)`) compute mass from density.
      - **Rejected:** (B), a mass on the body, 1 kg by default, as Unity's ("Mass is set to 1 by default") and Godot's
        (`mass = 1.0`) are: a 10 m container weighs what a 10 cm cube does until someone writes it.
  20. **Question 20, (C): named collision layers, both ways, one mechanism** (narrowed 2026-12-17 by question 35 to
      the table's form alone, one collision layer a body). The game's root records name its layers and a table of which
      meet, as Unity's Layer Collision Matrix and Jolt's table filter do; a collider names its one
      layer, whose row is its default. A collider may instead name the layers it is in and those it meets, as Avian's
      `CollisionLayers`, bevy_rapier's `CollisionGroups` and Godot's layer and mask do, two colliders meeting only when
      both directions agree, as Jolt's mask filter and bevy_rapier's default rule have it. Both forms are built on
      Jolt's mask filter; how many layers a backend holds is measured when built.
      - **Layers decide what physically touches what,** the contacts the solver resolves, and nothing else. A ray names
        the layers it can hit (narrowed 2026-12-31 by question 66: it is cast as one collision layer, whose row says what it
        meets), and what a hit does is the game's: damage, a push (question 18) as strong as the shot, a
        flinch, or a ragdoll (question 21). An enemy's hit boxes, kinematic bodies its animation moves each step, sit on
        a layer that touches nothing and that rays hit, so a swinging arm never shoves or traps the player and
        neighbouring bones never fight. The question's first example said shots "must not shove the player", which the
        owner rightly doubted: a shot is a ray, and its force is the game's to apply.
      - **With no layers named,** one layer meets everything, as today. A layer name a record misspells is refused at
        build.
      - **Rejected:** (A) alone, the table, which cannot put a collider in two layers; (B) alone, which spreads what
        meets what over every record, a pair written one way only meeting not at all.
  21. **Question 21: a ragdoll row, KYR-85, in ROADMAP's later work** (the owner asked whether an impact may turn an
      actor ragdoll "if the developer so chooses"): an actor's bone bodies switched from kinematic to dynamic on the
      game's command, joined by `@kama/jolt`'s JOLT-5 joints and posed by Jolt's own `Ragdoll` (v5.6.0's `Ragdoll.h`:
      `SetPose`; `DriveToPoseUsingKinematics`, "setting velocities on each of the bodies so that it will reach" the
      pose; and `DriveToPoseUsingMotors`, "activating the motors on each constraint", an active ragdoll, its joined
      parts kept apart by its group filter). Nothing in questions 17 to 20 stands in its way.
  - **Settled with them and reported, for the owner to object to:**
    - **Several shapes on one body:** a `Collider` below a body, with no `Body` of its own, is a shape of the nearest
      body above it, at its place relative to that body: Unity's compound colliders ("collections of multiple colliders
      on a single Rigidbody GameObject"), Avian's `ColliderOf` ("initialized with the nearest rigid body up the chain"),
      and Godot's shapes, always their body's children. **A stopgap, named:** a shape whose chain moves relative to its
      body is refused at build, naming the fix, a body of its own; what replaces it, KYR-86's in its turn, is the
      body's compound rebuilt as the shape moves, Jolt's mutable compound.
    - **A dynamic body is world-placed,** since the module writes its place, as `Character` is; one on a relative child
      is refused, naming the fix. Unity's manual (item 4 of 2026-12-07): "only one Rigidbody, which should be on the
      root".
    - **A body's transform placed by the game is a teleport,** as a character's is: the body is put there at once,
      meeting nothing between.
    - **Cost:** per entity, `Body`'s motion and settings, and the physics world's backend id beside its handle, as a
      static collider's today; per step, one move per kinematic body and one read per dynamic body its backend holds
      awake, a sleeping body costing nothing.
  - **The package half is `@kama/jolt`'s:** JOLT-3's compound, and JOLT-13, a moving body's controls (a kinematic body
    moved to a target, a body's velocity, forces and impulses, mass from density, and layers by mask), each a row of its
    own repository, open to any machine's claim.
  - **Next:** KYR-82 built test-first, the engine's half on the fake backend first.

- **2026-12-13, built: KYR-82's first part, bodies that move on world-placed entities, one collider each** (the
  eightieth session, `ae8d48b` and `ae5bcbb`), test-first on kama 0.9.1136. KYR-82 is built in five parts, each
  recorded here when built:
  1. bodies on world-placed entities, one collider each, dynamic and kinematic: this entry;
  2. pushes: `Send` of impulses and forces, summed and spent at the next Constraints, which builds `Sum` on a whole
     component; an outright velocity by `First`; a push sent to a kinematic body dropped and counted (question 18);
  3. kinematic bodies on relative children, a hand or an enemy's hit boxes;
  4. named layers, the table and per collider, with how many layers each backend holds measured (question 20);
  5. several shapes on one body, a compound, on `@kama/jolt`'s JOLT-3.

  The Jolt half of each is `@kama/jolt`'s JOLT-13 or JOLT-3, then `physics_jolt`, open to any machine's claim.
  1. **The engine** (`ae8d48b`):
     - `Body { motion }`, its `MotionType` `Dynamic` by default, and `BodyMotion { linear, angular, sleeping }`, the
       module's answer. `Collider` gains `density`, 1,000 kg/m³ by default.
     - The backend contract gains four members, each one PhysX, Rapier and Havok all have, as its header asks:
       - `addMoving(shape, position, rotation, motion)`;
       - `moveKinematic(body, position, rotation, dt)`;
       - `placeBody(body, position, rotation)`, a teleport;
       - `bodyState(body)`: its place, its velocities, and whether it sleeps.

       `BodyShape` carries its density. `PhysicsRefused` gains `Motion`, for a backend that moves no body of that
       motion; its words name `Body` and the root records' `backends`.
     - `Body` requires `Collider`, `WorldTransform` and `BodyMotion`.
       - Its gain hook, `addBody`, makes the moving body at its entity's world place, its box half its scale's
         magnitudes, and removes the static body `Collider`'s hook made. So a row holds one body whichever hook runs
         first, and a body refused leaves the static one.
       - Its lose hook removes the body once.
     - Four processors run in Constraints, in this order:
       1. `moveBodies`: each kinematic body is moved over the step to its entity's world place. A body of either motion
          whose transform the game placed is placed there at once, a teleport, read from its transform's cut count.
       2. `moveCharacters`.
       3. `simulate`.
       4. `readBodies`: each dynamic body's place is written into its `WorldTransform`, in the entity's own zone, with
          its cuts untouched so the frame blends. `BodyMotion` is written for both motions.
     - **Jolt's adapter refuses a moving body at load, through `Motion`: a stopgap, named,** until `@kama/jolt`'s
       JOLT-13 gives it a kinematic move, a teleport and density. A `Collider` alone works as before, and its
       `bodyState` is real.
  2. **The tool** (`ae5bcbb`), `refuseMovingColliders` and the rule that an entity holds one kind of transform:
     - **a collider on an entity holding `Body`** is not refused as one that moves;
     - **a collider a processor moves, or a send may land on,** names its fix: "prefab `player` holds `Collider`, and
       processor `kyoten::physics::moveCharacters` writes its transform: a static body never follows it: give it a
       body that moves, `"Body": { "motion": "Kinematic" }`, which follows the place the game gives it";
     - **a collider on a relative child whose chain moves**, which a body may not yet follow (part 3): "… a body that
       follows a relative child is not built yet, so hold a collider only where nothing moves it";
     - **a collider under an entity holding `Body`** (part 5): "child `player/hand` holds `Collider`, and moves with
       `player`, which holds `Body`: it would be a shape of that body, and several shapes on one body are not built
       yet, so hold the collider on `player` itself";
     - **a `Body` on a relative child** is refused as an entity holding both kinds of transform. The words now name
       what required the world one, true of any component that requires it: "child `player/grip` names
       `RelativeTransform`, and `Body` requires `WorldTransform`: an entity holds one kind of transform: drop
       `RelativeTransform`, so it is placed in the world, or drop `Body`". It is refused once, not also as a collider
       that moves.
  - **Settled at the step, for the owner to object to:**
    - `"Body": {}` is dynamic, as in bevy_rapier, Avian, Unity and Godot.
    - Kinematic bodies move before characters, so a character on a moving platform reads where the platform goes this
      step, as Jolt's samples update a character before the step.
    - `BodyMotion` is written for both motions, a kinematic body's velocity being its move's.
    - `addStatic` is kept and `addMoving` added beside it, as PhysX's `createRigidStatic` and `createRigidDynamic` are
      two calls, since a static body has no motion to name.
    - A density not above 0, or not finite, is refused at load through `Shape`, whose words now name density.
    - A game naming a component of its own `Body` bare is now refused as ambiguous, since `kyoten::physics::Body`
      exists, as any bare name two modules share is: it writes the full path. The tool's fixtures `staged`,
      `misstaged`, `farstaged` and `wrongstage` now write `solver::Body`.
    - **Two stopgaps, named:**
      - A body's size is its transform's scale when it is made, as a static collider's is. A scale written later is
        followed in KYR-86's turn.
      - Every body is read each step, asleep or not, since `readBodies` runs per row. The question's cost had a
        sleeping body costing nothing. What replaces it, KYR-86's in its turn, is a walk of the backend's list of awake
        bodies, Jolt's `GetActiveBodies`.
  - **Tested:**
    - **The engine's fake backend moves bodies, its values worked by hand:** a dynamic body falls at its gravity and
      turns about Y at 1 rad/s, and a kinematic one goes where it was asked, at the velocity that takes it there. Nine
      cases:
      - a default body made dynamic in place of the static body, and in the other hook order;
      - a density refused, which keeps the static body;
      - a kinematic move to (45, 1, 0) over 0.5 s, at (2, 0, 0), its transform untouched;
      - a kinematic body standing still, asleep;
      - a dynamic body read back across a zone, to (−20, −1.4525, 0), turned 0.5 rad, its cuts unchanged, its motion
        (0, −4.905, 0) and (0, 1, 0);
      - a placed transform teleporting once, dynamic and kinematic;
      - removal once, in either hook order;
      - `Motion`'s words.

      Eight were red on stubs. `Motion`'s words were green, held by their mutations. The engine has 1,326 cases.
    - **Jolt's adapter:** a dynamic and a kinematic body each refused as `Motion`, and a static box still made beside
      them; 32 cases.
    - **The tool's `physical` fixture:** its fake moves bodies as the engine's does, and prints each body's place as
      it is made. A sim processor, `slide`, moves a `Door` along +X at 1 m/s. A scene places a crate at 5 m with
      `{Collider, Body}` and a door at (−5, 1, 0) with `{Collider, Body Kinematic, Door}`. The cases:
      - the game runs, `moveBodies`, `moveCharacters`, `simulate` and `readBodies` scheduled in that order;
      - each body is made moving where it is placed, with no static body;
      - the crate falls for 29 steps of 1/60 s, its `BodyMotion` the backend's;
      - the door follows its entity at 1 m/s;
      - the refusals above, each in its words, the player's collider and the walls' children reworded.

      16 of the group's 39 cases were red on the tool before, each new or reworded. The group has 39 cases, and
      the tool's other twelve groups pass natively on the engine's half and on the tool's, the browser group's
      pages left to CI.
    - **Mutations, after the push:** 37 of 41 caught, on a worktree, each on the fixture of the case it proves: 24 of
      the engine's 28, Jolt's adapter's one, and the tool's 12, the order of its runs, `Body`'s requirements and
      gain hook, and each refusal's words. Three that survived each sharpened a case, red on its mutation
      (`7d7acce`):
      - a teleport carries its transform's rotation;
      - a body made on a transform the game placed before it is moved on its first step, not put there again;
      - a collider lost alone removes its body at once, since the body holds its shape.

      The fourth, a static body made without its collider's density, is shown equivalent: a static body has no mass
      in Jolt, PhysX, Rapier or Havok, so no backend reads it.
  - **fps's web code** is 625,545 B on emcc 7.0.4, 63 B over 625,482 B, written with its reason (fps `1fe13bb`):
    `Physics<B>`'s map of moving bodies and its checks in `Collider`'s hooks, linked in through its walls' colliders.
    fps holds no `Body`, so `moveBodies` and `readBodies` are not scheduled. The hello cube holds no collider and
    holds its record to the byte.

- **2026-12-13, the owner: KYR-82's parts 2 and 3, questions 22 and 23** (the eightieth session, asked in full in the
  chat once part 1 was built, the peers read at source: "yes push, and 22 C, 23 A", asking "I assume those are the
  production answer?"). Each is, with what it leaves said below.
  22. **Question 22, (C): `Sum` adds with the component's `+`,** its own where it implements kama's `Additive<This>`,
      and otherwise derived field by field. It is the component model's rule, recorded with its reasons in
      [components.md](components.md) § Decided, 2026-12-13, its last entry. A push is two impulse vectors, so it
      writes no code. A push at a point is turned into its linear and angular parts by its sender, as Unity's
      `AddForceAtPosition` does inside.
  23. **Question 23, (A): a kinematic body on a relative child follows the place its chain composes this step.**
      Before `moveBodies`, the world place of each relative child holding `Body` is composed, parents first, so a hit
      box is where its arm is drawn, not a step behind.
      - **Peers:** Avian's `propagate_before_physics`, true by default: "If true, Transform is propagated before
        stepping physics to ensure that GlobalTransform is up-to-date", run in its `Prepare` set before the solver
        (`src/physics_transform/mod.rs`, read at source). Godot's `AnimatableBody3D` sends the physics server
        `get_global_transform()` when its transform changes (`animatable_body_3d.cpp`). Unity's sync before its step
        could not be read verbatim, and is not cited.
      - **Cost:** one more composition a step for each chain holding such a body, which the end-of-step pass composes
        again.
      - **What it leaves:** a kinematic child of a *dynamic* parent follows the parent's place from before the step,
        since the parent's body moves inside the solver; Avian's says the same ("the bodies move independently of the
        parents"). Where the child should move with that body, it is a shape of it, part 5's compound.
      - **Rejected:** (B), the place the last step's end left: nothing more each step, but the box trails its arm by a
        step, 17 cm for a hand swung at 10 m/s at 60 Hz, so a ray aimed at what is drawn can miss.

- **2026-12-14, the owner: KYR-82's part 2's shape, questions 24 and 25** (the eighty-first session, asked in full in
  the chat, Jolt read at source and the peers' docs read, each asked back once before it was answered: "A
  (Recommended)" and "Sounds like option A").
  24. **Question 24, (A): one `Push` carries a force and a torque, spread over the next step, and an impulse and an
      angular impulse, applied at once,** each a vector in world space, in N, N·m, N·s and N·m·s. A sender fills the
      parts it needs, and every sender's pushes to one body are summed field by field (question 22).
      - **The owner asked whether they are all forces.** They are: an impulse is a force times the time it acts. A
        backend multiplies a force by the step's length itself, Jolt's `mLinearVelocity + inDeltaTime * (mGravityFactor
        * inGravity + mInvMass * GetAccumulatedForce())` (`MotionProperties::ApplyForceTorqueAndDragInternal`), and
        adds an impulse whole, so a force F sent each step moves a body as an impulse F · dt would. Both are kept so
        that the engine is who multiplies by the step: a thrust is written in newtons and stays right at any step rate,
        where with impulses alone every continuous push multiplies by `dt` itself, and one that forgets is 60 times too
        strong at 60 Hz with nothing to say so. That trades kama's "one way to do a thing" for an API hard to use
        wrongly, and was said so when asked.
      - **Peers, as read:** Jolt v5.6.0 at source (`BodyInterface.h`'s `AddForce`, `AddTorque`, `AddImpulse` and
        `AddAngularImpulse`, its accumulated force reset "automatically after every time step", `Body.h`); Avian 0.8's
        `apply_force`, `apply_torque`, `apply_linear_impulse` and `apply_angular_impulse`, a force "applied continuously
        during the physics step, and cleared automatically after the step is complete"; bevy_rapier 0.37's
        `ExternalForce { force, torque }` and `ExternalImpulse { impulse, torque_impulse }`; Unity's `ForceMode` and
        Godot 4's `apply_force` and `apply_impulse` families, read through their pages' summaries. PhysX, Rapier itself
        and Havok were not read.
      - **Cost:** 48 B per body and one queue; per step one read of each body's push, and a backend call only for a push
        that is not zero.
      - **Rejected:** (B), two components, as bevy_rapier splits them: two queues and two columns, and a sender of both
        sends twice. (C), impulses alone: half the storage, and the forgotten `dt` above.
      - **The mass-independent pushes,** an acceleration and a velocity change, linear and angular, as Unity's
        `ForceMode.Acceleration` and `VelocityChange` and Avian's `apply_linear_acceleration` are, are KYR-86's, built in
        its turn. The owner, on how they were first offered, "when a game first needs them": "'When a game needs them' is
        not an acceptable answer for general purpose engines and libraries just FYI. We want to provide the tools needed
        for making any game. We DO, however, want to try and follow the kama montra of 'one way to do a thing' if
        possible. With that said I agree we do not need to add everything up front as we are building features as we
        hit them." So what KYR-82's entries left to a game's first need is KYR-86's row, each item built in its turn.
  25. **Question 25, (A): `SetVelocity`'s `linear` and `angular` are each optional,** none by default, so a body's
      command holds no command until one is sent, and the module puts each part back to none once it has applied it.
      One part may be set alone, a launch pad's linear velocity keeping a crate's spin, as Jolt's `SetLinearVelocity`
      beside `SetLinearAndAngularVelocity` allows (`BodyInterface.h`).
      - **Asked back first: what "one send wins" means, and what the problem is.** Pushes add up; two velocities do not,
        so of the commands sent to one body in one step one lands, by `First`, the lowest sender's handle, the same on
        every run and platform, and each other is dropped and counted. A send lands by writing its target's component,
        which every body holds from the step it is made and which the module reads every step: two bare vectors would
        read (0, 0, 0) on a step nothing was sent and stop every body dead, and a command left in place would be applied
        again every step.
      - **The owner:** "it sounds like setting a velocity is not as accurate as setting a force since forces add up
        correctly but velocity is a win or lose situation? Probably not a major deal as typically you only have one
        thing applying a velocity to an object?" It is win or lose by its nature, which is why both are offered: a push
        for effects that combine, a velocity for "exactly this speed, now", a throw, a launch, a stop, which has one
        source, two in a step most often a game's bug. Whether a loss is logged was asked next, and is components.md §
        Decided, 2026-12-14: counted already, and printed once in a debug build.
      - **Cost:** about 32 B per body; per step one check per body.
      - **Rejected:** (B), both vectors and a flag: a sender that forgets the flag sends nothing and nothing says so, and
        one part set alone means reading the other back first. (C), two commands: the same question twice, and a second
        queue.
  - **Settled with them, for the owner to object to:**
    - **`Sum` lands by adding onto its target's component,** never in its place. Sends are made in Input, Update and
      Constraints: in its place, a push sent in Input would be replaced at Update's end before Constraints spends it,
      and one sent in Constraints, landing after the module spent its pushes, would be replaced by the next step's. A
      summed component is an accumulator its reader spends.
    - `Body` requires `Push` and `SetVelocity`, so every body takes both; a send to a static collider is dropped as
      holding none.
    - The module applies both in `moveBodies`' pass, after a teleport or a kinematic move and before the characters and
      the step, and spends them: the push zeroed, the command's parts none. Sent to a kinematic body, both are dropped
      and counted by step, which `Physics<B>` answers.
    - The backend contract gains a push and a velocity set. Jolt's adapter panics in both, as in `moveKinematic`, since
      it refuses every moving body until `@kama/jolt`'s JOLT-13: part 1's stopgap, named.

- **2026-12-14, built: KYR-82's second part, pushes and a velocity set outright** (the eighty-first session, `4d3016a`
  and `167f487`), test-first on kama 0.9.1152, as questions 24 and 25 decided. `Sum` on a whole component is built for
  it (components.md § Decided, 2026-12-14, its built entry).
  1. **The engine** (`4d3016a`):
     - **The components.** `Push { force, torque, impulse, angularImpulse }` holds four `F32Vec3` in world space, and its
       record states `"combine": "Sum"`. `SetVelocity { linear, angular }` holds an `Optional<F32Vec3>` each, none until
       sent, and its record states `"combine": "First"`. `Body` requires both, so every body takes them from the step it
       is made. A send to a static collider is counted as one to an entity holding no C.
     - **The backend contract gains two members,** each one PhysX, Rapier and Havok have, named in its header:
       - `pushBody(body, force, torque, impulse, angularImpulse)`: the force and torque are spread over the next step,
         and the impulses are applied at once;
       - `setVelocity(body, linear, angular)`: a part that is none is left as it is.
     - **`moveBodies` applies both in Constraints,** after a teleport or a kinematic move and before the characters and
       the step. The velocity is set first, then the push is applied. Then both are spent: the push is zeroed and the
       command's parts are put back to none. A body sent neither costs a check, and no backend call.
     - **Sent to a kinematic body, either is dropped** and counted by step. `Physics<B>` answers the counts,
       `pushesDropped(step:)` and `velocitiesDropped(step:)`, each counting from none at each step.
     - **Jolt's adapter panics in both, a stopgap, named,** as its `moveKinematic` does. It refuses every moving body at
       load, so neither is reached until `@kama/jolt`'s JOLT-13.
  2. **The tool** (`167f487`):
     - `Sum` is no longer refused, and is generated;
     - a sum field by field is checked at build;
     - the queue's lost `First` prints in a debug build (components.md, its built entry);
     - the `physical` fixture's backend takes pushes and velocity sets by mass from density.
  - **Settled at the step, for the owner to object to:**
    - **The velocity is set before the push is applied,** so a launch pad's velocity and a wind's push in one step both
      count, as Jolt's `SetLinearVelocity` then `AddImpulse` would. The other order would throw the push away.
    - **A dropped command counts once,** whichever of its parts it holds: a push of four parts counts one push, and a
      velocity of two parts counts one velocity.
  - **Tested:**
    - **The engine's fake backend applies both by mass from density:** an impulse as `v += J/m` at once, and a force as
      `F/m · dt` over the step. Its values are worked by hand. The `pushes` group's four cases hold:
      - a push reaching a dynamic body's backend whole, each part by its mass;
      - a push spent once applied, the backend asked nothing the next step;
      - a velocity set taking its body's velocity before the step's pushes, a part alone leaving the other, then spent;
      - a kinematic body's pushes and velocities dropped, counted by step and spent.

      The send queue's sums and lost line are components.md's. Of the 13 new cases, 12 were red on stubs: the lone
      sum was green, since a lone send is its own sum. The engine has 1,339 cases, and Jolt's adapter 32.
    - **The tool's `physical` fixture:** a sim processor, `boost`, runs on each body. At step 2 it sends two pushes,
      each an impulse of 1,000 N·s up and a force of 6,000 N along +X. At step 20 it sends a velocity of 3 m/s up. The
      cases hold that:
      - the crate's backend is asked one push, summed to 12,000 N and 2,000 N·s;
      - the crate, 1,000 kg, rises at 1.5 m/s after its fall, moves 0.2 m/s along +X, and then falls again;
      - its velocity is set once to 3 m/s up, its spin left;
      - the door, kinematic, drops the push at step 2 and the velocity at step 20, each step counted from none.

      These are 5 of the group's 44 cases. The new run was refused on the tool before, `Sum` not built.
  - **fps's web code is 626,608 B on emcc 7.0.4,** 402 B over 626,206 B, written with its reason (fps `064014a`).
    - fps holds no `Body` and sends no `Push`, so it calls none of the new code. It builds `First`'s queue, which now
      keeps the lost send, and its generated landing, which prints it in a debug build alone.
    - Measured apart, the parts do not add up: the queue's keeping is 149 B; the contract's and Jolt's two new members
      140 B, though their text is not in the wasm; `Physics<B>`'s push code 275 B, though nothing calls it; and the
      generated lines 162 B less. So the change moves how the release build is optimized and compressed, not code
      the game runs.
    - The hello cube holds its record to the byte.
  - **Mutations,** on a worktree of `b9c524f` after the push, each on the fixture of the case it proves: the 13 of the
    pushes and velocities are each caught.
    - In the engine's cases: the velocity set after the push, a push or a velocity not spent, a kinematic body pushed,
      the counts not restarted or counting any step, a velocity counted as a push, the torque or the angular velocity
      dropped, a push read as a velocity, and `moveBodies` applying nothing.
    - In the tool's `physical` fixture: `Body` requiring no `Push`, and a push landed by `First`.

    The send queue's, the tool's and the generated code's are components.md's.

- **2026-12-14, built: bodies that move, on Jolt, KYR-82's first and second parts' Jolt half** (the eighty-second
  session, kama-jolt `937859a` and `26f16d5`, and kyoten `4d7db5f`), test-first on kama 0.9.1152. Part 1's stopgap
  and part 2's are lifted: Jolt's adapter makes, moves, pushes and sets the velocity of every body the module asks for.
  1. **`@kama/jolt` 0.1.1, JOLT-13's first part** (kama-jolt `937859a`, its SPEC § Bodies), each a call of Jolt's
     `BodyInterface` under its name:
     - `moveKinematic`, `setPositionAndRotation`, `setLinearVelocity` and `setAngularVelocity`;
     - `addForce`, `addTorque`, `addImpulse` and `addAngularImpulse`, and at a point `addForceAt` and `addImpulseAt`;
     - a shape's density and a mass given, each refused when not above 0 or not finite;
     - a body's motion type read back;
     - a character's ground velocity read anew, Jolt's `UpdateGroundVelocity`, for ground a program moves.

     It has 44 new cases, every value worked by hand, and three new misuses. Its determinism scene gains moving bodies,
     and its hash is re-recorded. Its gate is green on Windows: 210 cases natively and 209 on wasm, debug and release.
     Its 37 mutations are each caught. One first survived, the contacts refreshed in place of the ground's velocity
     read, and sharpened its case: the platform taken from under the walker is still its ground.
     The motion changed at run time is its JOLT-14, KYR-86's package half. Its last JOLT-13 item, object layers by
     group and mask, opens with part 4's question.
     - **Not yet published:** `physics_jolt` names `^0.1.1`, the override standing in until it is, as `@kama/graphics`
       `^0.2.0` does, and no lock records it.
  2. **Jolt's adapter on it** (kyoten `4d7db5f`):
     - `addMoving` makes a dynamic or kinematic body in Jolt's moving layer, meeting both, its shape carrying
       `BodyShape`'s density. It is refused as `Shape` for a density not above 0 or not finite, and as `BodyLimit`
       when Jolt holds its bodies. Jolt's adapter answers `Motion` no more, and the contract keeps it for a backend
       that moves no body of a motion.
     - `moveKinematic` is Jolt's `MoveKinematic`, so a kinematic body pushes what is in its way.
     - `placeBody` is Jolt's `SetPositionAndRotation`, which wakes the body.
     - `pushBody` gives Jolt each part only when it is not zero.
     - `setVelocity` sets each part given.
     - Every panic is gone.
  - **Settled at the step, for the owner to object to:**
    - **A part of a push that is zero is not sent to Jolt,** since Jolt's `AddForce` and the rest wake a sleeping body
      whatever they add: a body sent nothing stays asleep, and a part not sent costs no call.
    - **A body that moves is in Jolt's moving layer, which meets both,** as a character is, until part 4's named
      layers.
    - **The adapter does not call `updateCharacterGroundVelocity`.** Kinematic bodies are moved before characters
      (part 1's order), so a character's move reads its platform's velocity of this step. On ground the step itself
      moves, a dynamic body, `CharacterGround.groundVelocity` is the one from before the step, a step old when the game
      reads it. Reading it anew after the step, which Jolt's header offers "if the ground body has moved / changed
      velocity", means writing `CharacterGround` after the step: an item of KYR-86's, in its turn.
  - **Tested:** Jolt's adapter has 47 cases, 15 more:
    - a dynamic and a kinematic body added, one past Jolt's bodies refused as `BodyLimit`, replacing part 1's two
      refused as `Motion`;
    - each density not above 0 or not finite refused as `Shape`, holding no room;
    - on the contract, each value worked by hand:
      - a push's impulses, 1 m/s and 1 rad/s by mass and inertia from density;
      - its force, 0.1 m/s over the step less damping, and its torque, 1 rad/s, then both spent;
      - a kinematic move at the velocity that takes it there;
      - each part of a velocity set alone;
      - a body placed;
      - a push of nothing leaving a sleeping body asleep, where a torque alone wakes it;
    - through kyoten's `Physics<Jolt>`, a floor, a crate and a kinematic door sliding at 1 m/s:
      - the crate dropped onto the floor;
      - a push sent to it reaching Jolt by its mass and spent;
      - a velocity sent to it set;
      - the door following its entity;
      - the run's hash, `BODIES_HASH`, recorded and held twice in one program.

    The walk's `WALK_HASH` holds unchanged.
  - **The adapter's 22 mutations,** on a worktree of `a42010d` after the push, are each caught, one after its case
    was sharpened (`1635ef5`). A torque sent as an angular impulse survived, since the one case sending a torque asked
    only that it woke a sleeper. The force push now carries 5,000 N·m about X on the 500 kg cube, whose inertia is
    83.3 kg·m² about every axis: 1 rad/s over the step less damping, where as an impulse it is 60 rad/s at once,
    which Jolt caps at 0.25π·60, about 47.1 rad/s. On the sharpened case the survivor and the two mutations sending
    no force or no torque are each red.
  - **fps's web code is 626,839 B on emcc 7.0.4,** 231 B over 626,608 B, all of it wasm, written with its reason (fps
    `4e009bc`). fps holds no `Body` and sends no `Push` or `SetVelocity`, so it runs none of the new code. What grows is
    Jolt's adapter's five members, Jolt's calls where each refused or panicked, linked into every game on Jolt. The
    hello cube links no physics, and nothing it builds changed.

- **2026-12-14, the owner: question 27, (B), collision layers with no fixed count** (the eighty-second session, asked
  in full in the chat once JOLT-13's first part was built). The owner asked for the peers checked again ("I would like
  as many as reasonably possible... I think your recommended option B is that answer? 64?"). They were read at source,
  and offered no fixed count against 64: "I will take your rec".
  27. **Question 27, (B), with no fixed count:** a game names as many layers as it needs.
      - **How:** `@kama/jolt` gives each distinct pair of sets a program uses, the layers a body is in and those it
        meets, one of Jolt's object layers. It keeps one bit for each pair of them, which a pair filter of its own, in
        the seam, reads. So a test of two bodies costs one bit read at any count, as Jolt's own
        `ObjectLayerPairFilterTable::ShouldCollide` does (read at source).
      - **The rule:** two bodies meet when each one's layers share one with the other's. It is Jolt's mask filter's
        rule, Avian's, Rapier's default and Box2D v3's `b2ShouldFiltersCollide`.
      - **Layers at run time:** a pair of sets is added between steps, so a collider's layers may change while the
        game runs.
      - **Question 20's table form is the same mechanism:** a layer whose row names the layers it meets.
      - **The problem it answers:** question 20 put both forms on Jolt's mask filter, its count measured when built:
        16. Jolt's object layer is 16 or 32 bits (`ObjectLayer.h`), and the mask filter splits it in half
        (`ObjectLayerPairFilterMask.h`, `cNumBits = JPH_OBJECT_LAYER_BITS / 2`).
      - **Peers, read at source:**
        - Box2D v3 holds 64 (`uint64_t categoryBits; uint64_t maskBits;`).
        - Godot 4 holds 32 ("Collision layer number must be between 1 and 32 inclusive.").
        - Avian holds 32 (`LayerMask(pub u32)`, "a total of 32 layers").
        - Rapier holds 32 (`Group: u32`, "up to 32 groups").
        - Unity Physics and Havok for Unity hold 32 (`public uint BelongsTo`, `public uint CollidesWith`).
        - Bullet holds 32 (`int m_collisionFilterGroup`).
        - Unreal holds 18 custom channels ("You can have up to 18 Custom Object Response Channels or Custom Trace
          Response Channels.").
        - PhysX 5 holds 128 bits in four `PxU32` words, read by a program's own filter shader.
        - Unity's built-in count is not stated on the pages read: its layers run to 31, the last the Editor's.
      - **Cost:** the table grows with the square of the distinct pairs of sets in use, not with the layers named:
        about 1.25 KB at 100 pairs and 125 KB at 1,000. A set is one word per 64 layers. kyoten's root records name
        every layer, so its sets are sized at build, and a game naming 64 or fewer pays one word.
      - **Rejected:**
        - (A), Jolt's mask filter: 16 layers, half the peers'.
        - (B) capped at 64, Box2D v3's count: simpler, but a limit a game can reach.
        - (C), kyoten filling Jolt's table filter at load: it cannot change once Jolt's system is made.
      - **A set is kama's `std::collections::BitSet`.** It answers neither whether two sets share a bit nor equality
        and hashing (KAMA_GAPS.md, KY-86). So the binding works around both when a pair of sets is first used: a
        stopgap, named. **Not built so** (the eighty-third session, 2026-12-14): kama's KR-537, KY-86's fix, was under
        way on the Windows box, so the owner chose part 3 first and the layers on the kama that lands it, bumped to as a
        commit of its own, with no workaround ("A (Recommended)").

- **2026-12-14, the owner: question 28, (A), a relative child's world place is current wherever it is read** (the
  eighty-third session, asked in full in the chat as KYR-82's part 3 was laid out from the code). The owner asked back
  three times: "isn't a processor just code? how would it know what reads?"; "The entire point of a 'relative
  transform' is to store relative position so it sounds a bit useless to not have access to what it is relative to
  easily?"; and whether "every data-oriented engine works the way kyoten does" was said from memory or from a survey,
  and whether (A) is the production answer. It had been said from memory, and too broadly: the peers below were then
  read, and the answer corrected. Then: "I'll go with your rec".
  28. **Question 28, (A): a read is always current.** Before each processor given a relative child's transform, the
      generated step composes the chains given to it that moved since they were last composed, parents first, and the
      end-of-step pass stays, for what draws. So `world()` answers the place a child's chain has when the processor
      runs, in every phase. Question 23's kinematic body follows the place its chain composes this step by the same
      rule, and nothing in the tool names physics.
      - **How the tool knows what reads:** from each processor's parameters, read from kama at build, as it already
        schedules processors and refuses conflicting ones. It knows what a processor is given, not whether its code
        calls `world()`. So one given a child that reads only `relative()` pays a composition it did not need: time,
        never a wrong answer.
      - **Why a component cannot compose itself, as Godot's node does:** `ChildOf` holds its parent's handle
        (components.md § Decided, 2026-12-10), but the parent's row is in another table, at a slot that moves as rows
        come and go, found through the world's lookup alone. A component is a plain value and holds no world, since
        kyoten has no global state (AGENTS.kyoten.md § Rules). A Godot node holds a pointer to its parent, since nodes
        never move in memory. The generated step holds the world, so it composes.
      - **Peers, read at source on 2026-12-14:**
        - Godot 4 composes lazily on read: `get_global_transform()` recomputes from its parent when its dirty flag is
          set (`if (dirty & DIRTY_GLOBAL_TRANSFORM) { new_global = data.parent->get_global_transform() *
          data.local_transform; }`), and `_propagate_transform_changed` sets the flag down the tree
          (`scene/3d/node_3d.cpp`).
        - Bevy composes once a frame, in `PostUpdate` (`TransformSystems::Propagate`, `bevy_transform/src/plugins.rs`):
          "If you update the Transform of an entity in this schedule or after, you will notice a 1 frame lag before the
          GlobalTransform is updated." Its `Transform` holds no parent; `ChildOf` does. Its `TransformHelper` is a
          "System parameter for computing up-to-date GlobalTransforms", walking `ChildOf` (`helper.rs`).
        - Unity Entities 1.3: "Once per frame, the TransformSystemGroup updates", and "The LocalToWorld component value
          might be out of date or invalid while the SimulationSystemGroup is running." Its
          `TransformHelpers.ComputeWorldTransformMatrix` is for "an accurate, up-to-date world transform for simulation
          purposes", "an expensive operation, so use it carefully" (its manual's transforms pages).
        - flecs' `flecs-systems-transform` composes each entity under its parent's matrix in one system, in its
          `OnValidate` phase (`src/main.c`).
        - Avian works around Bevy's lag for physics alone: `propagate_before_physics`, true by default, "Transform is
          propagated before stepping physics to ensure that GlobalTransform is up-to-date"
          (`src/physics_transform/mod.rs`).
        - Unity's GameObjects and Unreal were not read: their source is not public, and Unreal's API pages read empty.

        So Bevy and Unity Entities read stale by default and offer a current read an author must know to ask for;
        Godot is current by default. (A) is current by default, with no second read to know of.
      - **Cost:** a pass before each processor given a child, which the tool leaves out where no processor wrote a
        transform since the pass before, known from the schedule. Within a pass, a chunk nothing wrote this step costs
        one check, and a moved child one composition.
      - **What it changes:** components.md § Decided, 2026-12-07's "The engine refreshes the cache at a step's end"
        becomes "before each processor given it, and at a step's end"; a pointer is on that line.
      - **Rejected:** (B), a processor asking in its record, Avian's form made general: nothing where nobody asks, but
        a module that forgets reads a place a step old, and nothing says so. (C), the tool composing before `moveBodies`
        alone: the generator naming physics, which the owner ruled out on 2026-12-07 ("Physics is just a particular
        type of constraint so I don't know if we can hard code that concept").

- **2026-12-14, built: KYR-82's third part, kinematic bodies on relative children, and question 28's current read**
  (the eighty-third session, `de1b3ea`), test-first on kama 0.9.1152, as questions 23 and 28 decided.
  1. **The engine:**
     - **`Body` requires `kyoten::world::Transform`,** either kind, as `Collider` and `Mesh` do.
     - **`Transform` gains `cuts()`,** how many times its chain's root has been placed: a world transform's own count,
       and a relative child's its root's as its place was last composed. `RelativeTransform` keeps it beside its place,
       and `placeChild` takes it (`cuts:`).
     - **`addBody` and `moveBodies` take `const Transform`,** and hand `Physics<B>` the entity's world place and cut
       count. A body's box is half its place's scale on each side and its rotation the place's nearest fit, as a
       collider's are. A cut count other than the one the body last followed is a teleport, and the body is placed at
       once; otherwise it is moved kinematically.
     - **`readChildBodies`,** in Constraints after `readBodies`, writes each relative body's `BodyMotion` through
       `Physics<B>.readMotion`, its place left to its chain. `readBodies` writes a world-placed body's transform as
       before.
  2. **The tool:**
     - **Question 28's passes.** Before each processor given a relative child's place, by `Transform`,
       `RelativeTransform` or a live read of the relative kind, the generated step calls `pass_place` over the chains
       given to it that a processor before it left stale, parents first. Each set of families is numbered, and
       `chains: 0`, every chain, is the step's end's. The tool walks the step's phases in their order, from the
       parameters alone:
       - a writer of a family's transform leaves stale each relative family at or below it, known from the prefab tree
         by member path, since no processor writes a link;
       - a sent kind of transform lands at its phase's end, and leaves stale each relative family at or below one that
         holds that kind;
       - a group run more than once starts with what any of its members leaves stale, since a later member's write
         reaches an earlier one at the next round;
       - a pass leaves clean what it composes, and each step starts with every chain composed.
     - **`place_above` gives its ancestor's cut count,** which `pass_place` hands `placeChild`. The loader hands 0: a
       tree's root is made from a prefab value, and never placed before its children are made.
     - **The refusals.** A collider on a relative child whose chain moves is refused naming a kinematic body as its fix,
       as one on a world transform is. A dynamic `Body` on a relative child is refused at build, naming the fix: make it
       kinematic, or hold `WorldTransform` in its place. Its motion is read as the loader lays it, a variant's over its
       base's, and dynamic where none is written, `Body`'s default.
  - **Settled at the step, for the owner to object to:**
    - **A relative child carries its root's cut count,** so a root's teleport places a kinematic body on its chain at
      once, as the extract draws the chain cut (components.md § Decided, 2026-12-09, question 4).
    - **A body on a relative child takes its place's nearest rotation,** as a collider does: under a parent's
      non-uniform scale and a turn, a chain shears, which a rigid box cannot hold.
    - **A processor that writes a relative child's own value** (`ref RelativeTransform`, `Transform t`) is preceded by a
      pass too, since its code may read `world()` before it writes.
    - **A pass composes what is stale among the chains given,** not every one: the `children` fixture's `slideChild`
      is preceded by a pass over the boom its crane turned in Update, and no other.
  - **Tested:**
    - **The engine, on the fake backend,** 1,343 cases, each new one red on stubs first:
      - `Transform`'s `cuts()`, a world transform's own and a relative child's its root's as last composed, kept by its
        blend;
      - a kinematic hand on an arm, made at its chain's world place, half its place's scale on each side, turned as the
        arm turns it;
      - moved over the step to where its chain puts it after the arm turns again, its motion the velocity that took it
        there, its own value untouched;
      - put at once where its root's teleport took its chain, once, and then still and asleep.

      Jolt's adapter's 47 cases hold, `BODIES_HASH` unchanged with a body's rotation taken from its place.
    - **The tool's `children` fixture,** 40 cases, 7 new, each red on stubs first. Each read prints its step, so one
      taken before its chain was composed reads the step before's place:
      - a reader in Update through the interface, after the roots' movers, reads a grandchild under its parent's place
        of this step, and a teleported root's cut count through a relative parent;
      - a reader of the relative kind in Constraints reads a child under a parent whose own value moved before it;
      - a live read of the relative kind reads a place moved this step, of an entity the reader does not run on;
      - a group's reader, run twice, reads its chain as the group's later member moved it in the round before;
      - a root raised by a place it sends itself in Update is read under that place in Constraints;
      - a pass precedes each processor given a child's place, and none precedes one given none.
    - **The tool's `physical` fixture,** 51 cases, each new one red on stubs first:
      - the door's kinematic knob is made at load at its chain's place, and at step 1 is moved to the place its chain
        composes, (-4.483, 1.25, 0) m, the door slid 1/60 m, never to the step before's;
      - its motion is read after the step, 1 m/s along +X;
      - a pass precedes `moveBodies`;
      - each moving relative collider's refusal names a kinematic body;
      - a dynamic body on a relative child is refused, by `Body`'s default and by a variant laid over a kinematic base;
      - a kinematic body on a relative child is not.

      The tool's whole suite, 585 cases natively in debug, holds.
  - **fps's web code is 626,821 B on emcc 7.0.4,** 18 B under 626,839 B, all of it wasm, written with its reason (fps
    `2bba424`). Its head, its one relative child, is read live by `tilt` before anything writes a transform in the step,
    and fps holds no body, so no pass precedes a processor: what changes is the end-of-step pass's shape and the cut
    count. The hello cube's is 359,616 B, 32 B under 359,648 B, written with its reason: it holds no relative child,
    its generated code is the same bytes, and `transform.kama` alone moves it, measured apart on a worktree of
    `524d153`, so the optimizer's layout.
  - **Mutations: 43 of 43 caught** (the eighty-fourth session, on worktrees of `de1b3ea`, on kama 0.9.1152), each on
    the fixture of the case it proves: the engine's 17, and the tool's 19 on `children` and 7 on `physical`. Two first
    survived:
    - **E13, a child body's angular motion left unread:** the fake backend gave a kinematic move no turn rate. It now
      sets the one that turns the body to its target over the step, as Jolt's `MoveKinematic` does, and both kinematic
      cases read it (`c025255`). The fake never turning is caught by both.
    - **T19, the step's end pass composing set 1 alone:** `children` has one set, and it holds every family, since
      its live reader of the relative kind is given them all. Run on `live`, which has no set, it is caught by the case
      of a child placed at the step's end.

    `sitsBelow` always true, run to confirm the reading, survives: it composes more chains than are needed, which
    gives the same place. The other five read as equivalent were not run.

- **2026-12-15, the owner: question 29, (A), each object layer names its broad-phase tree** (the eighty-fourth session,
  asked in full in the chat as JOLT-13's layers were laid out from `@kama/jolt`'s code). The owner asked first for the
  context ("I don't understand your question 29... can you give better context? What peers did you check as well?"),
  then how many trees is too many ("what is the ideal balance?"), noting kyoten's zone grid; then: "kama jolt should
  basically be a wrapper around jolt and give the more customized control for those things that want to use it ( like
  an engine such as kyoten ) and kyoten would choose the optimal choice from the data given", and, once the tree count
  was measured, "Sounds like your recommendations here are what we will go with for now".
  29. **Question 29, (A): a tree is named with each pair of sets.** `@kama/jolt` takes how many trees (Jolt's
      broad-phase layers) a system has when it is made, since Jolt makes them once, and each distinct groups, meets
      and tree a program asks for is one of Jolt's object layers, so two that collide alike may sort into different
      trees. The binding gives a tree no meaning; the program does. kyoten's Jolt adapter names Jolt's two, as today:
      the static tree for a collider with no body, the moving tree for a body, and asks again when a body's motion
      changes (JOLT-14), as Godot's Jolt module moves a body when its mode changes. A game never names a tree.
      - **Why:** Jolt sorts a body into a tree by its object layer alone (`GetBroadPhaseLayer(ObjectLayer)`), so a wall
        and a sliding door with the same collision layers would otherwise share one. `@kama/jolt` is a general binding:
        it keeps Jolt's control, as its table form's `Layers.assign` does, and the engine on it chooses.
      - **Peers, read at source on 2026-12-14 and 2026-12-15:**
        - Jolt: the trees a program asks for, up to 256, named for each object layer; "at least 2" and "only a few"
          (`Docs/Architecture.md`); its samples' five, non-moving, moving, debris, sensor and unused
          (`Samples/Layers.h`).
        - Godot's Jolt module: five, chosen by the body's mode: static, static big, dynamic, and two kinds of area. A
          static body 1,000 m or more along an axis is big, "completely arbitrary, and mostly just needs to capture
          `WorldBoundaryShape3D`" (`jolt_shaped_object_3d.cpp`).
        - Godot's own physics: two, `TREE_STATIC` and `TREE_DYNAMIC`, a body's `p_static` choosing, and `set_static`
          moving it (`godot_broad_phase_3d_bvh.cpp`).
        - PhysX 5: two query structures, since "There are usually a lot more static actors than dynamic actors in a
          scene, so they are stored in a separate structure" (`PxSceneQueryDesc.h`), chosen by the actor's class; the
          program picks each one's kind and the broad-phase algorithm.
        - Unity Physics: two, `StaticTree` and `DynamicTree` (`Broadphase.cs`). Box2D v3: "One tree for each body
          type", three. Bullet's `btDbvtBroadphase`: two, a proxy moved to the fixed one once still. Rapier: one
          (`BroadPhaseBvh`'s `tree: Bvh`).
        - Not read: Unity's built-in split, which its manual does not state; Unreal's Chaos, whose source needs an
          account and whose public physics and collision pages say nothing of trees; Havok, closed.

        So every engine a game is written on picks a body's tree itself, from whether it moves. Jolt, a library for
        engines, asks the program, and Godot answers from the body's mode, as (A) has kyoten's adapter do.
      - **What a tree costs,** in Jolt's `BroadPhaseQuadTree.cpp`: a step's pair search and each query walk every tree
        a layer may meet (`tree.HasBodies() && inObjectVsBroadPhaseLayerFilter.ShouldCollide(...)`) and skip any other
        for that check; only a tree a change made dirty is rebuilt.
      - **Measured** (a probe on `@kama/jolt` `5047227`, kama 0.9.1165, natively at `--release` on the Windows box, one
        worker thread, the best of seven runs: 20,000 static boxes in a 200 m square, 3,000 crates dropped on them, 180
        steps at 60 Hz, then 20,000 rays down; a step's run varies about ±10%):

        | Trees | 180 steps | 20,000 rays |
        |---|---|---|
        | 1, static and moving together | 367 ms | 12.8 ms |
        | 2, Jolt's: static and moving | 376 ms | 12.9 ms |
        | 33, the static bodies dealt round-robin over 32, each walked | 522 ms | 64.0 ms |
        | 65, the static bodies dealt by area over 8×8 cells, as zones would deal them | 428 ms | 29.8 ms |

        Each tree a ray must walk costs it about 80 ns, and a tree whose bounds a ray or a body misses is turned away
        at its root. So the cost is the trees a body or a query must walk, not their count: as few as are walked
        together, Jolt's two, and another only for a group most bodies and queries skip. Zones are not trees, since
        each tree is already spatial. One tree and two cost alike here: Jolt rebuilds only the parts of a tree that
        changed (`QuadTree.h`). The owner: "Your example is likely not equivalent to real games, but it does help give
        us guidance."
      - **With it** (the owner: "your batching point is a good call"):
        - **A zone's bodies enter and leave physics in one batch,** Jolt's `AddBodiesPrepare`, which "can be done on a
          background thread", `AddBodiesFinalize`, which "atomically adds all bodies", `AddBodiesAbort`, "useful when
          streaming in level sections and the player decides to go the other way", and `RemoveBodies`
          (`BodyInterface.h`, `Docs/Architecture.md`: "Always use the batch adding functions when possible!"):
          `@kama/jolt`'s JOLT-15, used by KYR-61's streaming.
        - **Trees beyond Jolt's two are kyoten's to choose from the records,** a group most bodies never meet, as
          Jolt's debris, and a static body far larger than the rest, as Godot's, each measured on a game's scene
          before it is added: KYR-89.
        - **A table layer from `Layers.create` is group *i*,** its row what it meets, so the table and the sets are one
          mechanism, and a query names the groups it meets.
      - **Rejected:** (B), trees by group, Jolt's `BroadPhaseLayerInterfaceMask`: a tree tied to collision groups, so a
        wall and a door in one group share it unless a game splits its groups by motion. (C), the binding choosing by
        motion: simplest to call, but every program on `@kama/jolt` held to two trees.

- **2026-12-15, the owner's direction for KYR-61: the frame's centre moves only past a margin, Jolt stays in single
  precision, and far groups run simulations of their own** (the eighty-fourth session, in the chat after question 29;
  not yet a numbered question, each part asked in full when KYR-61 is laid out). The owner asked how zones square with
  Jolt's advice at space scale ("Zones in kyoten are our answer to massive worlds... I suppose the centering is what
  fixes our physics and causes us not to require multiple simulations?") and whether a world seen far away, a planet
  blasted in the distance, wants a simulation of its own. Zones keep kyoten's own positions exact anywhere; Jolt sees
  one `float32` frame, accurate "within roughly 5 km from the origin" (`Docs/Architecture.md`), and centring keeps that
  frame local, so each simulation is what Jolt advises at space scale: "split the universe into multiple PhysicsSystems
  and keep objects in each PhysicsSystem close to the origin". What zones do not answer is speed and turning: Jolt
  "stores velocities in floats" and tracks rotations in floats, and advises a frame that moves with a fast ship and a
  planet static in its own system.
  - **The centre moves only past a margin:** "there would be a buffer distance so you can't just go between a zone back
    and forward and trigger the recenter. You would have to go in X distance and then back X distance to trigger which
    wuold make the ping pong impossible given a good X distance." components.md § Decided, 2026-11-07, question 9, item
    6, rebased the frame "as its centre zone changes": with 64 m zones a runner at 10 m/s would cross one every 6.4 s,
    and Jolt has no origin shift (`PhysicsSystem.h` and `BodyInterface.h`, read whole), so each move sets every body's
    place and rebuilds the trees it dirties. The move is a whole number of zones, at a step boundary, the same on every
    machine.
  - **Jolt stays in single precision:** "the 32 bit jolt probably still makes sense". Its double build is "5-10% slower"
    (`Docs/Architecture.md`).
  - **Far groups run simulations of their own:** "one simulation per group could be something we lean on in some way
    the game chooses", as question 9 proposed ("a server keeps one cluster per group of nearby players"). Split screen
    with two players far apart runs two ("could need to run 2 in that case for 2 player split screen?"). What is only
    seen far away is drawn, not simulated: a view loads drawn-only layers by rings, drawn relative to its camera's zone.
    A far event a game simulates, a planet blasted in the distance, is a group of its own and at its own scale, since
    Jolt is tuned for dynamic objects "in the order [0.1, 10] meters long" at "[0, 500] m/s", and static ones "[0.1,
    2000] meter long": "consider scaling the objects before passing them on to the physics simulation".
  - **Open, for KYR-61:** X's default, measured; how groups form, proposed: around streaming sources, which a game
    places (a player, a camera watched in the game, a blast), nearby ones sharing a simulation, with a gap between the
    distance that merges two groups and the one that splits them, so a pair at the line does neither each step, and a
    merge one batch add; and several simulations on one thread pool, which joltc allows (`JPH_PhysicsSystem_Update`
    takes the job system at each step) and `@kama/jolt` does not yet, since it makes a pool for each system.
  - **The owner's note for massive games (2026-12-16):** a space game sees worlds far past every ring, since one grid's
    rings reach only its zones times its rings (on 64 m zones, rings 2 to 6, components.md's far silhouettes, end about
    400 m out), and components.md § Decided, 2026-11-06, choice 3, puts every LOD band on that one grid. "The space
    shooter could either change the units OR perhaps kyoten can allow games to designative "macro" zones or something
    that would keep a zone in low LOD for much farther than the rings. These would likely be mini simulations at lower
    LOD as well." It can also be faked inside the rings with low-detail objects, and "you can't simulate the entire
    universe at once" either way. Laid out with KYR-61, its peers read then: Unreal gives each HLOD layer a grid of its
    own, with its own cell size and loading range.

- **2026-12-16, built: object layers by group and mask, JOLT-13's last part, and kyoten on it** (the eighty-fifth
  session, kama-jolt `f0346f4`, `e6cccb1` and `6ca3ed9`, fps `882fb23`), test-first on kama 0.9.1165. Questions 27 and
  29's package half: each distinct groups, mask and tree a program asks for is one of Jolt's object layers, with no
  fixed count, a pair of them read by one bit.
  1. **`@kama/jolt` 0.1.1, JOLT-13's last part** (kama-jolt `e6cccb1`, its SPEC § Layers, § Bodies, § Characters and
     § Queries):
     - `PhysicsSystem.objectLayerFor(groups, mask, broadPhaseLayer)` answers the layer of bodies in `groups` that meet
       those in the groups of `mask`, sorted into that tree, added between steps if the system lacks it. The same three
       always answer the same layer, through a `Map` keyed by kama's `BitSet` equality and hashing (KR-537), so two sets
       are equal by their bits whatever their room. Two layers meet when each one's groups share one with the other's
       mask, Jolt's mask rule.
     - **Every system's layers live in the seam's own table,** which Jolt reads through three objects of the seam's in
       place of joltc's tables: a byte for each layer's tree, a bit for each pair in the matrix's lower half, as Jolt's
       `ObjectLayerPairFilterTable` keeps it, so no bit moves as the table grows, and the trees each layer meets.
       `Layers`' table layer i is the system's layer i, in group i, meeting its row, so every id a program used is
       unchanged, and the determinism scene's hash held.
     - **A layer is kept for the system's life,** never freed or renumbered, as Godot's Jolt module keeps its own
       (`modules/jolt_physics/spaces/jolt_layers.cpp`, read at source: each distinct pair of collision layer and mask
       an object layer of its own, at most 8,192).
     - Read back: `objectLayerCount`, `collides` and `broadPhaseLayerOf`. Moved while the game runs: `setObjectLayer`
       and `objectLayer`, Jolt's `SetObjectLayer`, which sorts the body into its new layer's tree, and
       `GetObjectLayer`; and `setCharacterObjectLayer`, since the binding hands Jolt a character's layer at each update.
     - `QueryFilter.ofGroups(groups)` meets the bodies whose groups share one with `groups`, whatever their mask, since
       Jolt has no query filter for a group mask: the system finds their layers from a list it keeps for each group.
     - `Layers.create` takes no object layer, for a system whose layers are all by sets.
     - **With it, a fix** (kama-jolt `f0346f4`): a system's trees are 1 to 254, Jolt's own bound
       (`BroadPhaseQuadTree.cpp`'s `JPH_ASSERT(mNumLayers < cBroadPhaseLayerInvalid)`, 0xff, over a loop on a `uint8`).
       `Layers.create` took up to 256, and 256 ended a program before its first step returned ("QuadTree: Out of
       nodes!").

     It has 38 new cases, red first through kama check's refusal of each missing call, every value worked by hand,
     and five new misuses, one in place of `layers-none`, whose panic is gone. Natively in debug on Windows: 248 cases
     and 22 misuses.
  2. **Measured** natively at `--release` on the Windows box, one worker thread, on question 29's scene (20,000 static
     boxes, 3,000 crates, 180 steps, 20,000 rays), each run twice, alternated:

     | Trees | joltc's tables, 180 steps | the seam's, 180 steps |
     |---|---|---|
     | 1, static and moving together | 364 and 328 ms | 352 and 363 ms |
     | 2, Jolt's | 325 and 328 ms | 324 and 341 ms |

     20,000 rays took 12.4 to 12.8 ms on both, so the seam's table costs what joltc's did, within a run's noise.
     Queries by groups, first found by testing every layer at each query, took 20,000 rays over one group 25.8 ms at
     1,000 layers and 214 ms at 8,192, against 8.6 ms over a set; the list kept for each group holds them at 9.9 and
     10.7 ms. Adding layers grows with their square: 1,000 in about 2 ms, 8,192 in about 0.8 s.
  3. **kyoten on it** (`.siblings`' kama-jolt at `6ca3ed9`): Jolt's adapter is unchanged, its `Layers.movingAndStatic()`
     now registered in the seam's table. Natively in debug physics_jolt's 47 cases passed, `WALK_HASH` and `BODIES_HASH`
     held, and the tool's thirteen groups, 648 cases.
  - **The 45 mutations,** on a worktree of `e6cccb1` after the push, the seam's C++ among them, are each caught but one
    shown equivalent. Two first survived and sharpened the cases (kama-jolt `6ca3ed9`): the pair matrix's rows a fixed 8
    bits wide, which no case read over more than a few layers, now caught by forty layers' every pair read back both
    ways; and an earlier layer never learning a later one's tree, now caught by a ball whose layer was asked for before
    its floor's, in another tree. Shown equivalent: every layer meeting every tree, which walks trees a layer's bodies
    cannot meet, the pair filter refusing each pair found there.
  - **fps's web code is 645,123 B on emcc 7.0.4,** 2,843 B over 642,280 B, the wasm 2,859 B more and the JS 16 B less, written with its reason (fps `882fb23`): Jolt's seam
    is linked into every game on Jolt. The hello cube links no physics.
  - **Not yet published:** `physics_jolt` names `^0.1.1`, the override standing in until it is.
  - **Next:** KYR-82's part 4, named layers in kyoten, its questions 30 to 32 asked in full in the chat.

- **2026-12-16, the owner: questions 30 to 32, each (A), named layers in kyoten** (the eighty-fifth session, asked in
  full in the chat as KYR-82's part 4 was laid out from the code, JOLT-13's object layers built). The owner: "All your
  recommendations sound good", and of question 31: "The only thing I'm hesitant on is the "Default" as I like to be
  explicit but if we have good ways to query what is on Default and fix things if they need to move that probably
  isn't bad."
  30. **Question 30, (A): a body's layers are a component of their own, `CollisionLayers`,** on the entity that holds
      the body, beside its `Collider` or its `Character`. A record writes one layer, `"CollisionLayers": { "layer":
      "Enemy" }`, which meets what its row in the root records' table says, or the layers the body is in and those it
      meets, `{ "in": ["Enemy", "HitBox"], "meets": ["Shot"] }`: question 20's two forms, one mechanism. The entity
      holds 4 bytes, the number of one of the game's layer sets, and the physics world holds each set once. A child
      shape that names layers is refused at build, naming its body.
      - **Narrowed 2026-12-17** (questions 35 and 36, each (A)): a body names one collision layer, the per-body form
        dropped, and the component is `CollisionLayer`, written `{ "name": "Enemy" }`.
      - **Why:** kyoten's components are plain values (`type value`), so an entity cannot hold a `BitSet`, and question
        27 decided against a fixed count of layers. Jolt gives a layer to a body, never to one of its shapes, so part
        5's compound has its body's layers. One component serves both kinds of body, where fields would put layers in
        two places and question 32's send would need two kinds.
      - **Peers, read at source this session:** Unity, one `layer` on each GameObject, and a collider's
        `includeLayers` and `excludeLayers`; Godot, `collision_layer` and `collision_mask` on the body; Unreal, an object
        type and a response to each channel, or a preset the component names, the shape of (A); Avian and bevy_rapier,
        a component of 32-bit memberships and filters.
      - **Rejected:** (B), fields on `Collider` and on `Character`; (C), the sets' bits in the component, a count
        fixed.
  31. **Question 31, (A): every game has a layer named `Default`, group 0, listed first,** as Unity's layer 0
      "Default" and Avian's reserved first layer are. A body that names no layer is in `Default`, and meets what
      `Default`'s row in the table says. With no table, `Default` meets `Default`, so a game that names no layer runs
      as it does now. A game gives `Default` a row as it gives any other layer.
      - **The owner's condition, built with part 4: what is on `Default` can be seen, and moved.** `kyoten layers
        <game>/kama.json` prints each layer set the game's content names, `Default`'s first, with every record and
        prefab whose body is in it, by its file and its entity, the sets numbered as the loader numbers them. A body
        is moved by writing its record's `CollisionLayers`, or while the game runs by question 32's send. The
        listing reads the records alone, as `kyoten check` does, so it answers before a build. Since 2026-12-17 it
        is `kyoten collision-layers`, listing each collision layer's bodies (questions 35 and 36).
      - **Why:** a game that names no layer runs as today, and a library's prefabs, which cannot know a game's layer
        names, land in a layer every game has, which the listing then shows.
      - **Rejected:** (B), refused at build once a game names layers: explicit, but every prefab must be edited, a
        library's too; (C), a default the root records name: one more setting, and a library's prefabs land wherever
        each game chose.
  32. **Question 32, (A): a body's layers change by a send, `SetLayers`,** one winning by `First`, applied at the next
      Constraints, before the step, as `SetVelocity` is (question 25). The module writes `CollisionLayers` with it,
      and Jolt's adapter moves the body between steps (`@kama/jolt`'s `setObjectLayer`, or `setCharacterObjectLayer`
      for a character). What a game sends is a set its content names, as a record's `"becomes": { "layer": "Debris"
      }` that the game's own processor reads, so layer names stay in the records.
      - **Why:** the send pattern already built, and no read of every body each step. kyoten has no change detection,
        which Avian's and bevy_rapier's plain case, the component written in place, relies on
        (`Changed<CollisionGroups>`).
      - **With it:** a set no content names, built from names while the game runs, which every peer allows within its
        fixed count, joins KYR-86's row, in its turn. *Removed 2026-12-17 by question 35: a body is sent a collision
        layer the matrix names, and KYR-86 holds Unity's per-collider adjustment in its place.*
      - **Rejected:** (B), the game writing `CollisionLayers`, each body read each step; (C), changes left whole to
        KYR-86.
  - **Settled on the way, for the owner to object to:**
    - A layer's number is its place in the root records' list, and each set is numbered in content order, the same on
      every platform. *Superseded 2026-12-17 by question 35: a body's number is its collision layer's.*
    - A pair written once in the table meets, whichever layer's row holds it, as Unity's matrix has one checkbox a pair
      and Jolt's `EnableCollision(a, b)` sets both directions.
    - A misspelt layer name is refused at build and at load in the same words, as a `Handle`'s path is.
    - The backend contract's add calls take the set's number, and the backend is handed the game's sets when the
      physics world is made. Jolt's adapter asks `objectLayerFor` once for each set and tree: the static tree for a
      collider with no body, the moving tree for a body or a character (question 29).
    - A ray that names layers comes with kyoten's ray query contract, which KYR-65's hitscan needs; kyoten has no ray
      query yet.
- **2026-12-16, the owner: questions 33 and 34, each (A), a value hook run where a send is delivered, and the names of a
  send, its read and the hooks** (the eighty-sixth session, asked in full in the chat as part 4 was laid out from the
  code). The owner, of the names first proposed: "onAdd and onRemove are better than onGain and onLose. onLand should
  probably be something like onValueChanged or onValueRecieved ( send and recieve )... Send should be more explicit
  than "send" as well if it is specific to values being sent. "SendValue" for example. [...] Given better names I would
  agree with your hook idea", then "if they only speak in "value" then I like your option A".
  33. **Question 33, (A): a component's record may name a value hook, `onValueReceived`, run where a send of it is
      delivered,** for each entity that received one, once a phase, after `First` or `Sum` has settled the sends. As
      the record's `onAdd` and `onRemove` are, it is a function of the component's module that the tool checks at build
      and writes into the generated code as a direct call, here in the delivery of the sends, right after the write of
      each target's value. Nothing registers it while the game runs. Physics names one on `CollisionLayers`, which a
      game sends itself, so question 32's `SetLayers` is `CollisionLayers` sent: 4 bytes an entity, not 4 and 8.
      - **Why:** a sent value reaching a static collider, which no processor visits each step, could otherwise be seen
        only by a new walk of every collider each step, the cost question 32's (A) was chosen to avoid. With the hook,
        a change costs one call, and a step nothing.
      - **The trap, closed at build:** a hook run on a set misses a value changed in place. Bevy's `on_insert`
        (`lifecycle.rs`): "The hook won't run if the component is already present and is only mutated [...] this
        needs to be combined with immutable components"; flecs' `OnSet`: "not invoked when a system directly modifies
        a component"; Avian's `CollisionLayers` is `#[component(immutable)]` for it (`layers.rs`). So a processor
        taking `ref C` of a component that names a value hook is refused, naming `SendValue<C>`, and a send is the only
        way the value changes after its row is made.
      - **Peers, read at source this session:** Jolt's `SetObjectLayer` skips an unchanged layer, "updating the
        broadphase is rather expensive"; Godot's Jolt module calls it at once from the setter
        (`jolt_object_3d.cpp`); Avian updates its broad phase's copy from an observer on the component's insertion
        (`update.rs`: "On insert `CollisionLayers`, update proxy layers"); bevy_rapier reads `Changed<CollisionGroups>`
        each frame and calls Rapier's `set_collision_groups`, and Bevy's `Changed` "will iterate over all of them"
        (`filter.rs`); Unity Physics copies every dynamic body's filter each step and rebuilds the static tree only
        where a chunk's version moved, read from an unofficial mirror of the package; Unity Entities' change filter, a
        version on each chunk and component moved by any write access; flecs, a dirty counter on each table and
        component, for cached queries. Unity's PhysX integration and Unreal's source could not be read.
      - **Rejected:** (B), a change filter on each chunk, which reads a stamp a chunk a step, then every entity of a
        chunk that changed, with false alarms, and needs a version in place of kyoten's step stamps; (C), every
        entity's `SetLayers` read each step, a stopgap; (D), bodies and characters alone, a static collider's layers
        as its record writes them until KYR-86.
  34. **Question 34, (A): `Send<C>` is `SendValue<C>`, `Current<C>` is `CurrentValue<C>`, the value hook is
      `onValueReceived`, and a send is "delivered", never "landed".** A send carries a whole value of C, which a
      `First` component takes in place of its own and a `Sum` component adds on, so the pair are named for the values
      they carry, and the hook for the value the entity receives. It runs on every delivery, a value equal to the one
      held included; physics compares and does nothing then, as Jolt's `SetObjectLayer` does.
      - **With it, the lifecycle hooks are `onAdd` and `onRemove`,** the owner's names, as Bevy's `on_add` and
        `on_remove` and flecs' `OnAdd` and `OnRemove` are, in place of `onGain` and `onLose`.
      - **Rejected:** (B), `Current<C>` kept; (C), `onValueChanged`, the delivery comparing old and new field by field,
        a float that is not a number then changed at every delivery.
  - **Settled on the way, for the owner to object to:** the decided, unbuilt `Previous<C>` is `PreviousValue<C>`,
    beside `CurrentValue<C>`, and the decided structural commands `Gain<C>` and `Lose<C>` are `Add<C>` and `Remove<C>`,
    beside the hooks' names. The send of a component that names a value hook needs no other record: any component
    with a `combine` may name one.
- **2026-12-16, built: questions 33 and 34, and KYR-82's part 4's engine half and Jolt's adapter on layer sets** (the
  eighty-sixth session, `7bc4656`, `095677d`, `62cb68d`, `0b06c9b` and `cb2804e`, fps `a80b8bc` and `4300f8f`),
  test-first on kama 0.9.1165.
  1. **The renames, question 34** (`7bc4656`, fps `a80b8bc`), no behaviour changed: a component record's hooks are
     `onAdd` and `onRemove`; a processor reads another entity's component through `CurrentValue<C>` and sends it one
     through `SendValue<C>`; a send is delivered at its phase's end by the generated `deliver_<C>`. The decided, unbuilt
     names the tool refuses moved with them: `PreviousValue<C>`, `Add<C>` and `Remove<C>`. The engine's physics
     records, nine fixtures' records, the tool's words and its cases, REFERENCE and fps's player follow. The tool's
     tests, the template and fps with them: 650 cases, none failed.
  2. **The value hook, question 33** (`095677d`): a component's record may name `onValueReceived`, a function of its
     module that the tool checks as it checks `onAdd`, and writes into the generated `deliver_<C>` as a direct call,
     right after each target's value is written, the world components it writes stamped at the delivery's step as a
     processor's are. Refused at build, each naming its fix: a value hook on a component whose record states no
     `combine`, on a world component, returning a value, or taking the step's time; and a processor taking `ref C` of a
     component that names one, naming `SendValue<C>`. `hooked` holds the refusals, and `live` the hook run once for each
     entity a send reached, by its own handle, reading the value delivered, never for one no send reached nor as a row
     is made, and in a release build as in a debug one.
     - **Its 12 mutations,** on a worktree of `095677d` after the push, are each caught. Two first survived, and
       sharpened `live` (`62cb68d`): the hook's world components left unstamped, and its handle read from the queue's
       first send, since one gong was struck a step and nothing read `Peals`' stamp. Ark now strikes its own gong, two
       deliveries a step, and a case reads the generated stamp before each call, as `drawn`'s reads `Environment`'s,
       the one world component whose stamp the extract reads.
  3. **Part 4's engine half** (`0b06c9b`; `engine/src/physics/layers.kama`):
     - `LayerTable`, a game's layers from its rows, `Default` first, number 0, written or not, its row `Default` alone
       when unwritten. A pair written once meets both ways, and a layer with no row meets only what other rows name it
       in. It refuses, in words the build and the loader will share: a layer that is no name, one written twice,
       `Default` written after another, and a row meeting no layer of the game's. It resolves a record's one layer, or
       its `in` and `meets`, to a set, refusing a misspelt name by every layer the game has, and numbers the sets it
       holds in the order added, `Default`'s first.
     - `LayerSet`, the layers a body is in and those it meets, two `BitSet`s, meeting by Jolt's rule both ways; and
       `CollisionLayers`, 4 bytes, the number of one of the table's sets, `Default`'s by default, which `Collider`,
       `Body` and `Character` require. Its record states `"combine": "First"` and names the value hook `moveLayers`.
     - The backend contract takes the set itself at `addStatic`, `addMoving` and `addCharacter`, and moves a body or a
       character by `setBodyLayers` and `setCharacterLayers`. `PhysicsRefused::Layers` refuses a body whose set the
       table does not hold.
     - `Physics<B>` holds the game's table, `Default` alone until `useLayers` hands it the game's before any body, and
       the set each entity's bodies are in; `moveLayers` moves its static and moving bodies and its character, and
       skips a set unchanged.
     - `kyoten::records::LayerRow`, a root row's shape, for the tool half.

     18 new cases, 1,362 natively in debug: 15 red first on a stub of the table, `useLayers` and `moveLayers`, and
     three green on it, each proved by mutation (`CollisionLayers`' default, a set the table does not hold refused, and
     a send of the same set or to an entity with no body moving nothing). **Its 28 mutations,** on a worktree of
     `0b06c9b` after the push, are each caught, three after the cases were sharpened (`593a1c9`): a send to an entity
     with no body keeping its set; an entity's layers forgotten as its collider is removed while its character is left;
     and two sets with the same layers meeting others equal, which the table never asked, since its map finds a set by
     a hash of both. Four, each check of a set the table does not hold dropped or loosened, are caught by the run's end
     rather than a case's words: the number reaches the table's `setAt` out of its bounds, and the program panics.
  4. **Jolt's adapter on layer sets** (`cb2804e`): each body and character is in the object layer `objectLayerFor`
     answers for its set's layers and those they meet, in Jolt's static tree for a collider with no body and its moving
     tree for a body, a character and its inner body (question 29). Jolt's system starts with no object layer and two
     trees, and a layer is added the first time a set and a tree ask for it. `setBodyLayers` moves a body in its own
     tree by Jolt's `SetObjectLayer`, which skips a layer unchanged, and `setCharacterLayers` a character and its inner
     body. Four cases, each red first on the adapter's two fixed layers, its moves stubbed to do nothing: a body falls
     through a floor whose layers it does not meet and stops on one it meets, a pair written once meeting both ways; a
     body moved to layers that meet the floor stops on it, and one moved away falls; a character stands on a floor its
     layers meet, sinks through one they do not, and stands once moved; a solid character's inner body moves with its
     layers. 51 cases, `WALK_HASH` and `BODIES_HASH` held, since every game's bodies so far are in `Default`, which
     meets itself as the two fixed layers met.
  - **Settled on the way, for the owner to object to:**
    - **The backend is handed a set itself, at each add and each move, and nothing when the physics world is made,**
      where questions 30 to 32's settled detail had the add calls take the set's number and the backend handed the
      game's sets at the world's making. Jolt's `objectLayerFor` answers the same layer for the same set, so the adapter
      keeps no list of its own; a set built while the game runs, KYR-86's, needs no other call; and a game that names no
      layer needs no generated call. PhysX's filter data and Rapier's `InteractionGroups` are handed with each shape
      too.
    - **The loader numbers each set as it lifts a record's layers,** adding it to the physics world's table in content
      order, which the build follows to number them for `kyoten layers`. So no list of sets is generated, and a content
      file edited after a build numbers its own sets, where the plan had refused a set the build never saw.
      *Superseded 2026-12-17 by question 35: nothing is numbered in content order.*
  - **fps's web code is 648,520 B on emcc 7.0.4,** written with its reasons: 645,397 B after the renames, 274 B more
    with the wasm the same size before brotli, the loader's words for a refused hook 2 B shorter ("add hook"), which
    moves every string after them and each address of one (fps `def9bc7`); then 2,878 B for part 4's engine half and
    245 B for Jolt's adapter (fps `b5a287f`, its reason's hashes corrected in `4300f8f`). The hello cube holds at
    375,303 B.
  - **Next:** part 4's tool half: the root records' `collisionLayers`, a record's layers lifted by the loader and
    checked at build, and the generated world handing the table to `useLayers`; then `kyoten layers`.
- **2026-12-17, the owner: questions 35 and 36, each (A), one collision layer a body, and the names** (the
  eighty-seventh session, asked in the chat as part 4's tool half was laid out from the code). The first asking, how a
  record writes part of a body's layers (`in` without `meets`) or writes them over its base's, drew the owner's
  questions back: "what is "layer" in this context? [...] perhaps we need to be more explicit in our terminology? Isn't
  the physics matrix known ahead of time? why does EACH object need to specify meets if the physics layer matrix already
  has this info? [...] so really does the physics system even support granular per object collision mappings?", then
  "Should we have the matrix as a separate configuration that maps layers as unity does? should we only be specifying
  "layer" in the "CollisionsLayers"? [...] any "from" would inherit and possibly override. I agree that overrides would
  need to be explicit over implied." Asked again, the owner took 36 (A) and asked back on 35: "Do we still get the per
  object override? is it equivalent to the "in" "meets"? When is the per object override useful?", then "does the "in"
  "meets" override answer better than what we may otherwise create with the new rows in Option A? or is "in" "meets"
  too spread out and granular?" Answered case by case, then (A).
  35. **Question 35, (A): each body names one collision layer, and the collision matrix alone says what meets what.**
      The game's root records hold the matrix, known and checked at build: each collision layer in order, `Default`
      first, and the collision layers it meets, a pair written once meeting both ways, as Unity's Layer Collision
      Matrix has one checkbox a pair. A body's record names its collision layer, `"CollisionLayer": { "name": "Enemy"
      }`; a `from` variant and a placement inherit their base's and override it only by writing their own. A body that
      is two kinds at once is in a collision layer named for the two, with a row of its own. This narrows question 20's
      (C) and question 30's two forms to the matrix's: the per-body form, `{ "in": [...], "meets": [...] }`, is dropped.
      - **Why:** what meets what is read in one place, the matrix, which `kyoten collision-layers` prints. A body
        written with its own `meets` would replace its row, so a collision layer added to the matrix later would miss it
        silently. The case a per-object rule is truly needed for, two particular bodies that never touch, is per pair,
        which no per-body list answers: each player would need a collision layer of its own for a thrower's grenade to
        miss the thrower alone. With no fixed count of collision layers (question 27), a one-off costs a name, never one
        of a fixed number of slots, as each of Unity's 32 is.
      - **Underneath, Jolt sees no matrix:** a body's collision layer is handed to the backend as the pair it is in and
        meets, its row, which `@kama/jolt`'s `objectLayerFor` turns into one of Jolt's object layers (question 27).
      - **Peers, read at source this session:** Unity's `Collider.includeLayers` and `excludeLayers` adjust a
        collider's row, "the Layer Collision Matrix first includes layers, then excludes layers. If a layer is set to be
        included and excluded, it is excluded", with `layerOverridePriority` deciding "when there is a conflicting
        decision on whether a Collider can contact another Collider", and `Physics.IgnoreCollision` for a pair, "useful,
        say, for preventing projectiles from colliding with the object that fires them" (ScriptReference 2023.2);
        Godot's `collision_layer` and `collision_mask` on each body, each 1 by default and no matrix
        (`collision_object_3d.h`), and `add_collision_exception_with`, "Adds a body to the list of bodies that this
        body can't collide with." (`PhysicsBody3D.xml`); Avian's `CollisionLayers::new(memberships, filters)`, its
        `DEFAULT` one that "Contains the default layer and all filters" (`layers.rs`); Jolt's `GroupFilterTable`,
        whose sub groups of one group collide by a table, and its `Ragdoll`, which gives "a GroupFilterTable collision
        filter to all bodies" and disables each joint's with its parent's (`GroupFilterTable.h`, `Ragdoll.h`). Not read
        again: bevy_rapier (its file moved) and Unreal (its source is private).
      - **With it, filed:** Unity's per-collider adjustment, a row adjusted and never replaced, in KYR-86's list in
        place of question 32's set no record names, which (A) removes; and **KYR-90, two bodies that never touch**, on
        Jolt's collision groups, beside KYR-85's ragdolls, which need it. Each is asked in full when its turn comes.
      - **Rejected:** (B), both forms kept, each record writing one whole.
  36. **Question 36, (A): "collision layer" always, never a bare "layer",** which REFERENCE keeps for a scene's layer;
      the table is the **collision matrix**; the component is `CollisionLayer`, written `{ "name": "Enemy" }`.
      REFERENCE's vocabulary gains both, and `@kama/jolt`'s "groups" stay its own.
      - **Rejected:** (B), `CollisionLayers` and a record's `"layer"` kept, the terms added to REFERENCE alone.
  - **Settled on the way, for the owner to object to:**
    - **A body's number is its collision layer's place in the matrix,** `Default` 0, so no set is numbered in content
      order. The matrix holds one pair a collision layer, the layer and its row, which the backend is still handed. The
      2026-12-16 entries' settled details on numbering go with it.
    - **The matrix is made before the prefabs load:** the generated `run()` loads them before it makes the physics
      world, so the tool writes the root rows into the generated code, the loader resolves each record's name against
      them in the build's words, and the matrix is handed to the physics world as it is made. `Physics<B>` gains no
      public call: one numbering a set while the game runs would be KYR-86's.
    - **The root records' key is `collisionMatrix`,** an ordered list of rows `{ "name": "Player", "meets": [...] }`;
      the pair a backend is handed is a `CollisionLayerSet`; the listing is `kyoten collision-layers <game>/kama.json`.
    - **A record's collision layer is lifted for every family holding `CollisionLayer`,** whatever its content writes
      today, so a content file edited after a build still loads.
    - **A child shape naming a collision layer is refused with part 5,** since a collider under a body is refused as
      not built until then; and **`collisionMatrix` in a game with no physics world is refused at build**, naming
      `backends`.
- **2026-12-17, built: questions 35 and 36, KYR-82's part 4's tool half, and `kyoten collision-layers`** (the
  eighty-seventh session, `fbefea3`, `5cfa68d`, `9f2ef6b` and `9a34df3`, fps `6a2394d`), test-first on kama 0.9.1165.
  1. **The engine on questions 35 and 36** (`fbefea3`; `engine/src/physics/collision_layers.kama`, renamed from
     `layers.kama`): `CollisionLayer`, written `{ "name": "Enemy" }`, holds its collision layer's number, its place in
     the matrix, `Default` 0. `CollisionMatrix`, from the root's `CollisionMatrixRow`s, holds one pair a collision
     layer, the `CollisionLayerSet` a backend is handed: `holds`, `setOf` and `layerNamed`, its refusals in the words the
     build and the loader share. The per-body form, the sets numbered in content order and the set's equality and hash,
     which served only that numbering, went with question 35. `useMatrix`, `moveCollisionLayer`,
     `setBodyCollisionLayer`, `setCharacterCollisionLayer` and `PhysicsRefused::CollisionLayer` say "collision layer"
     throughout, and Jolt's adapter turns a pair into its object layer as before. 10 cases replace the 14 on layer
     sets, seven red first on a stub of the new names over the old behaviour, and the physics case on the game's matrix
     trapped there; physics_jolt's 51 held, `WALK_HASH` and `BODIES_HASH` with them.
  2. **The root's collision matrix read at build** (`5cfa68d`): `collisionMatrix`, an ordered list of rows, read from
     the game's root records file alone, as `backends` is, its rows kept for the generated loader and made into the
     matrix the loader will make; what they break refused on the root file in the matrix's words. Refused in another
     module's records, in a library's own or a dependency's, and in a game whose `backends` names no backend for
     `kyoten::physics::Physics`, which so has no physics world. Two engine cases and eight of the tool's, each red
     first but the one that checks the root file is the one the tests put back.
  3. **`kyoten::content`'s `liftName`** (`9f2ef6b`), beside `liftPath`: a name a record writes that the component does
     not hold, lifted out of its trees, the highest layer writing it winning, with its file, its subject and the field
     as a refusal names it; each tree laid without it, so the strict reader merges the rest; a name written as anything
     but a string, or an empty one, refused once. Seven cases, five red first on a stub lifting nothing.
  4. **The tool half** (`9a34df3`): the generated loader's `collisionMatrixOf` makes the matrix from the root's rows,
     written into it as code; the physics world takes it as it is made, before its first body; each prefab, variant,
     child and placement of a family holding `CollisionLayer` lifts its name and resolves it with
     `namedCollisionLayer`, a `from` variant and a placement keeping their base's where they write none, a name naming
     none of the game's refused on the file that wrote it. The build reads every name the same way
     (`collision_names.kama`, as `handles.kama` reads a path), each refusal said once. **`kyoten collision-layers
     <game>/kama.json`**, question 31's condition, generates as `check` does and prints each collision layer in the
     matrix's order, `Default` first, what it meets, and what is in it, each prefab, variant and child by path and each
     placement of the first scene by its placed name, with its file and the record that names it when its own does
     not, or that it names none. 15 cases on `physical`, each red first: five bodies' pairs read back as the fake is
     handed them, a name misspelt in a content file edited after the build refused at load in the build's words, three
     misuses refused at build, a base's once, and the listing on a four-layer game and on one naming none. The refusal
     at load was red for another reason: its direct `kama run`, which skips generating, lacked the `--webgpu` the tool
     passes every game, so its game did not build; it passes it now, and the case owes a mutation. At the end, 1,369
     engine cases natively in debug and every group of the tool's tests, none failed: spin 108, bare 12, schedule 13,
     requires 89, drawn 18, refusal 176, staged 70, hooked 24, physical 70, fence 39, template 15, example 48, fps
     played by script; physics_jolt's 51 with the engine's rework.
  - **Settled on the way, for the owner to object to:**
    - **`kyoten collision-layers` generates as `check` does,** writing the generated files, where question 31's
      condition had it read the records alone: which entity holds a collision layer is its family's, which kama's
      index resolves. It still answers before a build.
    - **The loader makes the matrix where each of its steps needs it,** in `loadPrefabs`, `startWorld` and the physics
      world's maker, from the same rows, so `loadPrefabs(content:)` and `startWorld(...)`, which fixtures call, keep
      their signatures.
    - **A base's misspelt name is refused at load once for each entity laid from it,** as a `Handle` field's path is,
      and once at build.
    - **The listing names, for a placement writing none, the record that names its prefab's,** a variant's base where
      the variant writes none, or that it names none.
  - **Jolt's adapter's mutations** (part 4's, `cb2804e`, on a worktree of it): of 12, four caught (the mask set to
    the groups, and a body's, a character's and a character's inner body's move dropped). Eight are equivalent: the
    groups and the mask swapped, which Jolt's rule reads both ways; and seven that only move bodies between Jolt's
    trees, since the seam gives each object layer the trees of the layers it meets (`jolt_seam.cpp`'s `Meet`), so a
    tree is where a body is looked for, never what it meets: `WALK_HASH` and `BODIES_HASH` held under each.
  - **fps's web code is 651,819 B on emcc 7.0.4** (fps `6a2394d`), 3,299 B more: the matrix made and handed to the
    physics world, and each family's collision layer lifted and resolved. The hello cube holds at 375,303 B.
  - **Windows Defender quarantined a freshly built `tools/kyoten/out/kyoten.exe` mid-run** as `Trojan:Win32/Bearfoos.A!ml`,
    a machine-learning verdict, as it did kama-gdk-windows' `packager.exe` on 2026-12-09, failing the run's later cases;
    the binary rebuilt ran clean. The owner chose to exclude the build output (2026-12-18, AGENTS.kyoten.md § Build).
  - **Its mutations** (the eighty-eighth session, on a worktree of `9a34df3` after the push, each on the fixture of the
    case it proves, the cases green on their first run among them): of 52, `fbefea3`'s 19, `9f2ef6b`'s 7, `5cfa68d`'s
    7 and `9a34df3`'s 19, 47 were caught as written. Of the five the cases missed, three sharpened a case,
    each red on its mutation (`d6bf4e3`): a collision layer's name starting with `_` (E14, `_` dropped from a name's
    letters); and the listing, its lines now matched whole and a placement naming `Default` among them (N01, a record
    naming its own collision layer said to be named by itself; N06, a placement naming `Default` left out). One cut a
    line no loader reaches, now removed: a collision layer read whole, which its `default ctor` never lets the loader
    take (G07). One is equivalent: the loader's refusals of its own matrix's rows dropped (G03), since the rows it is
    written with are the ones the build made the same matrix from, by the same `CollisionMatrix.fromRows`, refusing
    anything broken before it writes a file.
- **2026-12-18, the owner: questions 37 and 38, each (A), several shapes on one body** (the eighty-eighth session, asked
  in full in the chat as KYR-82's part 5 was laid out from the code; the owner: "Both A (Recommended)").
  - **What the code does, which raised them:** `Body` requires `Collider`, and its add hook makes one body of its own
    entity's box. Rows load parents first, each row's add hooks run as it is made, so a body's hook always runs before
    the hooks of the shapes below it. Jolt makes no body without a shape, and names `EmptyShape` for this order: "a
    placeholder for a shape that will be created later. E.g. if you first need to create a body and only then know
    what shape it will have" (`EmptyShape.h`, v5.6.0). Remove hooks run nowhere until `Destroy` and `Remove<C>` are
    built, so for now a body's shapes change only at load.
  37. **Question 37, (A): a body's shapes may all be on its children.** `Body` no longer requires `Collider`: a body's
      shapes are its own entity's `Collider`, if it holds one, and each `Collider` below it that holds no `Body` of its
      own. A body with no shape anywhere is refused at build, naming the fix. A cart is `"cart": { "Body": {},
      "children": { "bed": { ..., "Collider": {} }, "wheel": { ..., "Collider": {} } } }`, its origin the point it turns
      about, never one of its boxes.
      - **Peers, read at source:** Godot 4.6's shapes are always children, a `CollisionShape3D` being "A node that
        provides a [Shape3D] to a [CollisionObject3D] parent" (`CollisionShape3D.xml`), and its Jolt module gives a body
        with none an `EmptyShape` (`jolt_shaped_object_3d.cpp`, `build_shapes`); Unity 6000.0's compound colliders put
        "only one Rigidbody, which should be on the root GameObject", with colliders on "Empty child GameObjects"; Avian
        0.8's `ColliderOf` "is automatically initialized with the nearest rigid body up the chain"
        (`collider_hierarchy/mod.rs`); bevy_rapier 0.36 walks `ChildOf` up to the nearest body
        (`systems/collider.rs`); PhysX 5.9.1 attaches shapes to an actor one by one (`PxRigidActor.h`). Not read: Unreal
        (its source needs a licence, and its public pages say nothing usable) and Havok (no public documents).
      - **Rejected:** (B), the body's own entity always holding its first shape, which ties the body's origin to one
        of its boxes, and which no peer asks.
  38. **Question 38, (A): a body is reshaped at once as a shape joins it,** as Godot's Jolt module does, so physics
      always matches the world, a ray in the first step's Update meets the whole body, and a shape its backend refuses
      is refused at load, naming its entity, as a collider's is today. On Jolt each change makes the body's shape a
      mutable compound, cheap to make, and each body changed is made a static compound, faster to collide, before its
      next step, as Godot's Jolt module does: `commit_shapes` rebuilds the whole shape at every add, removal or move
      and hands it to `SetShape`, a `MutableCompoundShape` while not optimized, and `JoltSpace3D::_pre_step` commits
      each body queued as a `StaticCompoundShape` (Godot 4.6, `jolt_shaped_object_3d.cpp`, `jolt_space_3d.cpp`, checked
      by curl). Jolt's own words: a `StaticCompoundShape` "cannot be changed afterwards. Child shapes are organized in a
      tree to speed up collision detection"; a `MutableCompoundShape` is "optimized for adding / removing and changing
      the rotation / translation of sub shapes but is less efficient in querying" (`Docs/Architecture.md`,
      `MutableCompoundShape.h`). Cost: a body of n shapes is reshaped n times as it loads, measured when built.
      - **Peers:** bevy_rapier hands bodies, then colliders, over in a sync step before the physics step
        (`plugin.rs`); Avian attaches a collider at once and recomputes mass at the step; Rapier attaches at once and
        recomputes mass in the step; PhysX attaches at once, its mass changed only when the program calls
        `updateMassAndInertia`.
      - **Rejected:** (B), at the next step, bevy_rapier's: one reshape a body, but until that step a body holds only
        some of its shapes, and a shape its backend refuses is found in Constraints, where no load can refuse it.
  - **Settled with them, for the owner to object to:**
    - **The backend contract takes a body's shapes one at a time,** `addShape` and `removeShape`, as PhysX's
      `attachShape` and Rapier's collider with a parent do, which the contract's own rule asks, each member one PhysX,
      Rapier and Havok each have; a body that moves is made on no shape, and its backend recomputes its mass from its
      shapes' densities (question 19). Jolt's adapter rebuilds the whole shape at each, Godot's way, on `EmptyShape`
      until the first. A static body stays one collider's.
    - **A shape finds its body through `ShapeOf { body }`,** a handle the generated loader fills with the nearest body
      above, as Avian's `ColliderOf` is; its add hook adds the shape. Its place is its world place relative to its
      body's, read as it is made, its size its world scale's magnitudes, as a collider's box is.
    - **The collision layer stays the body's** (question 35), as Jolt's object layer and Godot's layer are; Unity,
      PhysX, Rapier and Avian filter per collider, and Jolt filters a body's part only after its broad phase
      (`SimShapeFilter`), which KYR-86's per-collider row weighs in its turn. A child shape naming a collision layer is
      refused, naming its body (2026-12-17, settled).
    - **A shape whose chain moves relative to its body stays refused,** the stopgap of 2026-12-13; Godot's rebuild at
      each move, Jolt's `ModifyShape` and Rapier's `set_position_wrt_parent` are what KYR-86 weighs to replace it.
    - **A mass written on a body (KYR-86) sets it after each reshape:** Jolt's `SetShape(..., true)` recomputes mass
      and inertia from the shape and drops any override (`Body.cpp`, `UpdateCenterOfMassInternal`), so Godot passes
      false and sets its own (`jolt_body_3d.cpp`).
  - **The package half is `@kama/jolt`'s JOLT-3,** claimed by the Windows box: `StaticCompoundShape`,
    `MutableCompoundShape`, `RotatedTranslatedShape`, `EmptyShape` and a body's shape set, under Jolt's own names.
- **2026-12-18, built: questions 37 and 38, KYR-82's part 5, several shapes on one body** (the eighty-eighth session,
  `c668409`, on kama-jolt `3dc7cb6` and `dcf920b`), test-first on kama 0.9.1165.
  1. **`@kama/jolt`'s JOLT-3 compound** (kama-jolt `3dc7cb6`, its docs `dcf920b`), each under Jolt's own name:
     `Shape.staticCompound` and `Shape.mutableCompound` from their settings, each part placed and turned; a
     `RotatedTranslatedShape`; an `EmptyShape`, its centre of mass given; and `PhysicsSystem.setShape`, its mass
     recomputed when asked. Refused as a `PhysicsError`: a static compound of no part (`ShapeFailed`), a density set on
     a shape that is not convex, whose density is its parts' own, and a body that moves on a shape of no mass, at
     `addBody` and at `setShape` (`MassRefused`), which Jolt only asserts. `density()` answers an `Optional`, none for
     a compound. 31 cases, the package's tests 279 natively and 278 on wasm in debug; the scene's hash gains an L
     dropped on a step and a cube made a tower at step 100; its 23 mutations each caught.
  2. **The engine** (`c668409`): the contract's `addMoving` makes a body with no shape, `addShape` gives it one in its
     own frame, answering a `ShapeId`, its mass and inertia recomputed, or refuses it with the body as it was, and
     `removeShape` takes one. `ShapeOf { body }`, which `Collider` requires and no record names, is filled by the
     loader; `Body` no longer requires `Collider`. A collider on an entity holding a body is its shape at its origin,
     unturned, since `Body`'s hook runs first, its path first; one whose `ShapeOf` names a body is that body's shape,
     where it sits in the body's frame, sized by its own world scale; any other a static body. A collider lost takes
     its shape and keeps its body; a body lost forgets its shapes. The fake backend's body is 1 kg until a shape joins
     it, as Jolt's empty shape is. Four new cases, green on their first run, and five read the order the backend is
     asked again; 1,372 cases with E14's (`d6bf4e3`).
  3. **Jolt's adapter** (`c668409`): a body that moves is made of Jolt's `EmptyShape`, its shapes kept beside it, each of
     its density, where it sits in the body. Each given or taken makes the body again at once as a
     `MutableCompoundShape`, its mass recomputed (`SetShape`), and its empty shape when none is left; before the next
     step each body so changed is made again as a `StaticCompoundShape`, as Godot's Jolt module does. Jolt keeps the
     body's origin through each. Five new cases, green on their first run: a dumbbell's mass and inertia, a shape
     taken keeping the origin, the last taken leaving 1 kg, a post placed and turned a metre below its body's origin
     standing on the floor with the origin 2 m up, and a body removed with its shapes. 56 cases; `WALK_HASH` and
     `BODIES_HASH` held, so a body of one shape moves as before.
  4. **The tool** (`c668409`): the generated loader hands each child below a body that body's handle, `bodyUp`, and a
     shape's row takes it in its `ShapeOf` before it is made. Refused at build, each naming the fix: a body with no
     shape anywhere; a shape on a world transform under its body, or placed relative to one below it, which stays
     where it is placed while its body moves it; a shape a processor moves within its body, itself or with an entity
     between them, by writing or sending its transform, the stopgap of 2026-12-13, the fix a kinematic body of its own;
     and a shape naming a collision layer of its own, naming its body. The refusal of a collider under a body as not
     built yet is gone. 13 new cases on `physical`, red first: the tool before refused the cart's children as not built
     yet and said none of the new refusals. The physical group is 84 cases with the listing's (`d6bf4e3`).
  - **Settled on the way, for the owner to object to:**
    - **A shape whose transform would not follow its body is refused,** as one moving within its body is: a collider
      on a world transform under a body, or placed relative to one below it, would be moved by its body while its
      transform stays. The fix named is `RelativeTransform`.
    - **A shape moving within its body names a kinematic body of its own as the fix,** which follows the place its
      chain composes each step, as the moving collider's refusal does.
    - **A body whose last shape is taken is Jolt's empty shape again,** 1 kg, colliding with nothing, until a shape
      joins it; the fakes weigh it 1 kg too. A body with no shape anywhere is still refused at build.
    - **A shape's place in its body is read from the body's place as it was made,** exact since a body's shapes join it
      in the load or spawn that makes it, before any step. A shape joining a body that has moved since needs the
      body's place then, which arrives with the first way to add one (`Add<C>`, or a child given to an entity that
      exists).
    - **Only a shape naming a collision layer is refused,** `"CollisionLayer": { "name": … }`; one writing none is in
      its body's all the same.
  - **Checked natively in debug:** the engine's 1,372 cases, physics_jolt's 56, and every group of the tool's tests
    (spin 108, bare 12, schedule 13, requires 89, drawn 18, refusal 176, staged 70, hooked 24, physical 84, fence
    39, template 15, example 48), none failed; `kama check` on each, and `kyoten check` on the engine.
  - **fps's web code is 655,122 B on emcc 7.0.4** (fps `34e4615`), 3,303 B more, wasm 3,339 B more and JS 36 B less:
    every collider's row taking its `ShapeOf`, the physics world's shapes given one at a time, and Jolt's adapter's
    compounds. The hello cube holds at 375,303 B.
  - **Its mutations** (the eighty-ninth session, on a worktree of `c668409`, each run on the cases of what it changes:
    the engine's tests, physics_jolt's, or the tool's `physical`): 41, the engine's 18, the adapter's 16 and the tool's
    7, a green run first.
    - **32 caught as written:** the engine's 17, the adapter's 9 and the tool's 6.
    - **3 missed, then caught once their cases were sharpened** (`a3f6eff`):
      - P06, a shape's turn composed with its body's in the wrong order: the cart and its wheel were both turned about
        Y, and turns about one axis compose the same either way. The wheel now turns about X.
      - J12, a shape's turn dropped from Jolt's mutable compound: every case stepped first, and the static compound
        made at the step carries the turn. A rod turned to lie along Y now spins before any step.
      - J14, the wrong shape taken: the dumbbell's two boxes weighed the same. Now they are 500 and 250 kg, and the
        second is taken.
    - **3 that changed only speed or memory, made readable and then caught** (`d70aae1`, the owner's (A) of 2026-12-19
      below): J08 and J16, a body never made Jolt's static compound, and J09, a removed body's shapes kept.
    - **2 shown equivalent:**
      - J03, a shape Jolt refused kept in its body: nothing reaches that refusal. A body's shapes are boxes alone, the
        engine's only `ColliderShape`, and a box's density is refused unless above 0 and finite before it joins (J04,
        caught), so Jolt's mutable compound of them always has mass and `SetShape` takes it. Its case comes with the
        first shape a compound can refuse.
      - J07, the static compound's mass not recomputed: it is made of the parts the mutable compound was, whose mass
        and inertia are already set.
    - **T03, a body with no shape passing, did not compile as first written:** a constant `continue` leaves the code
      after it unreachable, which kama refuses. Rewritten as a condition always true, it was caught.
- **2026-12-19, the owner: step 13's question 2, (A): a model's collision is said by records, where the model is placed
  and on each part** (the eighty-ninth session, asked in full in the chat; [components.md](components.md) § Decided,
  2026-12-19, places a model, its parts its entity's children). The owner asked: "the level can be composed of
  multiple platforms, terrain, etc. I assume A supports that?" Then: "2 I think this sounds good so far".
  1. **Where a model is placed, `"collide": "TriangleMesh"`** makes its meshes' every triangle the shape of a static
     body. It is static only: Jolt's `MeshShape` "is mostly used for static geometry" (Jolt's `Docs/Architecture.md`),
     and a body that moves needs a volume.
  2. **On a part, beside it:** `"collide": "ConvexHull"` for a part that is a body that moves (a crate, a door), its
     mesh's convex hull, and `null` for no collision (foliage, a decal). A part with `"Mesh": null` collides and is not
     drawn, a collision mesh of its own.
  3. **Each is a `Collider`'s shape:** `ColliderShape` gains `TriangleMesh` and `ConvexHull` beside `Box`, made from
     the model's mesh at load, and the backend contract's `BodyShape` gains both. `@kama/jolt` builds Jolt's
     `MeshShape` and `ConvexHullShape` first (its JOLT-3's remainder).
  4. **A level of several models is several placements,** its platforms and buildings each placed and each saying its
     own collision. Jolt removes ghost collisions within one body and not across two (`Docs/Architecture.md`), so
     whether a model's triangles are one body or a body a part is a question for its part's layout.
  5. **Later, each its own row:** the file's own physics, `KHR_physics_rigid_bodies` and `KHR_collision_shapes`
     (a Review Draft in Khronos' registry), read once ratified (KYR-91); and a heightmap terrain, which stays the world
     store (components question 9), collided against on Jolt's `HeightFieldShape` (KYR-92).
  - **The peers:** Godot's `SHAPE_TYPE_AUTOMATIC` makes a static body's shape a triangle mesh and a moving body's a
    convex decomposition; Avian's `ColliderConstructorHierarchy` defaults to `TrimeshFromMesh`; Jolt keeps `MeshShape`
    for static geometry. Unreal's `UCX_` prefix and Godot's `-col` suffix name collision by a part's name *(general
    knowledge, not checked)*.
  - **Rejected:** (B) the file's KHR physics extensions now, a draft few tools write; and (C) part-name conventions,
    since records already say a part's components, and one way says a thing.
- **2026-12-19, the owner: what Jolt makes a body's shape, and the shapes Jolt's adapter keeps, made readable, (A)** (the
  eighty-ninth session, asked in full in the chat as part 5's mutations were read; the owner: "your recommendation, make
  them visible").
  - **What raised it:** Jolt's adapter makes a body that moves again as Jolt's `MutableCompoundShape` at each shape given
    or taken, and as its `StaticCompoundShape` before the next step, since the mutable one "is optimized for adding /
    removing and changing the rotation / translation of sub shapes but is less efficient in querying"
    (`MutableCompoundShape.h`, v5.6.0); a body removed takes the shapes the adapter keeps for it. Three of part 5's
    mutations changed nothing a case could read: a body never queued to be made static (J08) or never made so before a
    step (J16) costs only queries' speed, and a removed body's shapes kept (J09) only memory, since Jolt's body ids carry
    a sequence number and no later body reads the stale entry.
  - **(A), chosen:** `@kama/jolt` reads what a shape is, Jolt's own `Shape::GetSubType`, which an inspector or a debug
    view needs anyway, and Jolt's adapter reads what Jolt makes a body's shape and counts the shapes it keeps, as the
    physics world counts its bodies and shapes; cases then hold each.
  - **Rejected:** (B) showing the three equivalent, which leaves a regression in speed or memory unseen.
  - **Built,** test-first on kama 0.9.1165:
    1. **`@kama/jolt`** (kama-jolt `ee67bdb`, its mutations `f94cd8e`): `Shape.subType()` and
       `PhysicsSystem.shapeSubType(body)`, a `ShapeSubType` naming each kind of shape the package makes under Jolt's
       name, `@nonExhaustive`, one more with each it learns to make; `None` for a body the system does not hold. joltc's
       enum stops at `SoftBody` and Jolt numbers the empty shape 33, so the binding names each number by Jolt's
       `EShapeSubType`, and a number it names no shape of panics, reached only by a Jolt pin that renumbered its list.
       Five cases, red on a stub, then green; 313 cases natively in debug; its 12 mutations each caught.
    2. **Jolt's adapter** (`d70aae1`): `shapeSubType(body)` and `keptShapes()`. Two cases, red on stubs, then green: a
       body that moves is Jolt's empty shape with none, its mutable compound from two shapes given until a step, its
       static compound from that step, its mutable compound again with one taken, and of one shape off its origin
       Jolt's shape moved after the next step; and the shapes kept, 3 of two bodies and a floor, then 2, 1 and none as
       a shape is taken and each body removed. 60 cases natively in debug. On a worktree of `d70aae1`, J08, J09 and J16
       run again were each caught, and the two reads' own mutations too.
    - fps's web code is 655,591 B, 60 B under its record, and the hello cube's as its record says.
- **2026-12-26, the owner: questions 39 to 41, each (A), a collider made from a mesh** (the hundred and fifth session,
  KYR-10's part 3, asked in full in the chat with the peers read at their sources). They fill in 2026-12-19's question 2,
  and question 41 amends its "static only".
  - **Question 39, which mesh a collider is made from. (A), chosen:** its entity's own `Mesh`, unless the collider names
    another with the same two keys, `"Collider": { "shape": "ConvexHull", "model": "models/yard_kit.glb", "mesh":
    "crate_hull" }`. The owner: "option 1 sounds good so far. I know we need to be flexible and allow simpler shapes. What
    do the peers do?", then (A) with both rows below.
    - **What the peers do:** a simpler mesh, a plain shape, or a shape made for you.

      | Peer | Which mesh |
      |---|---|
      | Unity 6 | the `MeshCollider`'s own `sharedMesh`, set from the drawn mesh as it is added |
      | Avian | the entity's own `Mesh3d` (`ConvexHullFromMesh`, `TrimeshFromMesh`); it panics where there is none |
      | PlayCanvas | the collision component's own `asset` or `renderAsset`, never the drawn one |
      | Godot 4 | a shape resource of its own; an importer's `-colonly` and `-convcolonly` make one from a mesh and drop the mesh |
      | Unreal 5.9 | the static mesh asset's own simple and complex collision, a custom one imported by name (`UBX_`, `UCP_`, `USP_`, `UCX_`) |
      | glTF's `KHR_physics_rigid_bodies` draft | declared, a `mesh` or a `shape`, with a `convexHull` flag |

    - **Simpler shapes are two rows of their own:** KYR-97, sphere, capsule and cylinder colliders, which Unity, Unreal
      and Godot each have; and KYR-98, a mesh split into several convex hulls, as Unreal's Auto Convex Collision and
      Godot's importer do, for a hollow thing that moves.
    - **Rejected:** (B), the mesh always named, which repeats the drawn mesh's name in the everyday case; and (C), the
      drawn mesh always, which leaves no way to a simpler one.
  - **Question 40, when a mesh is made into a physics shape. (A), chosen, a stopgap:** as the first entity using it
    appears, between frames, once for each mesh, and shared. The owner: "I assume option 1 is the production answer?
    what do peers do?" It is not: (C), made as the game is built, is, and is KYR-99, placed before zones stream (KYR-61).
    - **What the peers do:** Jolt's own documents advise it "while cooking the game data", stored through
      `SaveBinaryState`, whose format "is very likely to change between versions of the library"; PhysX 5.4.1: "It is
      strongly recommended to use offline cooking and streams"; Unity makes it in the Import Settings or at run time;
      Godot's Jolt module on first use, kept; Avian at run time once the mesh has loaded, kept by an optional cache;
      Unreal's `bUseAsyncCooking` makes a run-time mesh's off the game thread, and no page read says when an ordinary
      one's is made.
    - **Why (A) first:** a game loads one zone, at the start, so the work falls in its loading time, but for an entity
      that appears alone (`"appears": "Entity"`) after play begins. (A) stays needed beside (C), for a mesh made while
      the game runs, and no record changes when (C) arrives.
    - **Rejected:** (B), on the loader's thread: the mesh is read there, and the physics world is not.
  - **Question 41, which bodies take triangles. (A), chosen:** a static body and a `Kinematic` one, a lift or a ship's
    deck; a `Dynamic` one is refused as the game is built. The owner: "is option A the production answer? is that what
    peers do?", and it is.
    - **What the peers do:** Unity: a concave mesh collider "can only be static … or kinematic"; PhysX documents
      "Kinematic Triangle Meshes", and a dynamic one only with a signed distance field, on the GPU; Jolt allows either
      where a mass is given; Godot warns for its rigid and character bodies alone, not for `AnimatableBody3D`, its moving
      platform; PlayCanvas keeps triangles to a static body; Unreal's "you cannot simulate the object", a body the game
      moves not said. Two triangle meshes never meet, in Unity and Jolt alike.
    - **Rejected:** (B), static alone, which builds a lift of several hulls for no gain.
  - **Settled as this part is built,** by the rules, for the owner to object to:
    - A hull is made from every primitive's points; a triangle mesh from the primitives whose topology is `Triangles`.
    - A mirrored scale mirrors the shape made from a mesh; a box is the same either way.
    - One shape is made for each mesh and kind, shared by every body of it. An entity's scale and density are its own,
      handed over beside the shape: the scale through Jolt's `ScaledShape`, as PhysX's `PxMeshScale` is. Jolt keeps a
      density in a shape, so its adapter alone makes a hull again for each other density a dynamic body asks.
    - A triangle mesh's vertices at one place are joined as one, matched exactly. A file splits a corner wherever its
      normal or its material changes, and Jolt tells a floor's inner edges by the corners two triangles share: over a
      flat floor of split triangles a crate slid 4.8 m where it slides 8.3 m on a box, thrown 9 cm up. Jolt's own
      triangle list, which Godot's module uses, joins within 0.1 mm; exact is safe for a model made small and scaled up.
    - Only a dynamic body takes its mass from its shapes, so a kinematic one may be of triangles, which have none.
    - **A layer writes a collider's mesh whole,** as a `Mesh`'s source is written: a `from` variant or a placement writing
      `shape` alone takes its entity's own mesh again, with no `null`, and one writing none of `shape`, `model` and
      `mesh` keeps what is below it. So a variant that draws another mesh collides as that one, and a collider naming
      its mesh keeps it whatever is drawn. `model` and `mesh` are written together and beside a hull's or triangles'
      `shape`; `source`, how a save holds the mesh, is refused in a record.
    - A mesh the backend can make no shape of fails its entity as its hook's refusal does, at load.
    - An add hook may read an asset store, `const ref Assets<K>`: an entity is made only once its files are in
      (content-delivery-tool.md § Decided, 2026-12-21, question 28), so the reason to refuse it has gone. A remove hook
      and a value hook still may not. A game whose content names no file of the kind holds an empty store of it, with no
      reader built in.
    - Refused as the game is built: a hull or triangles with no model's mesh to be made from; `"Collider": {}` beside a
      model's mesh, where a unit box is never what was meant, `"shape": "Box"` saying one is; and triangles on a body
      that is `Dynamic`, its own or the one above it. A mod's records are refused as they load.
  - **Built** (the hundred and fifth session): kama-jolt `a897e0c` (0.1.2), then kyoten `d5e05a6` (the hook's store),
    `8db0440` (the module and Jolt's adapter), `496dbd9` (the joined corners) and `89fc993` (records and the tool), with
    fps's kit on it.
    - **`@kama/jolt` 0.1.2** adds `Shape.scaled`, Jolt's `ScaledShape`, a shape at a scale of its own on each axis,
      mirrored where one is below 0, sharing the shape inside.
    - **`kyoten::physics`:** `Collider` holds its `shape` and its `source`, `Drawn` or `Named`, a model's slot and a
      mesh's place in it, as a `Mesh`'s source holds them; `PhysicsBackend` gains `makeHull` and `makeTriangles`; and
      `Physics` keeps each shape made by its model, mesh and kind.
    - **Records:** `kyoten::content` lifts `model` and `mesh` out of a collider's records with the code that lifts a
      `Mesh`'s (`liftColliderMesh`), and `Collider.madeFrom` sets the source once every layer of its entity is laid, in
      a prefab, a variant and a placement alike. An entity waits for the file its collider names as for the one it draws,
      and a game whose colliders alone name a model reads models.
    - **What it costs,** the least of nine runs in a release build on the Windows box, each corner joined, the shape and
      its body made:

      | The kit's piece | Triangles | A hull, native | Triangles, native | A hull, wasm in node | Triangles, wasm in node |
      |---|---|---|---|---|---|
      | `crate` | 716 | 0.22 ms | 0.36 ms | 0.33 ms | 0.56 ms |
      | `barrel` | 904 | 0.25 ms | 0.42 ms | 0.39 ms | 0.67 ms |
      | `wall` | 264 | 0.16 ms | 0.15 ms | 0.24 ms | 0.17 ms |
      | `pillar` | 168 | 0.09 ms | 0.09 ms | 0.11 ms | 0.10 ms |
      | `barrier` | 28 | 0.03 ms | 0.04 ms | 0.02 ms | 0.02 ms |
      | `yard_floor` | 4,412 | 0.66 ms | 2.20 ms | 1.17 ms | 2.82 ms |

      So fps's five shapes take under a millisecond of its load natively and about one on wasm, and question 40's stopgap
      is felt from tens of thousands of triangles on, which is KYR-99's.
    - **fps** (its own repository): the kit's walls and pillars collide as their triangles, its crates, drums and barriers
      as their hulls, and `solid` and its 36 boxes are gone, 149 lines to 112 (fps `4b9ef4b`). Played by script, natively
      and on the page in Firefox 160 and Chrome for Testing, to the same pixel column: a wall stops the player where its
      box did, and a drum walked at off its middle lets the player round its side, where a box stopped it dead.
    - **Web code:** fps's goes from 960,679 B to 969,820 B, Jolt's hulls, triangle meshes and scaled shapes among it, and
      the hello cube's from 409,456 B to 409,385 B, each written with its reason.
    - **Tested,** natively in debug, red first: the engine's cases went from 1,821 to 1,842, one of them for a dynamic
      body mirrored on Y or Z, turned a half turn from its first step until `ced763d`; physics_jolt's from 60 to 69, a
      character and a crate crossing a flat floor of triangles as they cross a box, and a kinematic lift of triangles
      carrying a character; the tool's `physical` group, 104, `collider_tests.kama` holding each refusal at build, a
      variant's and a placement's mesh followed, and a game that draws no model reading the one its collider names; and
      `example`'s 54, the wall and the drum among them. The refusals at load are among the engine's cases. Both test
      programs pass on wasm too, debug and release.
    - **Its mutations:** 60, on worktrees, each caught, 54 at once and 6 once a case held what they changed (`ebe508d`):
      a second primitive's own indices, an index past its vertices, a corner that is no number between two good ones, a
      source let go once its entity draws nothing, a box's model, and a second mesh's hull on Jolt.
- **2026-12-28, the owner: question 55, a model's static collision is one body** (the 106th session, laying out KYR-10's
  part 4, asked in full in the chat with [components.md](components.md)'s 53 and 54). The owner: "if that is the
  production answer." **What was recommended was half of it, and measuring it before recording it changed the rest.**
  1. **One body a model, a shape a part, with Jolt's enhanced internal edge removal on.** Asked as (A), one body whose
     triangles are merged into one mesh. One body stands; the merging does not.
  2. **Why merging alone is not enough.** Jolt lets a body slide over an edge between two triangles when exactly two
     share its two vertices (`MeshShape::sFindActiveEdges`). The first probe's floor was one such grid. A model's parts
     share no vertex, and where two slabs stand side by side four triangles meet at an edge, so each stays one that
     catches. `BodyCreationSettings::mEnhancedInternalEdgeRemoval` decides it as bodies touch instead, within one body
     and never across two ("Shared edges need to be part of the same shape", Jolt's `Docs/Architecture.md`, Ghost
     Collisions).
  3. **Measured on Jolt** (`.scratch/edge-probe`, the vendored sources, built as `@kama/jolt` builds them): a 1 m crate
     sent at 3, 6 and 9 m/s, from three places and at two angles, 18 runs a floor. Clean is within 2% of its slide on one
     box and never lifted by 5 mm. The cost is 400 crates on 80 by 80 m of slabs, two runs.

     | The floor's slabs, 1 m each | Clean, a grid | Clean, rows half a slab along | Clean, 2 m beside 1 m | A step | Stored | Made in |
     |---|---|---|---|---|---|---|
     | a body a part | 0 of 18 | 0 of 18 | 0 of 18 | 2.53 ms | | 21 ms |
     | one merged mesh, its vertices joined | 0 of 18 | 0 of 18 | 0 of 18 | 1.26 to 1.31 ms | 861 KB | 46 ms |
     | the same, edge removal on | 18 of 18 | 18 of 18 | 0 of 18 | 1.28 ms | 861 KB | 45 to 52 ms |
     | **one body, a shape a part, edge removal on** | **18 of 18** | **18 of 18** | 0 of 18 | 1.16 to 1.23 ms | 448 KB | 1.1 ms |
     | a body a part, edge removal on | 0 of 18 | 0 of 18 | 0 of 18 | 2.09 to 2.23 ms | | 21 ms |

  4. **What it gives beside the slide:** a mesh the file repeats is stored once however often it is placed, where merging
     stores each copy; and a hit names its part by its shape, so `@kama/jolt` needs no triangle's user data read.
  5. **What it does not fix:** a seam where a large slab meets two smaller ones, on which a crate went 72% as far on
     average, merged or not. Jolt says so ("if the 2 green boxes above have different sizes in the direction of the
     edge, ghost collisions can still occur"). A level that shows it gives its floor a collision mesh of its own, a part
     with `"Mesh": null` (2026-12-19's item 2). Two models side by side are two bodies, and catch at their seam as any
     two do.
  6. **Found with it: one mesh's own triangles catch today** where slabs stand side by side in it, as a modelled deck of
     planks or a paved floor does: four triangles share each edge between two of them. A floor of such slabs in one mesh,
     its vertices joined, was clean in 0 of 18, and in 18 of 18 with edge removal on. So it is turned on for every body
     holding triangles, and for kyoten's characters, whose slowest step on such a floor goes from 2.96 to 3.00 m/s of 3.
     **Corrected the same day** (the 107th session): this item first gave a texture's seam as the reason, its vertices
     split by the exporter. KYR-10's part 3 already joins the vertices at one place (`496dbd9`), so such a seam in a flat
     floor does not catch.
  - **It needs** `enhancedInternalEdgeRemoval` on `@kama/jolt`'s bodies, which its characters' settings already have.
  - **The peers:** Godot and Unity make a body, or a collider, a part; Avian one body of many shapes. **Godot turns this
    same setting of Jolt's on by default,** for its bodies and for what a character moves by
    (`modules/jolt_physics/jolt_project_settings.cpp:39` and `:58`, master, read 2026-12-28), and off for its queries
    (`:55`). Whether the others' engines have one was not checked.
  - **The owner, the same day,** told what the second probe changed: "whatever we need to make it the production answer".
  - **Rejected:** (B), a body a part, which catches on every seam with or without the setting and steps at about twice
    the time; and merging, which slides no better and costs more to store and to make.
  - **Item 6 built** (the 107th session), before the rest, which part 4 brings: `@kama/jolt` 0.1.3's
    `BodyCreationSettings.enhancedInternalEdgeRemoval` (kama-jolt `d8eff95`, its JOLT-18), and Jolt's adapter turning it
    on for a static body of triangles, for every kinematic body and for every character.
    - **On physics_jolt's cases, each red first:** a crate sent at 6 m/s over slabs in one mesh, on a static floor and on
      a kinematic deck, goes 8.29 m, as on a box, where it went 4.25; and a character asked to walk at 3 m/s over them
      does, where its slowest step was 2.96. 72 cases, natively in debug and on wasm in debug and release, the walk's
      hash and the bodies' unmoved.
    - **Settled as it was built, for the owner to object to: every kinematic body has it, whatever its shapes.** Jolt
      takes the setting as a body is made, and a moving body is given its shapes after. It costs one of plain boxes
      nothing measured: 400 platforms with a crate sliding on each step in 0.377 ms with it and 0.374 without, the least
      of five runs, and in 0.404 against 0.402 of eight boxes each (`.scratch/edge-probe/kin.cpp`).
- **2026-12-29, the owner: questions 59 and 60, each (A), what `collide` covers and how one static body of several
  colliders is said** (the 111th session, laying out KYR-10's part 4's last step from the code, asked in full in the
  chat). The owner chose both as recommended, then: "I assume that is production grade".
  - **Question 59, (A): `collide` on a part covers it and everything under it.** It is the rule beside `model`, started
    lower down, and the nearest one above a part wins:

    ```json
    "yard": { "model": "models/yard.glb", "collide": "TriangleMesh",
              "children": { "Foliage": { "collide": null },
                            "door": { "Body": { "motion": "Kinematic" }, "collide": "ConvexHull" } } }
    ```

    An empty node over 300 bushes turns them off in one line, and a door's handle is a hull of the door's body. A part's
    own `Collider`, laid over or dropped with `null`, changes that part alone.
    - **The peers have no rule for a branch,** each read at its source that day, so this one stands on its reasons and
      not on them: Avian's `ColliderConstructorHierarchy` is one rule for every descendant and exceptions by name, an
      entity each (`constructor.rs`); Godot's importer marks a node by its name's suffix
      (`resource_importer_scene.cpp`); PlayCanvas and USD's `PhysicsCollisionAPI` say it on each entity.
    - **Rejected:** (B), that part alone, by which a line on an empty node covers nothing.
  - **Question 60, (A): a component of its own, `StaticBody`,** one body that never moves, of the colliders under it that
    have no nearer body. A model with `collide` and no body above it gets one by itself, and any prefab may write it.
    `Body` still means a body that moves.
    - **Why any prefab:** Jolt's own manual pictures a box sliding over two boxes side by side, which "will cause the box
      to stop or jump up", and its fix is one compound. A collider with no body above it is still a static body of its
      own.
    - **Measured** (`.scratch/edge-probe/boxes.cpp`, question 55's 18 runs over floors of plain 1 m boxes):

      | The floor's boxes | Clean, a grid | Clean, rows half a box along | Clean, 2 m beside 1 m |
      |---|---|---|---|
      | a body a box, edge removal on or off | 0 of 18 | 0 of 18 | 0 of 18 |
      | one body, off | 0 of 18 | 0 of 18 | 0 of 18 |
      | one body, edge removal on, the boxes as Jolt makes them | 18 of 18 | 15 of 18 | 0 of 18, 78% as far on average, against 68% |
      | **one body, edge removal on, the boxes' edges sharp** | **18 of 18** | **18 of 18** | 0 of 18, 76% as far on average |

    - **So its boxes and its hulls have sharp edges** (`sharp.cpp`, `hulls.cpp`). Jolt rounds each by 0.05 m to its
      collision tests, which leaves a groove where two meet that its edge removal does not take for a seam: the three slides
      not clean are a crate turned over it, lifted 0.06 m, and a character asked to walk at 3 m/s went at 2.97 there. Sharp,
      it goes at 3.00, a hull the same. A step with 400 crates costs 0.56 ms against 0.53, over hulls 0.54 against 0.55. A
      collider that is a body of its own keeps Jolt's rounding: sharp ones side by side stop a crate at 37% as far at worst,
      against 57%. `@kama/jolt`'s `boxWith` and `convexHullWith` make them (kama-jolt `9decfe3`).

    - **The peers:** Godot's `StaticBody3D` and PhysX's `PxRigidStatic` are types of their own; Avian's `Static`,
      Rapier's `Fixed` and PlayCanvas's `static` are one setting of a general body. Unity's page on compound colliders
      asks for a `Rigidbody` and names no static form. Not read: Unreal.
    - **Rejected:** (B), `"Body": { "motion": "Static" }`, by which every wall carries a velocity and pushes it never
      uses and a game's processor over `Body` visits the level; and (C), a model's alone, which leaves a prefab of boxes
      its seams.
  - **Measured for the build** (`big.cpp`, beside it):
    - **Its shapes are gathered and made into one compound once,** 0.52 ms for 5,000. Made again at each shape given, as
      a body that moves is (question 38), 1,000 take 40 ms and 5,000 a second, since each remakes them all.
    - **Jolt numbers a body's shape and the triangle in it in 32 bits together.** A mesh of 100,352 triangles takes 21, so
      2,048 shapes fit in a body with it, one of 204,800 leaves 512, and one of a million 128. A shape past it is refused
      at load, and the fix is a line: the part with the most triangles takes a `StaticBody` of its own.
- **2026-12-29, built: questions 59 and 60, a placed model's collision** (the 111th session; KYR-10's part 4, its last
  step), test-first. What was settled while building, by the rules, is here for the owner to object to.
  - **How it goes.** The reader gives each part `collide` covers a `Collider` as it gives a part its `Mesh`, so a record
    lays over it or drops it by the rules every component has, and the build and the loader refuse in the same words. The
    highest entity placing the model gets the `StaticBody`, unless it or one below it, above the part, holds a body.
  - **Settled while building:**
    - **A part whose records drop its `Mesh` still collides as its file's mesh:** drawn as nothing and solid is what a
      level's blocking pieces are.
    - **A `collide` covering no mesh is refused,** and so is one where no model is placed, each naming its fix.
    - **A shape names no collision layer of its own:** it is in its body's, so a part in another layer takes a body.
      `kyoten collision-layers` lists each shape in its body's, naming the body.
    - **A listed part is held as a named one is:** a `StaticBody` or a shape of one that a processor moves is refused at
      build, and so are triangles under a dynamic body.
    - **A file whose parts collide otherwise than the build's is refused at load,** as one whose meshes differ is.
    - **A placement's `collide` stands beside its own `model` alone;** one naming a prefab takes the prefab's. A mod's
      placement that collides, in a game none of whose did as it was built, is refused at load, and so is the reverse.
  - **A sheared part collides as it is drawn.** A part turned under one scaled unevenly has no square corners, and a solver
    scales a shape along its own axes alone, so its hull or triangles are made of its points where the shear puts them, as
    Unity bakes a mesh collider there again, shared by every collider of that mesh sheared the same. A box stays the
    nearest fit ([components.md](components.md) § Decided, 2026-12-07).
  - **A place flattened to nothing is refused,** a collider's or a body's. It has no rotation, and one turned under a
    parent scaled to 0 kept a nearest scale above 0, so it reached the backend with a rotation that was no number. A
    mutation of the sheared shapes found it.
  - **A scene edited after the build to place no model loads,** where it was refused, naming the engine's own prefab: a
    fault of the 109th session's, with or without `collide`.
  - **Its shapes are made at load,** the stopgap question 40 names, until KYR-99 makes them at build.
  - **Held by** 30 of the engine's cases of the reader, 10 of its physics cases, 8 of Jolt's adapter's, and `physical`, which
    places `house.glb` as triangles and as hulls, with a branch turned off and a kinematic door, and checks each body and
    shape its fake backend is asked for, then two content files edited after the build.
  - **Its mutations:** the engine's 71, 40 of the reader's half, 21 of the physics' and 10 of the adapter's, are each caught.
    Five of the reader's were not at first: two showed a check made twice, one test now, and three cases were added or
    sharpened, as two of the physics' were. **The tool's 24 are each caught too,** two by cases added since: a model that
    collides nested in another is one body with it, the outer one's, and a model of which one part collides, one a record
    names, has a body.
- **2026-12-31, the owner: questions 65 and 66, each (A), a ray asked of the physics world** (the 113th session, asked in
  full in the chat as fps's first weapon was laid out from the code: "All as recommended"). Questions 67 and 68, asked
  with them, are [examples.md](examples.md)'s and [components.md](components.md)'s.
  65. **Question 65, (A): a processor asks by a direct call, answered at once.** It takes the ray query by `const ref`, a
      contract of the world tier that physics implements (architecture.md § Decided, 2026-11-04), as it takes
      `CurrentValue<C>`, so AI and audio ask without importing physics. A call gives where the ray starts, its direction,
      its range, the collision layer it is cast as, and an entity to ignore, whose body and every body below it the ray
      passes: a ray from the player's head starts inside the player's own body.
      - **What it sees is the bodies as they are when it is asked:** in Constraints, ordered after physics, as this step
        left them; in Update, as the last step did. One in Constraints with no order against physics' writers is refused
        at build, naming the fix, as any two processors that conflict are.
      - **Rejected:** (B), a component physics fills once a step, as Godot's `RayCast3D` and Avian's `RayCaster` are: it is
        cast every step whether or not anyone fires, and a shotgun's eight pellets take eight; and (C), both, since a game
        writes (B) as a short processor over (A), and kyoten keeps one way to do a thing.
  66. **Question 66, (A): a ray is cast as one collision layer, and the collision matrix alone says what it meets.** The
      game adds a row, `{ "name": "Shot", "meets": ["Default", "Enemy"] }`, which no body need be in, and the weapon's
      record names it. A flying projectile can be in the same one. It narrows question 20's "a ray names the layers it can
      hit", as question 35 narrowed a body's. A game that names no collision layer casts as `Default`, which meets
      everything.
      - **Rejected:** (B), a list of collision layers on each weapon, Unity's and Godot's mask: a collision layer added
        later is missed, silently, by every weapon whose list nobody updated, question 35's reason; and (C), both. What
        (A) costs is a row of the matrix for each distinct kind of ray.
  - **The peers, read at source this session, but where said:**

    | Engine | How a ray is asked | What it meets | Keeping the shooter out | What a hit names |
    |---|---|---|---|---|
    | Unity 6000 | `Physics.Raycast` | a layer mask on the call | the mask; a collider the ray starts inside is not met | the collider and its rigidbody |
    | Unity Physics (ECS) 1.4 | `CollisionWorld.CastRay` | a `CollisionFilter`, `BelongsTo` and `CollidesWith`: "Both objects must want to collide with each other" | none seen | the body's entity, and a `ColliderKey` for the part |
    | Unreal 5.9, its documentation | `LineTraceSingleByChannel`, `ByObjectType`, `ByProfile` | what "RESPONDS to the given TraceChannel", or a set of object types | a list of actors | the actor, the component, the bone |
    | Godot | `intersect_ray`; or `RayCast3D`, once a physics frame | a mask: every layer on the call, layer 1 on the node | a list; the node passes its parent | the collider, and its shape's index |
    | Avian | `SpatialQuery::cast_ray`; or a `RayCaster` component | a mask, all by default | a set of entities | the collider's entity |
    | Rapier, bevy_rapier 0.37 | `cast_ray` | everything, unless given flags, groups or a test | one collider, or a whole body | the collider |
    | PhysX 5.6 | `raycast` | every static and dynamic body, unless given a mask or a callback | the callback | the actor and the shape |
    | Jolt | `CastRay` | everything, or as an object layer through its table | a body filter | the body, and a sub shape id |

    Unreal's trace channel, Unity's `BelongsTo` and Jolt's layer filter are (A)'s shape. Not read: Lyra, Unreal's FPS
    template, and whether Jolt allows a query during a step, which kyoten never makes.
  - **Settled with them and reported, for the owner to object to:**
    - **A hit names the part struck and its body:** the entity whose collider was met, and the body's entity it is a
      shape of, the same entity for a body of one shape; with the point, the surface's normal and the distance.
      `@kama/jolt`'s hit names the body alone, though the id Jolt hands back says which shape: its JOLT-23 comes first.
    - **The nearest hit only.** Every hit along a ray, for a shot that passes through things, is **KYR-106**, on
      `@kama/jolt`'s JOLT-12.
- **2026-12-31, built: questions 65 and 66, the ray** (the 113th session), test-first. What was settled while building, by
  the rules, is here for the owner to object to.
  - **What a game writes:** `const ref RayQuery rays` on a processor of any phase, then `rays.closest(from: eye, direction:
    ahead, range: 100.0, layer: gun.layer, ignoring: me)`, `from` a transform's `world()`. It answers a `RayHit`, the
    collider and the body as handles, where, the normal and the distance, or none. The contract and the hit are the world
    tier's (`kyoten::world`); `Physics<B>` answers through the backend's `castRay`, and the generated world lends it to each
    call, as it lends `CurrentValue<C>`.
  - **A collision layer in a component's field is a `CollisionLayerId`,** the frame tier's, as a `SoundId` is: a record
    writes it by name, `"layer": "Shot"`, which the build and the loader check against the game's collision matrix in the
    same words. `CollisionLayer`, the component, keeps its own form, since its value hook moves the body.
  - **Settled while building:**
    - **It is scheduled as a read of the physics world:** a processor of Constraints orders itself after
      `kyoten::physics::readChildBodies`, the last that writes it, and with no order the build refuses it, naming both.
      In Update and Output nothing writes the physics world, so it needs none.
    - **A game that names no physics backend is refused,** naming the key that names one. So is the query taken by `ref` or
      by value, and one a hook asks for, since the bodies around a row are being made as its hook runs.
    - **What a scene placed is met from the first Update,** before the first step: the bodies are made ready at the top of
      a pass that asks (`readyRays`), since Jolt's static bodies of several shapes are put together when first needed.
    - **A ray that starts inside a body meets it at once,** at no distance, its normal back along the ray, PhysX's rule:
      Jolt gives no normal there, and a gun pushed into a wall hits the wall.
    - **A direction of any length is taken as a direction;** one of no length, or a range not above 0, meets nothing.
    - **A character is met by its own entity,** through the inner body a solid one carries.
    - **A ray crosses zones:** where it starts is moved into the physics world's own frame, and the place it met is
      answered in the zone it started from.
    - **Not built:** a world component naming a collision layer, refused as a world component naming a sound is.
  - **`@kama/jolt` 0.1.5** names the part a ray or a swept shape met (its JOLT-23), which is what a body of several shapes
    needs to answer which.
  - **Held by** 12 of the engine's cases on the fake backend, 10 of Jolt's adapter's, all ten red on an adapter that answers
    nothing, and in the tool's tests `physical`, whose sights ask in Update, Constraints and Output, with the refusals
    beside it and on `processors`; then by fps's gun ([examples.md](examples.md) § Decided, 2026-12-31).
- **2026-12-07, built: the first game on the module, fps's player** (the sixty-sixth session;
  [examples.md](examples.md) § Decided, 2026-12-07, its built entry, has the game, its cases and its mutations). What
  it showed of the module:
  - a game names the backend in one record and depends on `@kyoten/physics_jolt`, and its own code touches the
    character's components alone, `CharacterMotion` written and `CharacterGround` read, never Jolt;
  - `@kama/jolt` declares its modules' `importsOnly` (kama-jolt `4b68be8`), so the tool's fence passes a game with
    Jolt behind it;
  - a game's debug build compiles Jolt optimized by naming `"@kama/jolt"` in its `debug.optimize`;
  - the game's web code with Jolt in it is 604,420 B, 255,686 B over the hello cube's on the same compilers.

- **2026-12-07, built: Jolt's adapter, `physics_jolt/`** (the sixty-fifth session), in one commit on kyoten's pin,
  `0.9.1073+g07679969`, gated by `tools/test.sh`, test-first on the contract as `kyoten::physics` calls it, with
  kama-jolt `a1239c4` beside it. What was settled while building, by the rules, is reported for the owner to object to.
  - **What it is:** the package `@kyoten/physics_jolt` (`physics_jolt/`, a member of kyoten's workspace with
    `../kama-jolt`), one module whose `importsOnly` names `std::math`, `std::collections`, `kyoten::physics` and `jolt`.
    `physics_jolt::Jolt` implements `PhysicsBackend<This>` on `@kama/jolt`: a game names it in its root records and
    depends on its package, and never imports Jolt. Its tests are one program, `physics_jolt/tests/`, and its
    `THIRD-PARTY-NOTICES.md` holds Jolt's and joltc's notices, verbatim from kama-jolt's vendored trees.
  - **Settled: Jolt's two layers, as its HelloWorld lays them:** static bodies in one, and a character and its inner
    body in the other, which meets both.
  - **Settled: a character stands on its position, as Jolt's samples stand theirs:** its capsule is raised by half its
    height (`shapeOffset`), and only contacts below its lower half sphere's centre hold it up (a supporting plane at its
    radius). A character exactly twice its radius tall is a sphere.
  - **Settled: a solid character carries an inner body 0.9 of its size,** Jolt's character sample's
    `cInnerShapeFraction`, in the moving layer, which rays and bodies meet and its own moves pass through; one that is
    not solid carries none.
  - **Settled: a move is Jolt's `ExtendedUpdate` at the velocity asked,** with Jolt's defaults and the character's own
    step height: it climbs a step up to `stepHeight` and keeps to the floor under a walk, 0.5 m down.
  - **Settled: the velocity it answers is the one asked less what the move met,** as the fake's is (the third built
    entry's settled velocity): Jolt keeps the velocity asked (`GetLinearVelocity`), and its character sample works the
    rest out from the ground state, so the adapter works it out once. What pushes into each surface the move met is
    taken away, relative to that surface's own velocity; a surface too steep to stand on whose normal points up is
    first held as a wall on its horizontal part, as Jolt's own solver holds it, so a character slides down it and never
    up; nothing it met lifts it past the velocity asked or the ground's, so sliding up a ramp or over a step's edge is
    the move's and not the velocity's; and standing on the ground, unless it asked to rise off it, its vertical part is
    the ground's. Found by the cases: without them a character walking up a ramp kept 1.42 m/s upward, one at a step's
    edge 1.78, and one thrown into a steep face 26 m/s, each of which a game carrying its fall would have flown on.
  - **Settled: a placed character finds its contacts again where it was put,** Jolt's `RefreshContacts`, as Jolt advises
    after a teleport. Found by the cases: an update starts from what the character stood on before it moved, so one set
    in the air above a floor it stood on stuck back down to it. kama-jolt `a1239c4` binds it,
    `refreshCharacterContacts`, test-first, its gate green.
  - **Settled: Jolt's ground states map to kyoten's three:** on the ground is `Ground`, on steep ground `Steep`, and
    both touching something that does not hold it up and touching nothing are `Air`. In the air, the ground's normal is
    up and its velocity none.
  - **Settled: a step is Jolt's update in one collision step per 1/60 s, rounded up,** at most 64, as Jolt advises.
  - **A stopgap, named: a step's report is not read.** Jolt reports a step that ran out of room for body pairs or
    contacts; no step of a world of static bodies and characters can, and nothing reaches the module until the
    contract's step answers it, with dynamic bodies.
  - **Settled: characters meet each other by their capsules, solid or not,** as `@kama/jolt` gives every character
    Jolt's `CharacterVsCharacterCollisionSimple`: a walker stops at the two radii apart and Jolt's padding of each, 2 cm.
    A character's inner body is for rays and bodies, so `solid` decides only those, as `Character` says.
  - **Its tests:** 31 cases on the contract and on `Physics<Jolt>` run as a generated world runs it: settings refused
    and made; static boxes refused below Jolt's convex radius, turned as asked, refused at the body limit and freed;
    characters refused by shape and by the body limit, solid and not, their ids not reused, and meeting one another;
    standing, the kept fall on the floor, a move in the air, a fall and its landing, a jump, a low jump's hop; a wall
    and a ceiling; steps climbed and not, a step's edge, a ramp, a jump smaller than a ramp's rise, rising into a
    ramp's foot, and a steep face; a slope steeper than `maxSlope` and one below it, and its normal; falling beside a
    wall; jumping off steep ground into it; placed in the air and past a wall; a world in zone (1, 0, 0); and a walk
    over a level, hashed each step, run twice alike, its hash recorded on Windows natively and held on every leg.
    22 of 27 mutations of the adapter caught: 19 at first, then 3 after the cases were sharpened (the lift's cap, the
    ground's vertical part under a small jump, Jolt's cancel before a move). Five are shown equivalent while every
    body is static and the contract has no queries: gravity, which moves only dynamic bodies; the inner body's size,
    which characters never meet; the ground's velocity, none on a static body or an inner body, which Jolt places
    without a velocity (`SetPositionAndRotation`); the collision steps' floor of one, which only a step under
    1/60,000 s reaches; and a clip at no depth, which subtracts nothing.
  - **Its legs:** natively and on wasm under node, debug and release, in `tools/test.sh`, 31 of 31 on each, the walk
    hashing to the one recorded natively on Windows on all four, so Jolt's determinism holds between native and the
    web on the adapter's own moves, and Closure ran over the release leg's JS. The web legs waited on the frame guard:
    Jolt's deepest queries keep frames over 32 KiB, which the guard refused until the owner's answer of 2026-12-07
    (question 16; [components.md](components.md) § Decided, 2026-12-07).
  - **Built with it: `kyoten check` refuses a game that names `@kama/jolt` among its dependencies** (question 6, games
    never touch Jolt), naming the backend that reaches it and the root records' `backends` entry. kama resolves an
    import against the importing package's own dependencies, so naming it is the only way any of a game's modules
    could import it, and the rule reads the manifest alone. Test-first on the new fixture `jolted`, `bare` with that
    one fault and its dependencies installed: its three cases red on the tool before the rule, then green; the
    rule not called and its list emptied are the old tool, and its match inverted was caught once the refusal named
    the dependency it found, by "its other dependency, the engine, is not refused".
  - **Found on the way, filed: KY-77,** a manifest's flag cannot be gated on the C compiler's family. The guard's
    `-Werror=frame-larger-than` is clang's spelling; gcc refuses it on every file, so no kyoten program builds with
    gcc, as Linux and the Steam Deck name `cc`. Not on the FPS path; nothing changed for it.

- **2026-12-06, built: `kyoten::physics` with a fake backend, a gain hook that may refuse its row, and the zone grid**
  (the sixty-fifth session), in one commit on kyoten's pin, `0.9.1073+g07679969`, gated by `tools/test.sh`,
  test-first: the engine's tests on a fake backend, and the tool's on the new game `physical`, which names a fake
  backend of its own, and on `staged` and `mishooked`. What was settled while building, by the rules, is reported for
  the owner to object to.
  - **What it is:**
    - **The engine module `kyoten::physics`** (`engine/src/physics/`, tier Module, importing `std::math`,
      `std::collections`, the frame tier and the world tier): the contract `PhysicsBackend`, the world component
      `Physics<B>`, the components of question 9, two hooks for each of `Collider` and `Character`, and two processors
      in Constraints, `moveCharacters` then `simulate`.
    - **The contract, as small as step 12 needs:** a fallible constructor from `PhysicsSettings` (gravity, and the
      bodies, body pairs and contacts it holds); a static body added, a box at a position and rotation, and removed; a
      character added from its `Character` at a position, removed, placed, and moved at a velocity for a step's length,
      answering where it ended and what it stands on; and a step. Each add may refuse, `PhysicsRefused`: settings, the
      bodies it holds, or a shape it cannot hold, each naming what to change.
    - **`Physics<B>`** keeps each entity's body and character beside its handle, and its frame's centre, the origin's
      zone (the stopgap question 11's settled items name).
    - **Question 14 in the tool:** a gain hook may return `Result<Unit, E>`; the generated world's `gained(who:)`
      returns each refusal, which the loader adds to the load's, naming what made the row and its file, and the run
      ends with 1. A gain hook returning anything else, and a lose hook returning anything, are refused on the record's
      line. kama's answer now carries a function's resolved return type, and the tool's cache of it is format 4.
    - **Question 15:** `kyoten::world::ZoneGrid`, the generated world's `grid` in place of its zone size, made from the
      scene's; a processor or hook takes it as `const ref ZoneGrid`, and `ref` or by value is refused, naming
      `const ref`.
  - **Settled: a `Collider`'s `Box` is a unit box its entity's `Transform` scales, as a `Mesh`'s `Box` is,** so what is
    drawn is what collides; turned as its transform is, and sized by its scale's magnitudes, so a mirrored scale sizes
    it as the unmirrored one.
  - **Settled: a `Character` stands on its entity's origin, so its `Transform` is at its feet,** and keeps its own
    sizes, which its transform's scale does not change: 1.8 m tall, a person's height; a 0.3 m radius, ground up to 50
    degrees and steps up to 0.4 m, Jolt's; and solid.
  - **Settled: gravity is the game's,** in the velocity it writes into `CharacterMotion`, as Jolt's character sample adds
    it, so a game chooses how its player falls; `PhysicsSettings`' gravity is the bodies'.
  - **Settled: `CharacterGround` also holds the character's velocity after its move,** what it asked less what it met,
    so a game carries its fall in it without asking where the character stands, as Godot's `move_and_slide` leaves
    `velocity` slid along what it met and Unreal's character movement drops a landing's fall. Jolt keeps the velocity
    asked (`GetLinearVelocity`), and its character sample works the rest out from the ground state, so a backend on
    Jolt works it out once, for every game.
  - **Settled: the module writes a moved character's position into its own zone, as an offset, without placing it,** so
    the move blends; a game's `place`, a teleport, advances the transform's cuts, and the module places the character
    there before its next move.
  - **Settled: `PhysicsSettings`' sizes are Jolt's samples'** (10,240 bodies, 65,536 body pairs, 10,240 contacts), set
    in the world record's `Physics`.
  - **Settled: the tool cannot ask that a gain hook's `E` is an `Error`** (KY-75), so kama's check of the generated
    passes refuses one with no `message()`, naming the generated file, the stopgap KY-75 already names. KY-75 is
    closed since 2026-12-09, and the tool's check of a hook's `E`, from what kama says it implements, is not yet
    written: until it is, kama's refusal still names the generated file.
  - **Settled, found while testing: Output sees a character's `Transform` blended between its last two steps,** as it
    is drawn, as every transform written in Constraints is: the first frame shows the player where it was placed, and
    each later one trails the backend by up to a step. Step 12's camera, which follows the player, reads it the same way.
  - **Its tests:** the engine's 1167 cases, 13 new, on a fake backend that logs what it is asked and moves a point over a
    floor, its 21 mutations each caught. The tool's 610 cases, 22 new, each seen red against the tool before it:
    `physical` run natively, its player placed, falling to the floor and walking on, its three static bodies and its
    character counted each frame, frame `i` after `i` steps, and refused at load over its `bodies`, naming the two rows
    refused and not the two before them; `staged`'s hooks and processors reading the grid, 32 m and not the default, and
    its load refused over its stage's limit; and `mishooked` refused over a gain hook returning a value, a lose hook
    returning a `Result`, and the grid taken by `ref` and by value. 19 of 20 mutations of the tool caught; one is shown
    equivalent, a loader's row made counted when a hook refused it, since a refused load discards its count. The grid's
    two mutations, a fresh 64 m grid handed to a hook and to a processor, were first caught only by kama refusing the
    generated file, which did not import `ZoneGrid`; run again with the import added, a control with the import alone
    green, each was caught on the value. The red run against the old tool also found three cases that passed with
    nothing generated, reading the files an earlier run left or saying only what was not refused; each now holds that
    its run got as far as it says.
  - **fps's web code is 27 B more,** 347,722 B, all of it wasm: the zone size's assert now sits in `ZoneGrid.of`, so
    its location names `zone_grid.kama` in place of the generated world's file, which compressed beside the other
    generated files' names (13 B more raw). The world the tool before it generates, built on the same engine, measures
    the record's 347,695 B, so the grid is the whole of it. Its record was raised with that reason, written by
    `tools/update-web-size.sh`. The gate's first run failed on the record alone, every other leg green: the engine's
    1167 cases on every leg, the tool's 610, `kyoten check`, fps's frames and its 15 lines.
  - **The gate green in 4,846 s** on the final tree: the engine's 1167 cases on every leg, the tool's 610, the frames
    held 2, 6, 6 and 6 (fps natively and in the browsers, spin, bare), fps's 15 lines and its web code held to its
    records.
- **2026-12-06, built: hooks in the tool** (the sixty-fifth session), in one commit on kyoten's pin,
  `0.9.1073+g07679969`, gated by `tools/test.sh`, test-first, on the fixtures: `solver`'s `Body` naming both hooks,
  `solver::extra`'s `Spark` one reaching the stage, the game `staged` naming its own, `misstaged` refused over two, and
  `mishooked` refused over each way a hook falls short. What was settled while building, by the rules, is reported for
  the owner to object to.
  - **What it is:** a component record names its hooks, `"onGain"` and `"onLose"`, each a processor of its module by
    name, which the engine's records read. The tool checks each as a processor, its parameters and that it returns
    nothing, and runs a row's gain hooks as the row is made at load: the generated world's `gained(who:)`, which the
    loader calls after each row it makes, so they run in handle order across families, and which `Create<P>` and
    `Gain<C>` call when they are built. A lose hook is checked and called nowhere until `Destroy` and `Lose<C>` are.
  - **Settled: a row's hooks run in its components' full paths' order,** not its columns', so a row runs them in the
    same order whichever family holds it.
  - **Settled: a hook reads the row it runs for and writes world components:** a row's component by `ref` is refused,
    naming `const ref`, since a hook keeps state outside the row, which question 13 makes it for. Bevy's hooks and
    flecs' observers may write the entity; a hook that writes its row is a widening when a game needs one, breaking
    nothing.
  - **Settled: a hook takes no step's time,** since it runs as a row is made or removed, outside a step, and **is not
    scheduled too,** refused naming the processor to take out of `processors`.
  - **Settled: a prefab holds every component its components' hooks take,** refused naming the component to add to the
    hooked component's `requires` or to the prefab, since a row whose hook could not be called would gain no body and
    say nothing.
  - **Settled: a dependency's hook reaching a module left out for its missing backend leaves its component out:** a
    prefab listing it is refused, naming the backend to add, as a prefab reaching that module is; a game's own is
    refused as its processors are. A world component names no hook, since no row gains or loses it, and a hook names a
    function of its component's own module.
  - **Its tests:** the tool's 588 cases, 21 new, 20 of 22 mutations caught. Two are shown equivalent: the returns
    after a hook's signature is refused and after its parameters are, since a refused hook is never called, the run
    refused already. One, a left-out library's hooks checked all the same, was caught only once a fixture was added,
    the library `leftout`, whose component's hook names no function. The engine's 1154, its 1 new caught by 2
    mutations, each hook's wire name changed.

- **2026-12-06, built: the tool learns a module that takes a backend** (the sixty-fifth session), in one commit on
  kyoten's pin, `0.9.1073+g07679969`, gated by `tools/test.sh`, test-first, on fixtures shaped as `kyoten::physics` will
  be: the library `solver`, whose world components `Stage<S>` and `Journal<S>` each own a backend of its contract
  `Solver`, the game `staged` naming one, `unstaged` naming none and reaching nothing of `solver`'s, and four refused:
  `miswired`, the library `wired`, `misstaged` and `wrongstage`. What was settled while building, by the rules, is
  reported for the owner to object to.
  - **What it is:**
    - **A dependency's processors are scheduled as a game's are:** its modules' rates, groups, orders, `first` and
      `last`, from each of its records files that holds any of them, a component or not. kama's answer about a
      dependency now keeps its functions and constructors, and the tool's cache of it is format 3.
    - **A world component may be a `type resource` or generic,** and one that is either is made before the world by
      `public ctor Result<Self, E> make(S settings)`: its settings start from their `default ctor`, the world record is
      laid over them, and a refusal is printed at load, naming the record's file, or the root records file when no
      record names the world component, and the run ends with 1. The world's constructor takes each, so no world holds
      one unmade. The tool refuses one with no such constructor, naming the one to declare.
    - **The game's root records file names each backend** (`"backends": { "solver::Stage": "staged::sim::Quick" }`),
      refused in any other module's records and in a library's. The generated world holds `Stage<Quick>`, and a generic
      processor handed it is called with kama inferring the backend.
    - **A module whose world component takes a backend the game names none for is left out,** its processors and those
      of any dependency module reaching it. A game reaching it, by a prefab or a processor, is refused, naming the line
      to add to its root records file.
  - **Settled: a module is in a game with every backend it takes.** A game naming a backend for one of a module's world
    components and none for another is refused, naming the one to add.
  - **Settled: the generated passes import the backend of each world component a processor takes.** kama checks a call
    whose inferred type argument is a type of another module that the calling file does not import, then leaves it
    uninstantiated in the C (**KY-76**, filed with its repro). **A stopgap, named:** the import goes when KY-76 is
    fixed. The first build named the type arguments in the call instead (`settle::<Quick>(…)`), in the order the
    parameters first name them, since kama's answer lists no type parameters (KY-75); the mutation pass showed the
    import alone suffices, so the call names none and no order is guessed. **Gone on 2026-12-07:** kama 0.9.1077
    (its KR-477) instantiates the call, the pin moved to 0.9.1085, and the passes import no backend, which a case of
    the tool's tests holds on the `staged` fixture (red with the import, green without it).
  - **Settled: the world record names a world component by its bare name while one exported type has it,** and by its
    full path always, as a prefab names a component; `solver::Journal` beside the game's own `Journal` is named by its
    full path alone.
  - **Settled: a type with type arguments is written in generated code as kama resolves it,** each path in it imported:
    a world component's error `LogRefused<int32, LogSettings>`.
  - **Settled: a dependency library that has dependencies of its own is installed itself,** since the tool asks kama
    about each dependency from its own root; the engine is, through the workspace.
  - **Its tests:** the tool's tests program has 567 cases, 60 of them new: `staged` run natively and on wasm, debug
    and release, its steps, its groups' iterations and its orders held frame by frame, and each refusal on its line.
    71 of 75 mutations of the tool caught. Two were shown equivalent: an empty backend path, which the import set
    writes as no entry, and a refused game's generic world component, never emitted since the game is refused first.
    Two were not caught and showed their code was not needed, so it was removed: the call's type arguments, and the
    flag saying a function is generic. The engine's records read the root records' `backends`, 2 of its 1153 cases,
    both caught by one mutation, the field's wire name changed.

- **2026-12-05, built: the Jolt package's queries** (the sixty-fourth session; kama-jolt `d539ee8`, its JOLT-2),
  test-first. What was settled while building, by the rules, is reported for the owner to object to, each recorded
  with its reason in kama-jolt's `AGENTS.jolt.md`.
  - **What it is:** a ray and a swept shape, each answering the closest hit: the body, the fraction of the way, the
    point, the normal, and for a shape that starts inside a body how deep it is. A character is met through its inner
    body alone, so kyoten's player is hit by an enemy's ray only if it carries one.
  - **Settled: a query meets a body by layer in either of two ways, the program's choice,** since the engines differ
    and kyoten is general purpose: as a layer, by the system's collision table (Jolt's default filters, Unreal's trace
    channels), or over a set of layers whatever the table says (Unity's and Godot's layer masks). Bodies are ignored by
    id on either, such as a character's own inner body.
  - **Settled: queries go through the package's own C++ seam,** since joltc's casts take their filters as callbacks set
    once for the whole process, so two filters could not be in use at once.
  - **Settled: Jolt's default query settings,** but for one: a shape that starts inside a body answers its deepest
    point and depth, as Unreal's sweep does, so a program can push it out.
  - **Settled: the closest hit only, for now,** what the player needs. Every hit and overlap tests are the package's
    JOLT-12; Jolt answers those in no fixed order, so they will be sorted before a program sees them.
  - **Settled: a hit names its body, never a character.** kyoten's module keeps its own map from body to entity.
  - **The hash's scene gains 29 rays and two sweeps,** every one meeting a body, re-recorded for that reason, equal on
    all four legs and at three thread counts.
  - **Its tests:** 163 cases natively and 162 on wasm, debug and release, and 15 misuses on every leg. 57 of 60
    mutations caught. One survivor sharpened a case (a shape starting inside a body is now held to the point on the
    body). Three are shown equivalent: a set's broad-phase pruning, a layer kept twice, and a ray's unread depth.

- **2026-12-05, built: the Jolt package's character controller** (the sixty-fourth session; kama-jolt `ad443c2`, its
  JOLT-1), test-first. What was settled while building, by the rules, is reported for the owner to object to, each
  recorded with its reason in kama-jolt's `AGENTS.jolt.md`.
  - **What it is:** Jolt's `CharacterVirtual` on a capsule, owned by the system and handed out by id as a body is; its
    update and extended update (stairs, sticking to the floor); its position, rotation and velocity; the ground's state,
    position, normal, velocity and body; its contacts; and an inner body when asked, as the owner answered (A).
  - **The hash's scene gains two characters** walking into the pyramid, one with an inner body, re-recorded for that
    reason, equal on all four legs and at three thread counts.
  - **Found reading Jolt, and held by cases, for the player at step 12:**
    - an update moves a character and leaves its velocity as set, a wall or a landing included, so gravity and stopping
      are the program's;
    - only the extended update changes the velocity, on steep ground, cancelling what pushes into the slope;
    - a character standing on a walkable slope creeps down it by whatever gravity the program gives it while it stands.
      Jolt's own scene gives one step's worth (0.02 m in half a second on 30 degrees); given none, it holds.
  - **Settled: the system numbers its characters from 1,** since Jolt's `CharacterID` comes from a process-wide counter,
    so a program's ids are the same on every run.
  - **Settled: characters meet each other through Jolt's simple checker,** brute force, as Jolt's samples and
    determinism scene do. A crowd wants Jolt's advised hierarchical one, kama-jolt's JOLT-11.
  - **Settled: a character's defaults are read from Jolt through the seam,** since joltc's own reader leaks a shape on
    every call at its pin.
  - **Settled: no `updateGroundVelocity` until bodies can be moved;** a character whose inner body Jolt could not make
    is refused as `BodyLimit`.
  - **The package's panics are held at last:** the tests program, given `misuse <name>`, makes one misuse, and the gate
    holds each of the 13 to a failing exit and its message on every leg.
  - **Its tests:** 142 cases natively and 141 on wasm, debug and release. 107 of 112 mutations caught. The 18 that
    first survived sharpened the tests and added the misuse leg. Five are left:
    - back-face mode, enhanced edge removal and hit reduction, which only a triangle mesh shows;
    - the order of two frees, equivalent;
    - a refused character's free, a leak no case can see.

- **2026-12-05, built: the Jolt package's first part** (the sixty-third session; kama-jolt `79c2d03`, pushed to
  `cosmic-canopy/kama-jolt`), test-first. What was settled while building, by the rules, was reported, and the
  owner did not object ("This all sounds good"); each is recorded with its reason in kama-jolt's `AGENTS.jolt.md`.
  - **What it is:** a physics system with its layers and its job system, box and sphere shapes, static, kinematic and
    dynamic bodies added, read back and removed, and a step with its report (kama-jolt's `SPEC.md`).
  - **The determinism hash holds on every leg:** a floor, a pyramid of ten boxes, three spheres and a turned box,
    stepped 240 times, hash the same natively, debug (Jolt at `-O0`) and release, and on wasm under node, debug and
    release, and at 1, 4 and Jolt's default worker threads.
  - **Its tests:** 73 cases natively and 72 on wasm. 63 of 66 mutations caught. The other three are shown equivalent
    from Jolt's code: which broad-phase layer a layer is sorted into, and `optimizeBroadPhase`, which shape only the
    broad phase's trees.
  - **Settled: the sources are what Jolt's CMake compiles** in the decided configuration, 130 of Jolt's and joltc's 3,
    read from its compile commands and copied byte for byte by `tools/vendor-jolt.sh`. The defines it gave each source
    are checked against kama.json's, so a new pin that defines something new fails the script.
  - **Settled: `-DJPH_NO_DEBUG` in place of `NDEBUG`,** so a debug and a release build compile the same Jolt and differ
    only in optimisation, which the hash then holds.
  - **Settled: C++ exceptions and RTTI stay on.** Jolt's CMake turns both off for their overhead alone, but a package's
    `cxxflags` reach every C++ file of a program, another package's included.
  - **Settled: a seam pins the configuration at compile time** (`csrc/seam/`): a build that lost a define or an
    instruction set fails, naming it. It also answers what joltc lacks: the job system's concurrency, and Jolt's
    ceilings on a system's capacities.
  - **Settled: a system is made as asked or refused, never quietly changed.** joltc reads a capacity of 0 as its
    default, and Jolt raises body pairs and contact constraints below 4 and lowers any capacity above its ceiling, so
    `create` refuses those settings. Nothing else can fail, since joltc's start and constructors cannot, so the error
    kinds for them were removed and `PhysicsError` is `@nonExhaustive`.
  - **Measured: Jolt at `-O0` steps about three times slower,** decision 3's cost: a thousand boxes dropped onto a floor
    and stepped 600 times take 0.52 s at `-O0` against 0.17 s optimized (this machine, every core). The package's
    README gives the number with its `debug.optimize` line.
  - **Settled: an x86-64 build needs AVX2,** as Jolt's CMake builds by default. Decision 5's "every platform's own
    vector unit" means AVX2, BMI, POPCNT, LZCNT and F16C on x86-64, which the package's README states.
  - **Found: kama puts every `csources` entry's folder on the include path of every file in the program** (kama-jolt's
    `KAMA_GAPS.md`, KJOLT-1, reproduced on 0.9.1068 with a program of twenty lines). It is kama's design, so a header
    beside a `.c` is found, but Jolt's `Math/Math.h` then shadowed `<math.h>` in kama's own C, on a file system that
    ignores case. The workaround compiles each Jolt source through a one-line wrapper in a folder holding no header.
    The proposal, kama's to decide: `-iquote` for those folders, or an entry that opts out.
