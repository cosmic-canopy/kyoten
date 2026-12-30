# The content delivery tool: delivering a game's built assets

**Status:** draft, split out of KYR-29 on 2026-11-08 as KYR-66. Question 1, its name, is decided for now. Questions
3 to 8 and 10 are decided in part (2026-11-16): how a built asset is keyed, packed, named, matched to the code, hosted,
fetched on the web and checked. Question 4's id scheme, a path, is decided (2026-12-19), and so is the asynchronous
load, built now. What each leaves open, and questions 2, 9, 11 and 12, are still questions. Of the asynchronous load's
four, asked in the eighty-ninth session, all four are decided (2026-12-19). Questions 17 and 18, raised in the
ninetieth session by laying out the manifest and by the probe, are decided (2026-12-19): a component names a file
with a typed asset handle, and the web checks each file's hash in the engine. Question 19, how an asset's kind is
declared, is decided (2026-12-19): one type implementing one contract, in code. Questions 20 and 21, raised in the
ninety-first session by laying out the manifest, are decided (2026-12-19): in development each file is read where it
sits, through the source holding it, and a path names the highest source's file. Questions 22 to 32, raised by building
the load, are decided (2026-12-20 and 21), and so are questions 33 to 37, raised by laying out part 2, a model's mesh
(2026-12-22): a model read once outside the simulation's fence into plain data, the file's materials, a missing or
repeated mesh name refused at build, natively read on the loader thread, and a `.gltf`'s files its own. Questions 38
to 40, raised by building it, are decided and built (2026-12-22). Question 41, how one `Mesh` holds a built-in shape
or a model's mesh, raised by laying out part 2's c3, is decided (2026-12-23): one source, written whole. So is question
42, raised by laying out c3 (2026-12-23): the missing magenta is drawn unlit. So is question 43, raised by building
c3's tool half (2026-12-23): the build reads a model's mesh names through `@kama/graphics`' document read, with no GPU.

## What the vision asks

- **The owner, 2026-11-08,** first calling it the asset manager: "something that kyoten games can use to deliver final
  asset bundles", while cosmic-forge handles most of the raw content creation.
- **Heavy assets are never stored with the code** (the owner, 2026-11-05, [../SPIKE.md](../SPIKE.md) § Standing
  direction): "I just want to make sure we don't store all of the heavy stuff with the code." Three things are kept
  apart:
  - **code and records,** light text in git;
  - **source assets,** authored through cosmic-forge, in whatever store a team uses (git LFS, Perforce, a custom
    store);
  - **built runtime assets,** "produced by asset builds, hosted, and downloaded to developer machines and players by a
    delivery tool". Code and a built asset set must agree on the contract that reads them, "so the delivery tool
    fetches the asset build that matches the code".
- **cosmic-forge stays the general-purpose content-creation component;** kyoten uses it and does not duplicate it
  ([../VISION.md](../VISION.md)).
- **A platform to build, deploy and sell games and content,** "something like Steam or the Unity asset store", which
  kyoten hosts ([../VISION.md](../VISION.md)). It is a separate product, the easy button and never a lock-in
  ([marketplace.md](marketplace.md) § Decided).

## What already exists

**In kyoten, decided:**

- **Records reach a running game through the stack** ([project-database.md](project-database.md) § Decided).
  - In development the loader reads folders through a `RecordSource`: from disk natively, and on wasm from the one
    `.data` file kama's `preloadFiles` packs them into (2026-11-08).
  - A shipped game reads **a pack per source**: its merge patches joined into one JSON file, carrying its source's id,
    version and hash and the commit it was baked from. "On the web a pack is one fetch, at a URL named by its hash, so
    a browser caches it until it changes" (question 8, items 10 and 11, 2026-11-07).
  - **A pack holds records, not heavy assets.**
- **The stack's identity is in every save, replay and match:** each source's id, version and content hash, in order
  (project-database question 11, choice 8).
  - A replay does not record asset contents, as "fixed by the stack's identity"
    ([replay-and-determinism.md](replay-and-determinism.md), question 2).
  - That holds only if a record pins the asset it names (question 4 below).
- **At run time an asset is kind-3 data:** "shared read-only data", a mesh, a clip, a navmesh, held in "an asset store
  loaded with the zone and unchanged while it runs", with the component holding a `Handle`
  ([components.md](components.md) § Decided, question 2's four kinds).
- **Captures** (a wiki's screenshots and clips) live "in the asset store, not in git", each with the recipe that
  retakes it (project-database question 8, item 12).
- **The web's code budget leaves assets out** (150 KB of code for the hello cube), and "assets get a budget of their
  own", rendering question 6 and KYR-10's ([web-and-native.md](web-and-native.md) § Decided).
- **A remote source is a platform capability:** "URIs for dynamic data updates … typically restricted on many consoles
  … but possible on web" ([target-platforms.md](target-platforms.md), question 3).

**Proposed, and settled in part on 2026-11-16 (§ Decided, below):** "a record refers to an asset by id and content
hash, never by embedding it" (SPIKE's standing direction, 2026-11-05). A record names an asset's id, and the asset
manifest holds its hash; the id's scheme is still open.
- It was sent to content-pipeline question 1, project-database questions 2 and 8, and examples question 4.
- Project-database questions 2 and 8 were decided on 2026-11-07 without it.
- An asset's id is a candidate for UUIDv7, as forge's ids are ([components.md](components.md) § Decided, question 8
  part a, choice 3; [project-database.md](project-database.md) question 10).

**In cosmic-forge, planned and unbuilt** ([../research/cosmic-forge.md](../research/cosmic-forge.md) § 4,
*Planned*):
- a Postgres catalogue of assets with "sha256 and URIs";
- a store at `<store>/<uuidv7 date>/<uuidv7>.<ext>` "outside the game repo";
- "bundles keyed to a range of game commits", which is the code-to-asset match the standing direction asks for;
- a provenance sidecar written at publish;
- destinations, "`file://` now, `s3://` later", each copy leaving the machine "confirmed every time".

**In kama:**
- **The package registry** is "a working example of hosting and publishing *code* packages": an index in git on
  Cloudflare Pages, tarballs in an R2 bucket, integrity hashes and signed publishing ([marketplace.md](marketplace.md)).
- **`preloadFiles` and `embedFiles`** bundle files into a wasm build. Fetching assets on demand is kyoten's to build
  ([../research/kama-for-engines.md](../research/kama-for-engines.md)).

**In the peers** ([../research/harvest.md](../research/harvest.md)):
- **FFD** keeps assets beside the executable natively and embeds them on the web. Its tools make a self-contained
  bundle per OS, and its Windows bundle is 55 MB, 31 MB of it a speech model ([../research/web-baseline.md](../research/web-baseline.md)).
- **the-mallow-man** reads external `.ktx2` textures, RGBA8 and BC7 only. BC7 is a desktop format, so the web and a
  Quest would want Basis or ASTC *(inferred there)*.

**Words already in use that a name must not collide with:**
- **"bundle"** already means six things: KYR-10's "bundled on the web", KYR-21's "bundles for Steam", marketplace
  question 2's "project-database bundle", version-manager question 1's "one versioned bundle", forge's "bundles keyed
  to a range of game commits", and the owner's "final asset bundles".
- **"Pack"** is decided as a record source baked for shipping (REFERENCE's vocabulary). Marketplace question 1 also
  says "content packs (assets, characters, audio)".
- **"Asset store"** means the runtime store of kind-3 data (components) and the place outside git where captures live
  (project-database).

## The questions

1. **The name.** *(Decided 2026-11-08, below: the content delivery tool, for now.)*
   - The owner said "asset manager"; the SPIKE and KYR-29 say "delivery tool".
   - In Unreal, the Asset Manager is a runtime object that loads and tracks primary assets *(general knowledge, not
     checked)*, so "asset manager" may read as the runtime loader rather than the delivery side.
   - Whatever it is called, should "bundle" (and "pack", and "asset store") each get one meaning in REFERENCE's
     vocabulary at the same time?
2. **Whom it serves.** The standing direction names developer machines and players. Is it one tool for:
   - a developer fetching the asset build that matches a checkout;
   - CI building and publishing asset builds;
   - a player's install, download and patch;

   or is it two halves, a developer tool and a runtime delivery module, sharing one format?
3. **What a bundle is.** *(Its unit decided 2026-11-16, below: an asset pack holds what loads together. Its relation
   to a pack is still open.)*
   - **Its unit:** a game version, a scene or zone (streaming, KYR-61), a platform, or a content layer (game, DLC, mod).
   - **Its relation to a pack:** is a bundle the heavy half of a pack, shipped and identified together, or separate
     with its own identity?
4. **How a record names an asset.** *(Where the hash lives decided 2026-11-16, below: in the asset manifest, whose hash
   the stack's identity covers. The id's scheme decided 2026-12-19, below: a path inside the content folder.)* The
   open proposal is "by id and content hash":
   - **The id:** forge's UUIDv7, or a name a record already uses?
   - **Where the hash lives:** in each record, or in a manifest the stack's identity covers? This decides whether
     replays and saves pin asset contents as the replay doc assumes.
5. **Matching code and assets.** *(Decided 2026-11-16, below: a lock in the game's repository names the asset
   manifest's hash.)* How a checkout finds the asset build that matches it:
   - forge's "bundles keyed to a range of game commits";
   - a contract version (a record schema, an asset format's version);
   - or a lock file in the game's repository naming the asset build by hash, as `kama.lock` names packages.
6. **Hosting.** *(Decided in part 2026-11-16, below: content-addressed URLs on any static host. A store's own delivery
   where a platform requires it is still open.)* Where built assets live, and who hosts them:
   - any static host or bucket (R2, S3), self-hosted, with the kyoten platform as the easy button and never a lock-in;
   - content-addressed URLs a browser caches by hash, as a pack's are;
   - a store's own delivery (Steam's depots, a console's patching, the Meta Horizon Store) where a platform requires
     it.
7. **Per-platform builds.** *(Decided 2026-11-16, below, with question 3: each platform's built forms go in asset
   packs of their own, so a platform fetches only its own.)* One source asset may need several built forms (BC7 on desktop; Basis or ASTC on the web
   and Quest). Is there a bundle per platform, chosen at download, or a format chosen at load?
8. **The web.** *(The first item decided 2026-11-16, below: fetched when needed. Where assets are kept between
   visits, and the budget, are still open.)*
   - One `preloadFiles` `.data` fetch before `main`, or fetched on demand as zones stream (KYR-61)?
   - Kept where between visits (the HTTP cache, the Cache API, OPFS)?
   - Against which asset budget (rendering question 6)?
   - Every served file needs CORP for the threaded build ([web-and-native.md](web-and-native.md) § Decided).
9. **Native installs and updates.**
   - Assets shipped with the build (KYR-21's bundles), or downloaded at first run?
   - Patched by delta?
   - How DLC and mods bring theirs?
10. **Integrity and trust.** *(The first item decided 2026-11-16, below: every asset's SHA-256 is checked at load.
    Signing and remote sources are still open.)*
    - Verifying a content hash at load.
    - Signing a published bundle, as kama's registry signs packages.
    - What a remote source may do on each platform (the capability above).
11. **The boundary with cosmic-forge** (with content-pipeline questions 1 and 2).
    - forge plans a catalogue, a store, bundles and publish destinations. Does forge publish into the content delivery
      tool's store, or is the tool forge's publish step seen from the game?
    - Which side makes the runtime forms (KTX2 compression, glTF optimization)?
12. **What a game's repository holds.**
    - The lock or manifest of question 5, and a `kyoten` command that fetches and verifies (beside `kyoten generate`).
    - Whether a fresh clone fetches assets before it builds, as it generates code first (KY-28).
    - Whether captures share the store.
13. **How the game asks for a file, and learns it arrived** (the asynchronous load, KYR-10's first part; the eighty-ninth
    session). *(Decided 2026-12-19, below: records ask, and the platform answers between frames.)* A file arrives frames after it is asked for, and a processor never waits or reads past its components.
    - The engine's content module asks for each file a record places, and the platform answers between frames, as it
      answers input (`pumped`), the content module making the file's parts before the next step; a game reads a zone's
      or a file's state (loading, loaded, failed and why), as Godot's `load_threaded_get_status` and Bevy's `load_state`
      are polled.
    - Or a handle a game's own code holds as well, as Bevy's `Handle<A>`, for a file no record names. The owner, asked
      again: "A sounds pretty good... does B buy us anything we need?" Every asset a game loads is named in its records,
      checked at build and hashed in the manifest; a file no record names would be neither. Loading ahead is a layer
      switched to `Loaded`, and a player's own file (an upload, a level editor's) is the platform's file access, not an
      asset.
14. **What waits for a file, at each level of the world** (asked again, 2026-12-19). *(Decided 2026-12-19, below: each
    level reports its state, and each layer says where its entities appear.)* The owner: "We probably need to
    support finer grained loads and streaming. [...] I would imagine each "level of the abstraction" should be able to
    flag completion. Some games may want the entire zone, some may want layer granularity, some may want objects to
    load and pop in." The levels that load, from [components.md](components.md) § Decided (2026-11-06): the scene, one
    active; the zone, a cell of its grid loaded by rings; the layer, spanning every zone, `Off`, `Loaded` or `Active`;
    the block, one layer in one zone, what is loaded; the entity, a prefab placed, a model's parts its children; the
    asset, a file several entities share; and a world store's section. A layer group is a switch with no memory of its
    own, so nothing of its own loads.
    - Each level that loads reports its state (waiting, loaded, failed and why) and its progress; each layer says at
      which level its entities appear, its zone's, its own or each entity's, which a prefab or a placement may override,
      as a Roblox model's streaming mode is set per model; the first step waits for whatever appears whole in the start
      zones; a streaming source may hold the simulation while its own zone loads, as Unreal's "block on slow streaming"
      and Roblox's `StreamingIntegrityMode` do; and a simulated block appears on a step the simulation records, a drawn
      one on each machine as it arrives.
    - Or the same with the choice on the layer alone; or states alone, everything appearing as it arrives and a game's
      own code holding back what it wants, as Godot leaves it to the game.
15. **Where a web build fetches its files from while a game is developed.** *(Decided 2026-12-19, below: the `kyoten`
    tool serves them.)* `kyoten run --target WASM` is `kama run`,
    which serves only the page's build products: kama places a file on the web only preloaded before `main`
    (`preloadFiles`, `assets`). A shipped game's files are on an asset host (question 6), often another origin, where a
    `fetch` with `integrity` must be CORS (Subresource Integrity § 5.3).
    - The `kyoten` tool serving the game's built files itself while it runs a web build, on a port of its own, with
      CORS and CORP, as an asset host serves them, as Unity's Addressables served content from the editor (its Hosting
      Services, documented in 1.20).
    - kama placing files beside the page, never preloaded, which `kama run` serves on the page's origin (a gap to
      file), as Bevy's `assets/` folder sits beside its page; the web half waits for it.
    - Preloaded in development and fetched only when shipped, a stopgap.
16. **The asset manifest: where it lives and when it is written** (question 4's manifest, 2026-11-16's item 6).
    *(Decided 2026-12-19, below: a file the tool writes at `kyoten generate`.)*
    - Written by the tool at `kyoten generate` from the records, one a content layer, a file beside the assets it
      copies into the build named by their hashes, read at start with the records, as Unity's Addressables read their
      catalog, so content can change without a new build of the code.
    - Or compiled into the generated code, with nothing to read at start, and a changed asset a new build.
17. **How a component's field names a file** (the ninetieth session, laying out the manifest at `kyoten generate`).
    *(Decided 2026-12-19, below: a typed asset handle, `Asset<K>`, raw bytes the first kind.)* A
    record names a file by its path (question 4), and the tool hashes each file a record places into the manifest
    (question 16). Part 2's `Mesh` names one (`"model": "models/kit.glb"`), and a game's own component may too, such as
    a `Footsteps` component's `"clip": "sounds/step.ogg"`. The tool reads a component's fields from kama's answer, so it
    can tell a field that names a file only by the field's type. A `string` says nothing. No record names a file until
    part 2, so part 1 needs this answered before anything else.
    - A typed asset handle, `Asset<K>`, beside `Handle` in `kyoten::frame`, `K` the kind of file, which records write as
      the path:
      - **Kinds:** the engine's first is raw bytes, as Unity's `TextAsset` holds a `.bytes` file ("Text assets can also
        store binary data", Unity 6.7's manual). Every kind's reader starts from a file's bytes, so this is the kind
        with no reader, for a file in a format the game reads itself: a tool's baked output, a game's own binary format.
        Data a game writes as JSON stays in records, which are checked, layered and merged, so there is one way to
        write it. A model follows with part 2 and a texture with step 14, and a game may add its own kind, with a
        reader from bytes to its type.
      - **At build:** a path naming no file, or a file its kind does not read, is refused, naming the record.
        `generate` lists the file in the manifest.
      - **At load:** the loader asks for the file, and the entity holding the field appears once it has arrived
        (question 14).
      - **In a processor:** the field holds the asset's handle. A processor reads the asset read-only through the
        kind's store, which it takes as it takes a world component (`const ref Assets<Bytes>`).
      - **It builds kind 3 of [components.md](components.md) § Decided, 2026-11-05,** shared read-only data: "an asset
        store loaded with the zone and unchanged while it runs; the component holds a `Handle`", a snapshot holding
        "the handle only". The manifest's hash pins what a handle names in a save (2026-11-16's item 6).
      - **The peers:** Bevy's `Handle<Mesh>`, written in a scene as `Path("models/…")` and read through
        `Assets<Mesh>::get`; Godot's `Ref<Mesh>` with its type hint; Unreal's `TSoftObjectPtr<UStaticMesh>`; and Unity
        Addressables' `AssetReferenceT<T>`.
    - Or the same handle untyped, `Asset`, the kind told by the file's extension, so a wrong kind is found only when
      read, as Unity's `AssetReference` and Bevy's `UntypedHandle` allow.
    - Or a `string` field, with a record of its own telling the tool which fields name files: two places to keep in
      step.
18. **Why a load failed, on the web** (the ninetieth session's probe, under question 15's entry in § Decided).
    *(Decided 2026-12-19, below: fetched without `integrity`, its bytes counted as they arrive and its hash checked by
    the engine.)* The
    browser refuses a `fetch` given `integrity` with one error when any of four things went wrong: the file is not on
    the asset host (a 404, such as a deploy that missed it), the host sent no CORS header (a misconfigured CDN), the bytes
    differ from the manifest's hash (a stale cache, a damaged or altered copy), or the network dropped. Edge and Chrome
    said `TypeError: Failed to fetch` for each, and Firefox `NetworkError when attempting to fetch resource.`. Natively,
    the loader thread knows which. **And with `integrity`, the page is handed nothing until the whole file has arrived
    and been checked** (the probe's cases 8 and 9), so a loading screen cannot show a file's bytes arriving, which
    question 14 decided it shows.
    - On a refusal, the same URL asked once more without `integrity`, as a `HEAD`: a status names a missing file, a
      second refusal names the host or the network, and a 200 leaves the hash. The browser still checks every file
      itself, and only a failure costs the second request. But a file's progress is still lost; a transfer cut short and
      then answered 200 reads as a wrong hash; and a URL signed for `GET` alone, as an S3 presigned URL is, refuses the
      `HEAD` *(general knowledge, not checked)*.
    - Or every file fetched without `integrity`, its status read, its body read as it streams into wasm memory, and its
      SHA-256 checked by the engine against the manifest before any of it is used:
      - **The hash:** `crypto.subtle`, the browser's own SHA-256, or kama's in wasm. `crypto.subtle` is there on every
        page kyoten can draw on, since WebGPU's `navigator.gpu` and Web Crypto's `crypto.subtle` are both
        `[SecureContext]` in their specs' IDL.
      - **What it gives:** the bytes arrived, for a loading screen; a missing file named by its status; and a wrong
        hash named with both hashes.
      - **Parity:** the check is the native loader thread's, in the same words.
      - **What it amends:** the browser's check, which 2026-11-16's item 9 and 2026-12-19's item 2 decided.
    - Or the refusal reported as it is, with no reason: the browser's console says why, but the game cannot.
19. **How an asset's kind is declared** *(Decided 2026-12-19, below: one type implementing one contract, in code, its
    extensions read through `kama query` once KY-92 closes; amended 2026-12-22 by question 33, a model's reader beside
    its kind.)* (the ninetieth session, laying out question 17's
    `Asset<K>`, which left "a
    kind's contract (its extensions and its reader)" to its layout). Question 17 refuses at build a file its kind does
    not read, so the build must know each kind's extensions. The tool reads a game's declarations through `kama query`
    and runs none of its code.
    - **Probed on the 0.9.1165 pin** (`.scratch/s90/asset-probe/`, `.scratch/ky92/`):
      - `type value Asset<K>`, holding only a `uint32` slot with `K` never stored, compiles with
        `@generate(Serializable, Deserializable)`, as `Handle` does.
      - `kama query` gives a field of it as `"path": "assetprobe::Asset<assetprobe::Bytes>"`, so the tool finds each
        such field and its kind, as it finds `Handle` fields.
      - **A kind can state its extensions in code:** a contract requiring `static fn string extensions();`, which a
        kind implements beside its reader, checks and runs, `K::extensions()` resolved at compile time.
      - **The tool cannot read them there** (KY-92): `kama query` gives a constant's name with neither type nor
        value; a `comptime string` is refused ("`string` owns memory. Build it at run time, as a `const` local or
        what a function returns"); and a contract cannot require a constant ("a `contract` holds no state").
    - **Asked against kama's goals** (the owner: "what is the kama goals production grade answer for 19?"; kama's
      `docs/GOALS.md`):
      - goal 4, "One way to do a thing": a kind is said once, where its reader is;
      - goal 7, "`kama query --json` already exposes what the compiler resolved **about a program**": a tool reads
        what a type states through the compiler, and never from a second copy;
      - and its working principles: a language-surface feature "is decided on its merits against these goals rather
        than deferred until a consumer asks".

      By these, the extensions in records are a workaround for KY-92. components.md's choice 5 (2026-11-05) keeps
      a component's and a processor's facts in records for two reasons: kama refuses an attribute it does not know,
      and layering needs records to be data. No content layer may change what a reader reads, so only the first
      applies to a kind.
    - **A kind is one type implementing one contract, in code:** its reader from a file's bytes, and the extensions
      it reads. A kind lacking either does not compile, where a kind with a records entry may be missing its
      entry. The build reads the extensions through `kama query` once KY-92 closes.
      - **Part 1 waits on nothing:** its one kind, raw bytes, reads any file, so there is no extension to check. The
        check comes with part 2's `Model`.
      - **If KY-92 is still open at part 2,** the stopgap is the extensions in the kind's module's records
        (`"assetKinds": { "Model": { "extensions": ["glb", "gltf"] } }`), which keeps question 17's build refusal
        whole, and is removed when the build reads them from the code.
    - Or the extensions in the kind's module's records for good, beside its `components` record: built today, the
      kind said in two places.
    - Or no extension checked at build, the reader refusing at load, which amends question 17's build refusal.
    - **The peers** state them on the loader, each read by an editor that runs the code: Bevy's
      `fn extensions(&self) -> &[&str]` (`4795b43`, `crates/bevy_asset/src/loader.rs`), Godot's
      `get_recognized_extensions` (`1c20993`, `core/io/resource_loader.h`), and Unity's `[ScriptedImporter(1, "cube")]`
      attribute (Unity 6's manual, Scripted Importers).
    - **Settled with it, for the owner to object to:** a processor takes a kind's store as a read-only parameter,
      `const ref Assets<K>`, which the tool classifies. The loop keeps the stores beside the world, not in it, so a
      snapshot or a rollback copies the handles only, as kind 3 decided. Only the loader writes a store, between
      steps, so a store orders no processor. A store inside the world, a world component, would be copied with every
      snapshot. Reaching an asset with no parameter would be global state, which § Rules refuses. *(Read 2026-12-20,
      with question 22, below: each store a field of the generated world beside its world components, never in a table
      or a world component.)*
20. **In development, whether a file is read where it sits or from a copy the build makes** *(Decided 2026-12-19,
    below: where it sits, through the source holding it.)* (the ninety-first session, laying out the manifest at
    `kyoten generate`). Question 16 decided both that `generate` "copies each into the build named by its hash" and that
    "a file edited since the last `generate` is refused at load". They meet: fps's `content/models/crate.glb` is hashed
    to `9f86…` and copied to `assets/9f86….glb`; the artist exports the crate again; a game started without `generate`
    (from a debugger, `kama run`, later hot reload) loads `9f86….glb`, the old crate, which matches the manifest, so the
    refusal never fires and the edit is unseen. Records are read where they sit, so a record edited after `generate` is
    seen.
    - Read where it sits, natively and through the tool's server on the web, the URL still the file's hash, nothing
      copied until a game ships.
    - Or copied as decided: a build folder movable as it is, an edit unseen until the next `generate`, never refused.
21. **When two content layers hold a file at the same path, which a record gets** *(Decided 2026-12-19, below: the
    highest source's, whole.)* (the ninety-first session). An `Asset<K>` holds one slot in the stack's table, so the
    table needs a rule for a path several layers hold, such as a mod laid above fps holding its own
    `models/crate.glb`.
    - The highest layer's file, replaced whole, as records are replaced by key: a mod or DLC replaces a file without
      touching a record.
    - Or each record naming only the files of its own layer, as Bevy's sources are separate namespaces.
22. **Where the native loader thread lives, and how it reaches a source's file** *(Decided 2026-12-20, below: each
    source's reader, run on the platform's thread.)* (the ninety-second session, laying out step 2, the loader thread,
    from the code). A `spawn` anywhere in a build makes kama build its web page threaded, even in a function nothing
    calls, so the thread must be marked native-only, as `@kama/gpu`'s compile threads are, and in kyoten only the
    platform module may name a target. The file is a source's, in `kyoten::content`, and question 20 decided the source
    holding it reads it.
    - Each source hands the platform a reader of its own, which moves into the one loader thread; the platform decides
      only which thread runs it, and on the web fetches from the asset host instead.
    - Or each source says where its bytes are, a file and a byte range, and the platform reads that place itself, as
      Godot, Defold, O3DE and Unreal split it.
    - Or the thread in `kyoten::content`, which may then name a target for it.
23. **What waits for a file before the states and `appears` are built** *(Decided 2026-12-20, below: the first step,
    for what is built.)* (the ninety-second session). The world is made at load, so an entity naming a file exists
    before its file arrives, and a processor reading it through its kind's store would trap. Holding an entity back
    until its files are in is step 4's and step 5's (question 14), which the order of work put after the web's `fetch`.
    - The first step's wait built now, for one zone and the layer `main`, which appears whole by default.
    - Or the states, `appears` and the first step's wait first, and the store handed to processors after them.
    - Or a stopgap: the game waits for every file before its window opens.
24. **Where a web build gets each source's asset manifest** *(Decided 2026-12-20, below: packed into the `.data` with
    the records.)* (the ninety-third session, laying out step 3, the web's `fetch`, from the code). The generated `run`
    reads each manifest before it makes the world, since each `Asset` field takes its file's slot as a row is made.
    Natively that is a file read; a browser cannot wait on a fetch inside a call, and the web build reads none yet.
    - Packed into the `.data` with the records, and read at start as natively, from the folder `generate` writes.
    - Or fetched by the engine's JS before `main`, as a run dependency, as emscripten's `.data`, Godot's `.pck` and
      Defold's `archive_files.json` are: the page must then know the stack's sources and the host before any kama runs.
    - Or the loop waiting for them before the world is made, each fetched through the loader as a file is, as Unity's
      catalog and Unreal's build manifest arrive while their game runs.
25. **Where a web game finds its asset host** *(Decided 2026-12-20, below: a records setting, beside the page by
    default.)* A shipped game's files are on a static host, often another origin (question 6), and in development on
    the tool's own port, another each run.
    - A records setting, a URL absolute or relative to the page, `assets/` beside the page by default, and the tool's
      development host passed as a run option.
    - Or the page's own config, as Godot's `mainPack` is.
    - Or both, the page overriding the records.
26. **Who hashes a file on the web** *(Decided 2026-12-20, below: kama's own SHA-256, as each piece arrives.)* Question
    18 left it open: `crypto.subtle` or kama's own.
    - kama's own SHA-256 as each piece arrives, the main thread's share held to a limit each tick.
    - Or `crypto.subtle`, once the whole file is in.
27. **Asset files in a web build's `.data`** *(Decided 2026-12-20, below: kama asked for a way to pack records alone,
    KY-96.)* Each game's `preloadFiles` packs its whole content folder, asset files included, so once step 3 fetches
    them a player downloads each file twice.
    - kama giving `preloadFiles` a way to pack records alone, as emscripten's packager's `--exclude` and Godot's export
      filters leave files out.
    - Or records and asset files in separate folders.
    - Or the tool copying the records into a folder of their own, which a game preloads instead.
28. **Where an entity is before it appears** *(Decided 2026-12-21, below: not in the world until it appears.)* (the
    ninety-fifth session, laying out step 4 from the code). An entity whose layer, prefab or placement says `Entity`
    appears once its own files are in, so a file it names may arrive while steps run. Today every start entity is made
    at load and its gain hooks run then, and a processor reading a file not yet in traps.
    - Not in the world: its records laid and checked at load and its files asked for, its tree made between frames
      once its last file arrives, its gain hooks then.
    - Or made at load and held out of every processor and the render list until it appears.
29. **Who reads the loading states** *(Decided 2026-12-21, below: Output alone.)* A level's progress depends on the
    network's and the disk's timing, so two runs of one replay see different numbers at the same step.
    - Output's processors alone, as Output's own state is.
    - Or every phase, a game taking care not to branch its simulation on it.
30. **What runs while the first step waits** *(Decided 2026-12-21, below: Output, over what has appeared.)* An entity
    that says `Entity` and names no file appears before the first step, while the start's other files load.
    - What has appeared drawn each frame, and Output's processors run.
    - Or nothing until the first step, as question 23 built it.
    - Or a loading screen of the engine's own.
31. **What a refused file does** *(Decided 2026-12-21, below: before the first step it ends the run; after it, the file
    and its levels fail and the run goes on; on the web a fetch that may pass is tried again.)* Question 23 built every
    refusal ending the run with 1.
    - Before the first step the run ends with 1. After it the file and every level needing it fail, with why, and the
      run goes on. On the web a fetch that may pass is tried again.
    - Or every refusal ends the run, as built.
    - Or none does, even before the first step.
32. **What a gain hook refusing a tree after the first step leaves** *(Decided 2026-12-21, below: nothing; the tree is
    taken back out.)* (the ninety-sixth session, laying out step 4's loop from the code). When a hook refuses, the
    tree's rows made before it are in their tables and the hooks that took them have run, and the generated world
    cannot take a row back out: `Destroy` is not built, and no `onRemove` hook runs.
    - Taken back out now: each `onRemove` run for each row whose `onAdd` took it, in reverse, each row off the end of
      its table, its handles gone for good.
    - Or the run ended with 1 until `Destroy` is built.
    - Or the tree kept, without what the refusing hook would have done.
33. **Where a model's data lives once it is read** *(Decided 2026-12-22, below: read once outside the fence, into plain
    data the simulation holds.)* (the ninety-seventh session, laying out part 2 from the code). The frame tier, where
    `Mesh`, `Asset<K>` and the kinds live, is fenced, std's pure modules alone, so it names no JSON, no file and no GPU.
    `@kama/graphics`' glTF loader ([rendering.md](rendering.md) § Decided, 2026-12-19, item 2) needs std's JSON reader,
    built on io's streams, and makes GPU-ready objects. So no fenced kind can call it, and question 19's reader, the
    kind's own `read`, cannot be a model's. The drawing, physics' colliders (part 3), the node tree (part 4) and a game's
    own processors each need a model.
    - Read once, outside the fence, into plain data the simulation holds: `Model` in the frame tier, its reader the
      loader's, through `@kama/graphics`' `parse`, named by a contract in the frame tier.
    - Or the file's bytes alone in the simulation, each user outside the fence parsing them.
    - Or the fence widened for the loader.
34. **The material a model's mesh draws with** *(Decided 2026-12-22, below: the file's own, a record's `Material` over
    them all; a `Mesh` with none draws the missing magenta.)* `Mesh` requires `Material`, white by default. A glTF mesh
    is one or more primitives, each with the file's own material.
    - The file's own, each primitive its own, a `Material` the record writes replacing them all, and `Mesh` no longer
      requiring `Material`.
    - Or that, with an override per material now.
    - Or the record's `Material` alone.
35. **A mesh the file does not hold, or holds twice** *(Decided 2026-12-22, below: both refused at build.)* glTF mesh
    names are optional and may repeat, `@kama/graphics` says nothing of a repeat, and an artist's re-export may rename a
    mesh.
    - Both refused at build, naming the record, the file and the meshes it holds, the names listed in the manifest so
      the loader refuses in the same words.
    - Or a repeat taking the first match.
    - Or a mesh named by its index too.
36. **Where a model is read** *(Decided 2026-12-22, below: natively on the loader thread.)* A kind's reader runs on the
    main thread between frames (question 23's item 4), which costs `Bytes` nothing. A model's parse copies each vertex
    array and checks the file against glTF-Validator's rules, and nothing has measured it.
    - Natively on the loader thread, on a threaded web build on its worker, and on a single-threaded web build on the
      page between frames.
    - Or on the main thread everywhere.
37. **A `.gltf`'s other files** *(Decided 2026-12-22, below: they are the model's files.)* A `.glb` is one file. A
    `.gltf` names its buffers and images beside it, which `@kama/graphics` asks for through a `Resolver` during the
    parse.
    - The model's files: found at `generate` by parsing the model, listed and hashed, and asked for with it, the model
      read once all are in.
    - Or `.glb` alone until a later row.

## Decided

- **2026-11-08, the owner: question 1 — it is the content delivery tool, for now.** Asked "asset manager" (the owner's
  first words) or "delivery tool" (SPIKE's standing direction and KYR-29), the owner: "Content Delivery Tool is
  probably fine for now?"
  - **Why it fits:** it names the delivery side the standing direction describes, so it does not read as the runtime
    loader that Unreal's Asset Manager is *(general knowledge, not checked)*. It keeps SPIKE's and KYR-29's
    "delivery tool".
  - **What it leaves open:** "content" already names the records under `content/` and the content layers. Whether
    the tool delivers packs (records) as well as built assets is question 3, and the answer says whether the name is
    exact. "For now" means a rename is cheap until it ships.
- **2026-11-16, the owner: questions 3 to 8 and 10, in part. Each asset is built and named by its content, loose in
  development and shipped in asset packs of what loads together.**
  - **The owner's question:** "should we have each asset built and crc so we can cache and only build assets that
    change? would this be better than one large asset payload? or perhaps that is the development and for production
    we build the final asset pack as a separate download?"
  - **The answer:** yes to both halves, with two refinements: SHA-256 rather than a CRC, and several asset packs rather
    than one. The owner: "all sounds good to me".
  1. **Each asset is built on its own, keyed by its inputs, and rebuilt only when its key changes.**
     - The key is a SHA-256 over everything that changes the output: the source's bytes, the tool and its version, its
       settings, the target platform, and the keys of the assets it reads (a material's textures).
     - cosmic-forge already keys its steps this way, recording why a step went stale
       ([../research/cosmic-forge.md](../research/cosmic-forge.md) § 4). The step that makes the runtime forms (KTX2
       compression, glTF optimization) uses the same scheme, whichever side runs it (question 11).
  2. **A shared cache:** CI builds each key once, and a developer fetches the built result by its key rather than
     building it. Unreal's shared derived-data cache and Unity's Accelerator do this *(general knowledge, not checked)*.
     Whether the developer's fetch and the player's delivery are one tool or two halves stays question 2.
  3. **SHA-256, never a CRC.**
     - A CRC32 catches a damaged transfer; it does not name content. Among about 77,000 assets, the odds that two share
       a CRC are even, and anyone can make a file match one, so a mod or a bad mirror could pass a different file.
     - SHA-256 is kama's default digest (`std::digest::sha256`, "content ids, integrity checks"). kama's registry and
       forge's catalogue already use it, and a browser checks it itself (below).
  4. **In development, each asset is a file of its own, named by its hash and fetched when needed.** Hot reload (KYR-23)
     swaps the one asset whose hash changed. *(Amended 2026-12-19, question 20, below: a file the pipeline does not
     make is read where it sits, through its source, its URL its hash; only a form the pipeline makes is a file named by
     its key.)*
  5. **When a game ships, assets go in asset packs, one per unit that loads together** (question 3's unit, and question
     7). The unit is:
     - a content layer: the base game, each DLC, each mod;
     - split by zone or scene when a game streams them (KYR-61);
     - and by platform, since one source asset has a built form per platform (BC7 on desktop, ASTC or Basis on the web
       and the Quest), so a platform fetches only its own.

     Each asset pack is one file, named by its hash. A small game, such as the hello cube, is one asset pack.
  6. **An asset manifest maps each asset's id to its SHA-256 and its place** (asset pack, offset, length).
     - **Its hash joins the stack's identity** (question 4), so a save, a replay or a match pins the assets' contents as
       well as the records. That is the condition under which a replay records no asset contents
       ([replay-and-determinism.md](replay-and-determinism.md), question 2).
     - **A lock in the game's repository names the manifest's hash** (question 5), as `kama.lock` names packages. A
       checkout fetches the asset build its lock names.
  7. **Hosted at content-addressed URLs on any static host** (question 6), so an asset pack's URL never changes while
     its contents do not.
  8. **On the web, fetched when needed, never as one `preloadFiles` `.data` before `main`** (question 8). Each asset
     pack is one fetch at its hash's URL, and a browser caches it until it changes. That is how a record pack reaches
     the web ([project-database.md](project-database.md) § Decided, question 8, items 10 and 11).
  9. **Every asset's hash is checked at load** (question 10). On the web the browser does it: a `fetch` given
     `integrity: "sha256-…"` refuses a body that does not match. *(Amended 2026-12-19, question 18, below: on the web
     the engine checks it, the file fetched without `integrity` so that its bytes are counted as they arrive and a
     failure says why.)*
  10. **An asset pack is built deterministically:** a fixed order, each asset compressed alone, never the pack as a
      whole. So one changed asset changes only its own bytes, the web fetches again only the asset packs whose hash
      changed, and a store's patcher, which compares files in chunks, sends a small patch *(Steam's, general
      knowledge, not checked)*.
  - **Why not one large payload:**
    - any change downloads all of it again;
    - on the web nothing starts until all of it arrives (`preloadFiles` loads its one `.data` before `main`);
    - nothing streams, and nothing splits by platform or DLC;
    - its gains, fewer requests and slightly better compression, are mostly kept by an asset pack per unit.
  - **Why not a file per asset when a game ships:**
    - thousands of requests and cache lookups on the web;
    - thousands of small files read slowly on Android and the consoles;
    - a store's patcher works on files.
  - **Still open:**
    - question 3's second half: whether a record pack and an asset pack ship as one file or two, and so whether
      "pack" keeps one meaning in REFERENCE's vocabulary ("asset pack" until then; question 1);
    - question 4's id scheme (forge's UUIDv7 or a name);
    - a store's own delivery (question 6);
    - where the web keeps assets between visits, and their budget (question 8);
    - native installs and their patches (question 9), and DLC's and mods' own;
    - signing, and remote sources (question 10);
    - the boundary with forge (question 11);
    - and the `kyoten` command that fetches and checks (question 12).
  - **What it changes now:** KYR-10, the first version of assets (the first slice), reads assets through the asset
    manifest. Its "bundled on the web" becomes asset packs fetched when needed.
  - **What it keeps:** `std::asset` as the shipped source natively and on the Quest (project-database § Decided,
    2026-11-09), probed again when KYR-66 or the Quest leg comes.
- **2026-12-19, the owner: question 4's id scheme is a path, and the asynchronous load is built now, as step 13's
  first part** (the eighty-ninth session, step 13's questions 3 and 4, asked in full in the chat;
  [components.md](components.md) § Decided, 2026-12-19, places a model by its path).
  1. **A record names an asset by its path inside the content folder,** `models/house_walls.glb`, checked at build: a
     path naming no file is refused, naming the record. The owner asked: "Is there an advantage to having the id
     abstraction?" An id survives a move, at the cost of a second name to keep in step with the first and a file
     beside each asset. Unity keeps a GUID in each asset's `.meta` (`AssetDatabase.AssetPathToGUID`), Godot 4 a
     `uid://` beside the path, writing both in a scene's `ext_resource` (`uid=` and `path=`), and Bevy names an asset
     by its path (`AssetPath`). Then: "A: the path (Recommended)".
     - **A move is one command:** a `kyoten` command moves a file and rewrites every record naming it, so a move is
       never a broken reference.
     - **The asset manifest maps each path** to its SHA-256 and its place, as item 6 of 2026-11-16 maps an id.
     - **Rejected:** forge's UUIDv7 in records, which forge keeps for its own catalogue; and both an id and a path, as
       Godot writes, two names for one file.
  2. **The asynchronous load is built now, as step 13's first part, on every platform.** A file is requested while the
     game runs and its parts are made when it arrives, so a base level loads first and more streams in later, and
     KYR-61's streaming decides what loads when without reworking the load. The owner asked: "what about streaming
     assets? sometimes you want to load a base level and stream in more data." Then: "B: now (Recommended)".
     - **On the web, through the browser's own `fetch`** with `integrity: "sha256-…"` (item 9 of 2026-11-16), from
       kyoten's web code, since kama has no fetch (`@kama/http` is kama's KR-173, planned). **Natively, the file is
       read off the main thread.** *(Amended 2026-12-19, question 18, below: fetched without `integrity`, its SHA-256
       checked by the engine.)*
     - **The asset manifest and each file's SHA-256 are checked at load** on every platform.
     - **The peers:** Godot's web export preloads its whole pack before the game starts (`startGame`), and Unity's
       WebGL build downloads its data file first. Unity's Addressables, Bevy (its wasm reader, `fetch_with_str`),
       PlayCanvas and Unreal's ChunkDownloader fetch when needed. None checks a download's hash by default.
       Emscripten's own advice is to "minimize the amount of preloaded asset data".
     - **Rejected:** (A) the first version reading every model before the game starts, through `std::asset`'s
       preloaded files, with the asynchronous load later, which a streamed game would rework.
     - **Its own questions come when its part is laid out:** the load's interface, what a zone shows while it waits,
       the manifest's form and where the tool writes it.
  - **This settles** the 2026-11-16 entry's open "question 4's id scheme".
- **2026-12-19, the owner: questions 15 and 16, two of the asynchronous load's four** (the eighty-ninth session, asked in
  full in the chat; 13 and 14 asked again).
  1. **Question 15: the `kyoten` tool serves a web build's files while a game is developed.** While it runs a web build,
     the tool serves the game's built files on a port of its own, with CORS, and CORP for a threaded build, as an asset
     host serves them, so a page fetches in development as a shipped game does, through `fetch` with `integrity`, and
     nothing waits on kama. *(Since question 18, 2026-12-19, below: through `fetch` without `integrity`, the engine
     checking each file's hash.)* The owner: "I would agree kyoten would likely be the one serving. I plan on also hooking
     into other "middleware" like the content creation tools and pipeline, but in general kyoten is the engine hosting
     the system."
     - **The content tools and the pipeline hook into what kyoten hosts** (question 11, the boundary with forge), never
       the reverse.
     - **The peers:** Unity's Addressables served built content from the editor over HTTP (its Hosting Services,
       documented in 1.20, not found in 5.0's manual), and Bevy fetches `assets/` beside its page, with no hash checked.
     - **Rejected:** kama placing files beside the page, never preloaded, for `kama run` to serve on the page's origin,
       which leaves the web half waiting on kama and meets the cross-origin case only when a game ships; and preloading
       in development, a stopgap.
     - **The probe before the build** (the ninetieth session, 2026-12-19, on the 0.9.1165 pin; `.scratch/s90/fetch-probe/`).
       The host was a native kama program on one thread. It bound a `TcpListener` to `127.0.0.1` on port 0, served a
       300,000 B file, and accepted with a 50 ms deadline, asking `Process.tryWait()` between requests. It ran
       `kama run --target WASM --headless` with its address and the file's `sha256-…` handed through `-- <args>`. The
       page ran on `std::app`'s loop: its JS started nine fetches at once, and kama polled them once a tick. It then
       copied the body into wasm memory, where kama hashed it again.
       - **Where it ran:** Edge 159 as installed, the pinned Firefox 160 and the pinned Chrome for Testing 157, each
         debug and release. The release builds ran Closure, which kept `integrity`. Each also ran as a page built
         threaded, whose fetches were made from a worker, `crossOriginIsolated`. Chrome as installed is not on the
         Windows box, so it was not run.
       - **Every leg answered the same:**
         - the right `integrity` with CORS arrived whole in 8 to 80 ms, and kama's hash of it in wasm memory matched;
         - a wrong `integrity` was refused;
         - a host sending no `Access-Control-Allow-Origin` was refused, with or without `integrity`;
         - **a missing file asked with `integrity` was refused the same way.** Edge and Chrome said
           `TypeError: Failed to fetch`, and Firefox `TypeError: NetworkError when attempting to fetch resource.`, so a
           page cannot tell a 404 from a wrong hash or from a missing CORS header by the refusal alone. Asked without
           `integrity`, the 404 is a status the page reads;
         - **CORP is not needed for a threaded build:** under COEP `require-corp`, a fetch with CORS and no
           `Cross-Origin-Resource-Policy` arrived on every leg. A CORS request needs no CORP, and the tool sends it
           anyway, harmless, for a resource a page loads without CORS;
         - **with `integrity`, the page is handed nothing until the whole file is in** (cases 8 and 9, added once
           question 18 was asked). The host sent the file in ten pieces 150 ms apart. Asked with `integrity`, it was
           read in one go once whole: one read within 1 ms, or five within 4 ms in Firefox's threaded page. Asked
           without, it was read in ten pieces over about 1.35 s, as it arrived.
       - **One thread was enough** for a page's nine requests at once, each answered in turn while `tryWait` watched
         kama's run, and the host ended with the run's status.
  2. **Question 16: the asset manifest is a file the tool writes at `kyoten generate`.** The tool hashes each file a
     record places, again only where it changed, and copies each into the build named by its hash
     (`assets/<sha256>.glb`), with one manifest a content layer beside them. The game reads it at start with its
     records and loads each file by its hash, natively from disk and on the web from the asset host. Content can change
     without a new build of the code, as Unreal's ChunkDownloader reads a hosted manifest. A file edited since the last
     `generate` is refused at load, naming `kyoten generate`, until hot reload (KYR-23) generates on save. The owner: "I
     think your rec sounds good so far." *(Amended 2026-12-19, questions 20 and 21, below: nothing is copied in
     development, each file read where it sits through its source, so the refusal can fire; and one manifest a source,
     a content layer holding any number.)*
     - **Rejected:** the manifest compiled into the generated code, where a changed asset is a new build.
- **2026-12-19, the owner: questions 13 and 14, the asynchronous load's last two, each the recommendation** (the
  eighty-ninth session, each asked twice in full in the chat). The owner: "13 your recommendation / 14 your
  recommendation".
  1. **Question 13: records ask for files, and the platform answers between frames.**
     - The engine asks for each file a record places. Between frames the platform answers which requested files have
       arrived, as it answers input, and the engine makes each one's parts before the next step. A processor never
       sees a load: its entities appear. A game reads each level's state (question 14).
     - **Polled, as kyoten's packages are:** natively a loader thread (a kama `Isolate`) reads and hashes each file and
       hands it back on a `Channel` the loop checks once a frame, an uncontended lock and a count; on the web one call a
       frame gives every file the browser's `fetch` delivered since the last. The step a file is made on is chosen at a
       fixed point between steps, which a replay needs, where a callback fired on arrival would make it depend on
       timing. The owner asked whether kama's lack of futures is a problem: it is not, its threads, channels and atomics
       doing what a future would, and the frame loop already the scheduler.
     - **No handle for a file no record names** (question 13's second option, rejected). The owner: "does B buy us
       anything we need?" It does not: every asset a game loads is named in its records, checked at build and hashed in
       the manifest, and a file named only by code would be neither; a game's code choosing at run time picks a record,
       and the load follows it; loading ahead is a layer switched to `Loaded`. A player's own file, an upload or a
       level editor's, is the platform's file access, not an asset, and a remote source arrives as a content layer
       with its own manifest (question 10).
     - **The peers** each hand back a handle a game polls: Bevy's `Handle<A>` and `load_state`, Godot's
       `load_threaded_get_status`, Unity Addressables' `AsyncOperationHandle.Status`, Unreal's `FStreamableHandle`
       (`HasLoadCompleted`); three offer a callback as well.
  2. **Question 14: each level of the world reports its state, and each layer says where its entities appear.** The
     owner's direction: "each "level of the abstraction" should be able to flag completion. Some games may want the
     entire zone, some may want layer granularity, some may want objects to load and pop in."
     - **The levels that load**, from [components.md](components.md) § Decided, 2026-11-06: the asset, a file several
       entities share; the entity, a prefab placed, a model's parts its children; the block, one layer in one zone; the
       layer; the zone; and the scene. Each reports waiting, loaded, or failed and why, and its progress, the files and
       bytes arrived of those it needs, for a loading screen. A layer group is a switch with no memory of its own, so
       it reports none. A world store's sections load with their zone's block of its spatial layer.
     - **Where entities appear, a layer's `appears`:** `Zone`, its block appearing on one step with every block of its
       zone that says `Zone`; `Layer`, its block appearing whole once its own files are in; or `Entity`, each entity
       appearing with all its parts once its own files are in. `Layer` by default, the layer being the unit of loading;
       a prefab or a placement may override it, as a Roblox model's `ModelStreamingMode` is set per model (`Atomic`
       streams a model in whole).
     - **The first step waits** for whatever appears whole, `Zone` or `Layer`, in the zones a game starts in; what says
       `Entity` appears after.
     - **A streaming source may hold the simulation** while its own zone is loading, so a fast player never outruns the
       floor, off by default. Unreal's World Partition stalls the game thread when cells lag behind a source that
       blocks on slow streaming, off by default per partition, and Roblox's `StreamingIntegrityMode` pauses a client's
       simulation outside the loaded area.
     - **A simulated block or entity appears on a step the simulation records:** a replay's input, and in a networked
       game the authority's, so pop-in is the same on every machine. A drawn-only layer's appears on each machine as
       its files arrive, never recorded.
     - **The peers** report at several levels and differ on what appears together: Unreal a cell, a streaming source,
       a data layer or a place queried (`IsStreamingCompleted`), a cell one streaming level; Unity's Entities a scene
       and each of its sections (`SceneStreamingState`, `SectionStreamingState`), section 0 first; Unity's classic
       scenes held by `allowSceneActivation`; Bevy each asset and everything it depends on
       (`RecursiveDependencyLoadState`), its scene system spawning once all have loaded; and Godot leaving it to the
       game.
     - **Rejected:** `appears` on the layer alone, with no prefab or placement overriding it; and states alone, a
       game's own code holding back what it wants, which leaves a floor's safety and a replay's determinism to each
       game.
     - **Built in two places:** KYR-10's first part builds the load, the states and `appears` on what is built, one
       zone and the layer `main`; KYR-61 builds them across many zones and layers with the streaming, and the streaming
       source's hold.
- **2026-12-19, the owner: questions 17 and 18, each the recommendation** (the ninetieth session, each asked twice in
  full in the chat). The owner first asked of each whether it was "the production answer" or "a stop gap", and of 17
  whether its raw-bytes kind was "genuinely useful"; then: "17 your recommendation / 18 your recommendation". Asked
  that, 18's first recommendation was measured and withdrawn (below).
  1. **Question 17: a component names a file with a typed asset handle, `Asset<K>`,** beside `Handle` in
     `kyoten::frame`, `K` the kind of file. Records write it as the file's path inside the content folder (question 4).
     - **At build,** a path naming no file, or a file its kind does not read, is refused, naming the record, and
       `kyoten generate` lists each file named in the manifest (question 16).
     - **At load,** the loader asks for each file, and an entity holding one appears once it has arrived (question 14).
     - **In a processor,** the field holds the asset's handle, and the processor reads the asset read-only through
       the kind's store, taken as a world component is (`const ref Assets<K>`).
     - **This builds kind 3** of [components.md](components.md) § Decided, 2026-11-05: shared read-only data in "an
       asset store loaded with the zone and unchanged while it runs", a snapshot holding "the handle only". The
       manifest's hash pins what a handle names in a save (2026-11-16's item 6).
     - **The kinds.** Raw bytes come first, built with part 1. Every kind's reader starts from a file's bytes, and
       this is the kind with no reader, for a file in a format the game reads itself: a tool's baked output, or a
       game's own binary format.
       - **It is not a stopgap:** a model joins it with part 2 and a texture with step 14, beside it, and a game may
         add its own kind, with a reader from bytes to its type.
       - **One way to write data:** data a game writes as JSON stays in records, which are checked, layered and
         merged.
       - **Unity's `TextAsset` is the precedent:** "Text assets can also store binary data. If you create a file with
         the .bytes extension, you can load it as a text asset and access it through the bytes property" (Unity
         6.7's manual).
     - **The peers,** each read at source on 2026-12-19:

       | Peer | The field's type | Written in the saved scene as | Data read via |
       |---|---|---|---|
       | Bevy (`4795b43`, `crates/bevy_asset/src/reflect.rs`) | `Handle<Mesh>`, typed | `Path("models/FlightHelmet/FlightHelmet.gltf#Scene0")` | `Assets<Mesh>::get(&handle)` |
       | Godot (`1c20993`, `scene/resources/resource_format_text.cpp`) | `Ref<Mesh>`, limited by its type hint | `[ext_resource type= uid= path= id=]`, then `ExtResource("id")` | the field itself |
       | Unity Addressables 2.11.2 | `AssetReferenceT<T>`, typed, or `AssetReference` | `m_AssetGUID: <guid>` | `reference.Asset` after `LoadAssetAsync` |
       | Unreal 5.9 | `TSoftObjectPtr<UStaticMesh>`, typed | a soft object path, `/package/path.assetname` | the pointer, once loaded |

     - **Rejected:** an untyped `Asset`, the kind told by the file's extension, so a wrong kind is found only when
       read; and a `string` field with a record of its own naming the fields that are paths, two places to keep in
       step.
     - **Its own questions come when its part is laid out:** a kind's contract (its extensions and its reader), and
       how the generated code hands a kind's store to a processor.
  2. **Question 18: the web fetches each file without `integrity`, and the engine checks it.** It reads the status,
     streams the body into wasm memory as it arrives, and checks its SHA-256 against the manifest before any of it is
     used, through `crypto.subtle` or kama's own SHA-256.
     - **What it gives:** a loading screen counts each file's bytes arriving (question 14). A missing file is named by
       its status, a wrong hash with both hashes, and a refusal as the host's or the network's, which a page cannot
       tell apart.
     - **Parity:** the check and its words are the native loader thread's.
     - **Every asset's hash is still checked at load,** on every platform, as 2026-11-16's item 9 decided. Only who
       checks it on the web changes: the engine instead of the browser. This amends item 9 and 2026-12-19's item 2.
     - **Measured** by the probe (question 15's entry, above):
       - with `integrity`, a page is handed nothing until the whole file is in;
       - a 404, a wrong hash and a missing CORS header are refused alike.
     - **`crypto.subtle` is on every page kyoten can draw on:** WebGPU's `navigator.gpu` is
       `[SameObject, SecureContext]` in its spec's IDL (W3C Candidate Recommendation Draft), and Web Crypto's
       `crypto.subtle` is `[SecureContext]`.
     - **The first recommendation, withdrawn:** keeping `integrity` and asking a `HEAD` on a refusal. Asked whether it
       was the production answer, it was not:
       - it loses a file's progress;
       - it reads a transfer cut short and then answered 200 as a wrong hash;
       - and a URL signed for `GET` alone, as an S3 presigned URL is, refuses the `HEAD` *(general knowledge, not
         checked)*.
     - **Rejected:** that, and a refusal reported with no reason, which leaves the why to the browser's console.
- **2026-12-19, the owner: question 19, the recommendation, asked twice** (the ninetieth session, asked in full in the
  chat). First recommended, the extensions in records. Asked "what is the kama goals production grade answer for
  19?", the recommendation was checked against kama's `docs/GOALS.md` and changed, and then: "19 your
  recommendation."
  1. **An asset's kind is one type implementing one contract, in code:** its reader from a file's bytes to the kind,
     and the extensions it reads (`static fn string extensions()`, probed on the pin). A kind missing either does not
     compile, and a game declares its own kinds the same way. *(Amended 2026-12-22, question 33, below: a kind whose
     reading needs code outside the simulation's fence, a model through `@kama/graphics`, names a reader beside it; and
     its extensions are a constant the build reads, since kama's fix for KY-92 answers a constant's value.)*
     - **The build reads a kind's extensions through `kama query`** once KY-92 closes, kama's gap filed the same day:
       the query gives a constant no type and no value, and a type has no compile-time form for text.
     - **Why, by kama's goals:**
       - goal 4, one way to do a thing: a kind is said once, where its reader is;
       - goal 7, `kama query` exposing what the compiler resolved: a tool reads what a type states through the
         compiler, never from a second copy.

       components.md's choice 5 (2026-11-05) keeps a component's and a processor's facts in records, because kama
       refuses an attribute it does not know, and because layering needs records to be data. No content layer may
       change what a reader reads, so only the first reason applies to a kind, and that is KY-92's to close.
     - **Part 1 waits on nothing:** its one kind, raw bytes, reads any file, so there is no extension to check.
     - **If KY-92 is still open when part 2 brings `Model`,** the stopgap is the extensions in the kind's module's
       records (`"assetKinds": { "Model": { "extensions": ["glb", "gltf"] } }`), keeping question 17's build refusal
       whole until the build reads the code. It is removed when it does.
     - **The peers** state a loader's extensions on the loader, each read by an editor that runs the code: Bevy's
       `fn extensions(&self) -> &[&str]` (`4795b43`, `crates/bevy_asset/src/loader.rs`), Godot's
       `get_recognized_extensions` (`1c20993`, `core/io/resource_loader.h`), and Unity's
       `[ScriptedImporter(1, "cube")]` attribute (Unity 6's manual, Scripted Importers).
     - **Rejected:** the extensions in records for good, the kind said in two places, which was the first
       recommendation; and no extension checked at build, which would amend question 17.
  2. **Settled with it, unobjected:** a processor takes a kind's store as a read-only parameter, `const ref Assets<K>`,
     which the tool classifies. The loop keeps the stores beside the world, not in it, so a snapshot or a rollback
     copies the handles only, as kind 3 decided. Only the loader writes a store, between steps, so a store orders no
     processor.
- **2026-12-19, the owner: questions 20 and 21, each the recommendation, a file read through the content layers'
  sources** (the ninety-first session, laying out the manifest at `kyoten generate`, asked in full in the chat). The
  owner, to 20: "A sounds good to me... I believe, however, that we discussed "registering asset databases based on
  priority" and I believe we want to use that interface to access assets as an abstraction. Then a developer can have
  local changes that are not in the repo for example as an override and DLC can override, etc."; to 21: "It sounds like
  A is basically what I was talking about in Q20?" It is: [project-database.md](project-database.md) § Decided,
  2026-11-01 ("a game's lookups go through an abstraction, and sources stack by priority... Nothing reads a source
  directly") and question 11's choice 5 of 2026-11-05 ("you can add priority asset 'databases' to each layer"), the
  content layers engine, game, DLC, content patch, mod and local, each holding any number of sources by priority, which
  KYR-24 builds past today's two.
  1. **Question 20: in development each file is read where it sits, through the source that holds it.** The loader asks
     the stack for a path, and the source holding it answers: today a folder source from its folder, later a pack, a
     database or a URI where the platform allows. Nothing opens a file by its path.
     - **Natively** the source reads it off the main thread, and its SHA-256 is checked against the manifest. **On the
       web** the page fetches it at its hash's URL, as a shipped game does, and the tool's server answers with the file
       its source holds; the engine checks the hash. A file edited since the last `generate` is refused on both, in the
       same words, naming `kyoten generate`, as question 16 decided.
     - **Nothing is copied in development.** A file named by its hash is made where files leave the machine: an asset
       pack when a game ships (2026-11-16, item 5). A form the pipeline makes (KTX2, an optimized glTF) is kept in its
       cache, named by its key (item 1).
     - **Why:** question 16's copy hid its refusal. A game loading the copy of a file edited since `generate` loads the
       old bytes, which match the manifest, so the refusal could never fire; and the copy doubled every asset on disk.
     - **The peers,** read at source on 2026-12-19:

       | Peer | In development |
       |---|---|
       | Bevy (`12d8cb5`, `crates/bevy_asset/src/lib.rs`) | reads `assets/` in place, `AssetMode::Unprocessed` by default; processed forms in `imported_assets/Default` |
       | bevy_cli (`faedd02`, `src/web/serve.rs`, `src/web/bundle.rs`) | `bevy run web` serves `assets/` in place, `nest_service("/assets", ServeDir::new(assets_path))`; only `--bundle` copies it |
       | Unity Addressables 2.11 (manual, Groups window) | "Use Asset Database": "You don't have to build Addressable content"; "Use Existing Build" loads built bundles |
       | Unreal 5.9 (docs, Build Operations) | cook by the book, everything ahead; or cook on the fly, a server handing a device its files as asked |
       | Godot `4.8-stable` (`6b1d992`) | the editor reads `res://` in place with no main pack; "Run in browser" exports a `.pck` first (`platform/web/export/export_plugin.cpp`) |

     - **Rejected:** (B) copying into the build as question 16 had it, a folder movable as it is, an edit unseen until
       the next `generate` and never refused.
     - **What it amends:** question 16's "copies each into the build named by its hash", and 2026-11-16's item 4,
       "named by its hash", for a file the pipeline does not make: its URL is its hash, and its source finds it by its
       path.
  2. **Question 21: a path names the highest source in the stack that holds it, its file replaced whole,** as a higher
     layer replaces a record by key. A developer's source in the `local` layer, a DLC's or a mod's replaces a file
     without touching a record or the repository. A record in any layer may name a file in any source, and the build
     refuses a path no source holds. The stack's identity covers each source's manifest, so a save or a replay pins
     which file won.
     - **The peers,** read at source on 2026-12-19:

       | Peer | The same path in two places |
       |---|---|
       | Godot `4.8-stable` (`6b1d992`, `core/io/file_access_pack.cpp:70`) | replaced whole, the pack loaded last winning: `else if (!exists \|\| p_replace_files) { files[pmd5] = pf;`, `replace_files` true by default |
       | Unreal 5.9 (docs, How to Create a Patch) | a patch pak mounted "with a higher priority", a `_p` file name giving it |
       | Bevy (`12d8cb5`, `crates/bevy_asset/src/io/source.rs`) | none: each source a namespace of its own (`remote://path`), with no fall-through |
       | Unity Addressables 2.11.2 (a third-party mirror of the package, `Runtime/AddressablesImpl.cs`) | the first catalog loaded wins in `LoadAssetAsync`, which its docs do not state |

     - **Rejected:** (B) each record naming only the files of its own layer, so a mod re-points every record naming a
       file it replaces.
  3. **Settled with them, for the owner to object to:**
     - **One contract for a source's records and its files,** `ContentSource`, renamed from `RecordSource`, since it
       now serves more than records. `FolderSource` implements it, and from step 2 it hands a file's bytes, read off the
       main thread. Whether a source holds a path, spelled as its file is, is the build's question alone, asked of
       the folder source (`heldAs`) and left out of the contract: in it, every game linked an answer it never asks, 728 B
       of the hello cube's wasm and 357 B of fps' after brotli (measured 2026-12-19).
     - **One manifest per source,** a content layer holding any number of sources. This refines question 16's "one a
       content layer", the same while each layer holds one. `kyoten generate` writes each to the game's
       `out/kyoten/assets/<source>.json`, which `kyoten clean` removes:
       `{ "format": 1, "source": "<name>", "files": { "<path>": { "sha256": "<hex>", "size": <bytes> } } }`, its keys
       sorted. It lists each file of its own that a record of the stack names, never every file in its folder. An entry
       gains its asset pack and offset when packs come.
     - **Slots:** the stack's table is made at load from its sources' manifests. Each path resolves to the highest
       source listing it, and its slot is its place among every path, sorted bytewise, so one stack gives the same
       slots on every run, peer and replay.
     - **A path's form,** refused at build and at load in the same words: relative and `/`-separated; no empty, `.` or
       `..` segment; no backslash; no hidden segment, which content folders and `preloadFiles` leave out; not a records
       file; not a folder; and spelled as its file is, since Windows and macOS find a miscased path that Linux does not.
     - **A file's hash between `generate`s:** `out/kyoten/hashes.json` keeps each file's size, `modified`, `changed`
       and `FileId` with its SHA-256, which kama's `std::fs` `Metadata` gives. It is hashed again when one of them
       differs, or when its `modified` is not older than the cache's own writing, git's rule for a racily clean entry
       (`Documentation/technical/racy-git.adoc`, `2b8f67c`). Godot checks times, then MD5 (`editor_file_system.cpp`,
       `6b1d992`), and Bevy hashes every source at each start (`processor/mod.rs`, `12d8cb5`).
     - **Kinds in part 1:** the build knows the engine's `Bytes` reads any file. A field of another kind is refused at
       build, naming kama's KY-92, until part 2's stopgap or KY-92's fix lets it read the kind's extensions, so question
       17's refusal is never passed by.
     - **The manifests at load:** natively the generated loader reads them at start, from where `generate` wrote them,
       as it opens the content folders; on the web each is fetched from the asset host first, with step 3. A path the
       table lacks is refused at load, naming `kyoten generate`. **Built so** (the ninety-first session): the platform
       names each source's manifest as it names its content folder, `assetManifest(source:, native:)`, and the generated
       `openAssets` reads each into the stack's table, which `loadPrefabs` and `startWorld` take only in a game whose
       components hold an `Asset` field, so no other game's code changes. The web names none yet, so a web game naming
       a file is refused at load, saying its asset host is not built: a stopgap, which step 3's manifest fetched from the
       asset host replaces.
     - **A kind's store reaches a processor** (question 19's settled item) with step 2, when files first arrive in it.
- **2026-12-20, the owner: questions 22 and 23, each the recommendation, the native loader thread** (the ninety-second
  session, laying out step 2 from the code, asked in full in the chat). The owner: "I'll take your recs".
  - **The probes before asking** (`.scratch/s92/`, on the 0.9.1165 pin, natively and for the web, debug and release):

    | Probe | Measured |
    |---|---|
    | A `spawn` in `main`, built `--target WASM` | the page built threaded: its JS names `SharedArrayBuffer` and starts a `Worker` (9,493 B release), so it needs COOP and COEP (kama's KR-327) |
    | The same `spawn` in a function nothing calls | built threaded the same (9,474 B release) |
    | The `spawn` behind `@compileFor(!ARCH_WASM32)`, a stub on the web | single-threaded (4,607 B release), as `@kama/gpu`'s `CompilePool` is gated |
    | A reader per source, `Owned<FileReader>` with `type contract FileReader for resource implements Sendable`, moved into `spawn`; asks and arrivals on two `Channel`s, drained with `tryRecv` each tick | works: a file, a missing file, a wrong size and a wrong hash each answered in turn |
    | SHA-256 of 64 MiB in 64 KiB pieces, `std::digest` | 4,942 ms debug, 201 ms release; 244 ms debug with `"debug": { "optimize": ["std::digest"] }` |
    | The loader dropped with three 64 MiB asks pending | joined after 15.9 s debug and 0.86 s release, every ask drained; with a stop channel read between asks and between pieces, 373 ms and 66 ms |

  - **The peers,** read at source by a research pass and their key lines checked again (Bevy v0.20.1 `a0577b5c`, Godot
    4.8-stable `6b1d9928`, O3DE 2610.0 `b6122815`, Defold 1.14.2 `6e41e89f`; Unreal 5.9 and Unity 6000.7 from their
    docs, Addressables 2.10.4 from its package):

    | Engine | Who reads a file's bytes | Which thread | How it reaches the loop | Native and web |
    |---|---|---|---|---|
    | Bevy | the source is the reader (`ErasedAssetReader`) | its `IoTaskPool` | a channel drained in `PreUpdate` (`server/mod.rs:1890-1895`) | a reader per target by `#[cfg]` (`io/source.rs:475-486`): files, `fetch`, Android's assets; on the web its tasks run on the main thread |
    | Godot | the platform's `FileAccess`; a pack maps a path to its pack, offset and md5 and opens its own (`file_access.cpp:160-185`) | `WorkerThreadPool`, on the caller when it has no threads (`worker_thread_pool.cpp:224-237`) | a polled status (`load_threaded_get_status`) | the web fetches the whole `.pck` before `main` |
    | Defold | the platform's call (`dmSys::LoadResource`) under mounts read by priority, the first holding it winning (`resource_mounts.cpp:333-356`) | one loader job thread | polled each frame (`UpdatePreloader`) | no threads on the web (`thread.h:20-28`): reads inline, after the archive is fetched and its SHA-1 checked |
    | O3DE | the bottom node of a stack (`StorageDrive`); an archive resolves a path to its offset | an "IO Scheduler" thread | a callback, or a polled status | the stack chosen per platform by settings |
    | Unreal (docs) | the platform file chain, `FPakPlatformFile` over a lower level | not checked | a callback | backends "filesystem or via HTTP" |
    | Unity (docs) | its file system, or `UnityWebRequest` | not stated | a polled status | `fetch` on the web, chosen by the path's `://` |

  1. **Question 22: each source hands the platform a reader of its own, which runs on the platform's loader thread.**
     The loader thread is `kyoten::platform`'s, natively one isolate behind `@compileFor(!ARCH_WASM32)`, so every web
     build stays single-threaded. Each source makes a reader that moves into it: a folder's reads its folder, a pack's
     will read and unpack its entries, a database's will query. The platform decides only which thread runs a reader.
     On the web it runs none, and fetches each file from the asset host (step 3). The reader's contract sits in the
     frame tier beside `AssetKind`, the vocabulary every engine module may name: the sources implement it and the
     platform runs it, so no engine module names another (architecture § Decided, question 2). Asked, it read "the
     platform's contract, `kyoten::content` naming `kyoten::platform`"; the tool's tier check refuses that edge, so it
     moved to the frame tier before anything was built, the decision itself unchanged.
     - **Why:** question 20's "the source holding it reads it" holds as decided, for any source, whatever holds its
       bytes. The one place the engine names a target stays the platform module.
     - **Rejected:** (B) each source saying where its bytes are, a file and a byte range, and the platform reading that
       place itself, as Godot, Defold, O3DE and Unreal split it: a source whose bytes are not in a plain file (a
       database, a remote URI, an encrypted pack) would need the platform to learn its kind, and question 20 would read
       "the source says where". (C) the thread in `kyoten::content`, naming a target there: two engine modules would
       name targets.
  2. **Question 23: the first step waits for the start's files, built now for what is built.** The world is one zone
     and the layer `main`, which appears whole by default (question 14). The game asks for every file its start's
     entities name, and the loop runs no step until each has arrived, drawing frames meanwhile with nothing of the layer
     shown. A file refused ends the run with 1, as a refusal at load does. Step 4 then adds each level's state and
     progress and the `Zone` and `Entity` choices, and step 5 the rest: a streaming source holding the simulation, with
     KYR-61.
     - **Rejected:** (B) the states, `appears` and the first step's wait before the store reaches a processor, which
       leaves step 2's stores filled and unread; (C) a stopgap, the game waiting for every file before its window opens,
       which step 5 would replace.
  3. **Settled with them, unobjected:**
     - **The check is the thread's.** Each ask carries the manifest's size and SHA-256. The thread reads, measures and
       hashes, and refuses in the words the web's check will share: a file that cannot be read, one whose size differs
       ("is 999 B, and the asset manifest says 1000 B: run `kyoten generate`") and one whose hash differs ("has SHA-256
       …, and the asset manifest says …: run `kyoten generate`").
     - **Closing a game never waits on pending loads.** The thread reads a stop between asks and between pieces.
     - **Each kind's store is a field of the generated world,** beside its world components (`world_Environment`),
       never in a table or a world component, so a snapshot copies the handles only. A processor takes it read-only,
       as it takes a world component, and only the loader writes it, between frames. This reads question 19's "the loop
       keeps the stores beside the world": the loop is the engine's and generic over the generated world, and the
       kinds are each game's.
     - **A game that names files optimizes `std::digest` in its debug builds,** as fps names `@kama/jolt`: 64 MiB hashed
       in 0.24 s against 4.9 s. Whether that holds on the web leg is checked at the build, and comes back to the owner if
       it does not.
  4. **Settled in the build** (the ninety-second session, each told to the owner at its end):
     - **The optimize line holds on the web leg.** 8 MiB hashed in a wasm debug build under node took 1,409 ms, and
       32 ms with `std::digest` optimized (natively 533 ms and 27 ms), the same digest every way
       (`.scratch/s92/NOTES.md`, P5). 64 MiB did not fit: the pin's web memory is a fixed 16 MiB, which kama 0.9.1220
       lets grow, so step 3's web loader is held to it until the bump that carries it.
     - **The reader's contract is the frame tier's** (decision 1), and an ask is a `FileAsk` carrying its slot, its
       source, its path, the size and SHA-256 the manifest lists, and the name a refusal gives it, the source's label
       and the path (`content/sounds/Echo.wav`). An arrival is a `FileArrival`: the file's bytes, or why it was refused.
     - **The stores a world holds** are one a kind: each kind a public `Asset` field of a family's component names, and
       each a processor's `const ref Assets<K>` names. A processor taking one by `ref` or by value is refused, naming
       `const ref`. A hook taking one is refused: a row's files are sure to have arrived only in a step's processors,
       and a hook runs as a row is made, before the first step's wait, or where a row may be made before its files
       arrive. *Amended 2026-12-26* ([physics.md](physics.md) § Decided): since question 28 a row is made only once its
       tree's files are in, so an `onAdd` hook may take one, and a remove hook and a value hook still may not.
     - **A row's files are wanted as it is made,** by `create_` and `place_`, and each file is asked for once, whichever
       rows name it. The generated `run` hands the platform each source's reader and asks for the start's files after
       `startWorld`.
     - **While the start's files load,** each tick takes the arrivals, runs no step and counts no frame, and presents an
       empty list whole. The samples it takes wait in the binder for the first step's hand-off, so a control pressed
       during the load reads pressed when the game starts. `--quit-after`, `--fixed-fps` and `--input` count from the
       first step's frame, whose clock takes its baseline then and owes nothing for the wait.
     - **A kind's reader runs on the main thread, between frames,** as the world reads each arrival into its stores; a
       kind's refusal reads "cannot be read as `Bytes`: …" and ends the run as the loader's does. `Bytes` keeps the
       bytes as they came. A kind whose reading is costly, part 2's `Model` first, raises where it runs, which part 2
       asks.
  5. **Proved by mutation** (the ninety-third session, on a worktree of `b1a70f6` and kama 0.9.1165, each on the
     fixture of the case it proves): 36 mutations, 27 on the engine (the size and hash checks, the stop between asks and
     between pieces, the loader thread's queue, the readers' order, a store's wants, waits and reads, and the loop's
     wait, refusals and samples) and 9 on the tool (the generated world's waits, wants and asks, the generated `run`'s
     readers and asks, and a store's parameter refused), 29 caught by the cases. Six survived and are caught by cases
     sharpened for them: a file not wanted arriving ending a store's wait (E20, `fa7b68f`); the samples not taken while
     the world waits (E24, `2e2583c`); the waiting frame's list not whole, and a refused present going on (E27 and E28,
     `ca77e07`); and the generated `run`'s asks and readers (T1 and T2, `5b2aaca`), `filed` now run through it as well.
     One is equivalent while a game holds one kind: the generated `takeAsks` asking for a slot as often as its stores
     want it (T6), since the build refuses every kind but `Bytes` until it reads a kind's extensions (KY-92's stopgap),
     and a store answers a slot's want once. Its case comes with a second kind.

- **2026-12-20, the owner: questions 24 to 27, each the recommendation, the web's `fetch`** (the ninety-third session,
  laying out step 3 from the code with probes, asked in full in the chat). The owner: "All four recommendations".
  1. **Question 24: each source's manifest is packed into the web build's `.data` with the records,** and read at start
     as natively, from the folder `kyoten generate` writes (`out/kyoten/assets/`). A game's `kama.json` preloads that
     folder beside its content folder, as the template writes it, and `generate` refuses a game that holds files and
     does not. On the web a changed file is a new `.data`, as a changed record is; when the records move to the asset
     host, the manifests move with them, one root. Unity's local catalog ships inside the player the same way.
     - **Rejected:** (B) fetched by the engine's JS before `main`, which the probe measured working: the page would
       need the stack's sources and the host before any kama runs, one more file on the host listing the manifests,
       fetched first, and the host could not be a records setting; (C) the loop waiting for them before the world is
       made: `run` and `play` split in two on every platform.
  2. **Question 25: a web game's asset host is a records setting,** a URL absolute or relative to the page, `assets/`
     beside the page by default, as Bevy's `assets` and Defold's `archive_location_prefix` default. `kyoten run
     --target WASM` passes its own development host as a run option, `--asset-host`, as `--input` is passed.
     - **Rejected:** (B) the page's own config, as Godot's `mainPack`; (C) both.
  3. **Question 26: the web hashes with kama's own SHA-256, as each piece arrives.** The bytes arrived are taken into
     wasm memory and hashed up to a limit each tick, so the check is ready with the last byte, no tick runs past the
     limit, and the code and its words are the native thread's.
     - **Rejected:** (B) `crypto.subtle` once the whole file is in: about five times as fast in all, but Chrome and
       Edge run the whole digest inside the call, on the main thread, in one piece no limit can split.
  4. **Question 27: kama is asked for a way to pack records alone** (KY-96). Until it lands, a web build packs a
     game's asset files as well, which no game holds yet, and both games' web-size records show it when one does.
     kama hands emcc's `--exclude-file` to emscripten's packager already, which leaves a kind of file out
     (`*.glb`), but matches folders as well as files against their full paths, so it cannot keep records alone.
     - **Rejected:** (B) records and asset files in separate folders, which reopens question 20's paths inside the
       content folder; (C) the tool copying the records into a folder of their own at each `generate`.
  5. **The probes before asking** (`.scratch/s93/web/`, on kama 0.9.1232 staged, a page served by a host program of
     kama's own that runs `kama run --target WASM --headless` as the tool will, in each pinned browser, debug and
     release):

     | Probe | Edge | Firefox | Chrome for Testing |
     |---|---|---|---|
     | P1: three manifests fetched before `main`, a run dependency writing each into the file system | settled in 9 ms (release) | 10 ms | 7 ms |
     | P1: a 404, and a host sending no CORS header | each left its reason for kama to read | the same | the same |
     | P2: a file streamed into wasm memory and hashed as it arrives | its SHA-256 the manifest's | the same | the same |
     | P2: a 404, no CORS header, a body cut short, a wrong size, a wrong hash | each refused in its own words | the same | the same |
     | P3: 64 MiB, kama's SHA-256 as it arrives (release) | 296 ms, the worst tick 62 ms | 423 ms, the worst tick 30 ms | 334 ms, the worst 79 ms; 258 ms in one tick when the file was whole before the first |
     | P3: 64 MiB, `crypto.subtle` (release) | 58 ms, all inside the call | 60 ms, 19 inside the call and 20 blocked after | 54 ms, all inside the call |

     The engine's web builds grow their memory already (`ALLOW_MEMORY_GROWTH` since `6995170`), so step 3 waits on no
     bump: the ninety-second session's fixed 16 MiB was its own probe's.
  6. **The peers,** read at source by a research pass and their key lines checked again (Bevy v0.20.1 `a0577b5c`,
     Godot 4.8-stable `6b1d9928`, Defold 1.14.2 `6e41e89f`, emscripten 7.0.5 `8a476966`; Unity Addressables 5.0 and
     Unreal 5.9's ChunkDownloader from their docs):

     | Engine | What arrives before the game | Where its files come from by default | A download's check on the web | Files left out of a bundle |
     |---|---|---|---|---|
     | emscripten | its `.data`, a run dependency in `preRun` (`file_packager.py:988, 1055`) | beside the page; `Module.locateFile` | the status | `--exclude`, fnmatch patterns over full paths, `!` negating |
     | Godot | its `.pck`, `Promise.all` with the engine (`engine.js:210-215`) | `<name>.pck` beside the page; `mainPack` in the page's config | the status | the export preset's include and exclude filters |
     | Defold | `archive_files.json`, then the archive (`dmloader.js:664, 758-767`) | `archive_location_prefix` in `game.project` | SHA-1 through `crypto.subtle`, with `--with-sha1` (`dmloader.js:441`) | the archive manifest's rules |
     | Unity Addressables | the catalog, a local one in the player, a remote one checked against its `.hash` as it initializes | a build profile's `RemoteLoadPath` | a CRC, in its own loader | each group's build path |
     | Unreal ChunkDownloader | `BuildManifest-<Platform>.txt`, fetched while the game runs | `CdnBaseUrls` in `DefaultGame.ini` | a size; no hash found | chunks, chunk 0 shipped |
     | Bevy | nothing; each file fetched when loaded | `assets/` beside the page; `AssetPlugin.file_path` | none | nothing bundled |

  7. **Settled with them, unobjected:**
     - **The tool's development host is the probe's shape** (question 15): one thread accepting with a deadline while
       `kama run` runs the page, each answer with CORS and CORP, a file served by its hash from the manifests
       `generate` wrote and read from its source as it is now, so a file edited since is refused by the engine.
     - **The limit each tick** is set in the build, measured, and reported.
     - **A web refusal is worded as the native thread's:** a status, the host or the network, a transfer cut short, a
       wrong size, a wrong hash.
  8. **Built** (the ninety-third session): the fetch loader (`c5714f7`), `kyoten::platform`'s `FetchLoader<F: Fetches>`,
     the page's fetch a contract it is handed, so its logic runs natively on a fake host. Each file asked for is fetched
     at once from `<host>/<sha256>`. Each tick takes what arrived, up to its limit in all, oldest ask first, into a
     buffer as long as the limit, and hashes each piece as it is taken. A fetch counts as whole only once its body has
     ended and every byte was taken; a whole body is checked as the native thread checks a file, its size then its
     SHA-256, and a refused fetch says why and names its URL. Each fetch is let go once it comes back. 17 cases, 15 red
     first; the other two go to mutation after the push. Next: the page's `Fetches` through kyoten's JS, the web's
     `FileLoader` on it, the manifests packed and the asset host wired, then the tool's host and `filed` on the page.
  9. **Built** (the ninety-fourth session): step 3's rest, the web's fetch end to end.
     - **The fetch loader's 13 mutations,** on a worktree of `8b51daa`, were each caught by its cases, the two that
       passed on stubs among them.
     - **The asset host wired** (`2888f67`): the app record's `assetHost`, a URL absolute or relative to the page, the
       highest layer's, `assets` in the engine's own content; the run option `--asset-host <url>` over it; and the run's
       options read before the game's content (`runOptions`), so the generated `run` hands the platform each source's
       reader and the host, `readThrough(readers:, assetHost:)`, before the first file is asked for.
     - **The manifests packed** (`c002f0b`): the web's `assetManifest` names `/kyoten/assets/<source>.json`, a game
       holding files preloads `out/kyoten/assets@/kyoten/assets`, and `generate` refuses one that does not, naming the
       line to add (fixture `unpacked`). The template preloads it too.
     - **The page's fetch, the web's loader and the tool's host** (`0059c5a`). `engine/js/files.js` is the page's
       `fetch`, or the page's own as `Module['kyotenFetch']`, each body read as it streams. `PageFetches` is the
       `Fetches` on it, and the web's `FileLoader` holds a `FetchLoader<PageFetches>`, made at `readThrough`, an ask
       before then refused. kama gates an `import` only by its file, so the web's loader and the page's fetch are files
       of their own, gated `file @compileFor(ARCH_WASM32);`. `kyoten run --target WASM` of a game naming files, given no
       `--asset-host`, serves each file its manifests list at `http://127.0.0.1:<port>/<sha256>` while kama runs the
       page, each answer with CORS and CORP, and hands the game that host. `filed` runs on the page in each browser,
       debug and release: its files fetched from the tool's host before its first step reads each; a host the network
       refuses, and one relative to the page that answers 404, each end the run with 1 at load, in the native thread's
       words. The gate holds `files.js`'s names to filed's release build, since a game that names no file links none of
       it.
     - **The limit a tick, measured** (`.scratch/s94/tick/`: the engine's own `FetchLoader<PageFetches>` fetching a
       64 MiB file, release, after a warm-up fetch), a tick that takes bytes:

       | Limit | Edge | Firefox | Chrome for Testing | 64 MiB arrives in |
       |---|---|---|---|---|
       | 512 KiB | 2.3 ms on average, 5.9 ms at worst | 2.4, 4.0 | 2.3, 3.6 | 2.7 to 2.8 s |
       | 1 MiB | 3.8, 5.6 | 4.6, 8.0 | 4.6, 6.7 | 1.5 to 2.2 s |
       | 2 MiB | 8.0, 12.3 | 8.5, 12.0 | 8.5, 14.0 | 1.0 to 1.3 s |

       Set at **512 KiB**, about a quarter of a 60 Hz frame, where 1 MiB's passed it: 30 MiB a second at 60 Hz.
     - **Settled at the step, for the owner to object to:** `--asset-host` is parsed on every platform and used where
       files are fetched, the web today; the tool serves files only for `kyoten run --target WASM`, and only when no
       `--asset-host` was given; until asset packs (KYR-21) a web build holding files runs only under `kyoten run`,
       since nothing writes `assets/` beside a page `kyoten build` makes; and a malformed option ends the run with 2
       before a refusal at load could end it with 1.
     - **Web code:** the hello cube's from 368,916 B to 373,390 B, fps' from 647,851 B to 651,622 B (fps `b39db8f`),
       each with its reason: the asset host and the options read before the load, the template's preload, and the web's
       loader, whose arrivals every game ticks, so kama's SHA-256 links into a game that names no file.
     - **Each red first,** but those that passed on their first run, which go to mutation after the push: no layer
       naming a host and no `--asset-host` given (`2888f67`); an ask before the host refused, `kyoten run` natively
       serving nothing, filed's release web build and its page legs, on the web's loader, the host and the tool's
       choice to serve (`0059c5a`). Green, natively in debug: the engine's 1,517 cases and the tool's 744 in its twelve
       groups but `browser`; on wasm under node, the engine's 1,500 debug and 1,498 release; filed's 33 with its release
       web build, and its 15 page cases in Edge, Firefox 160 and Chrome for Testing 157, debug and release; none failed.
     - **Its 16 mutations,** after the push, on two worktrees of `b283186`, each on the fixture of the case it proves:
       natively, on wasm under node, or on the page in Chrome for Testing 157. 13 were caught by the cases, and three
       once their cases were sharpened:
       - the options case's records named `assets`, as the engine's own content does, so `assetHostOr` answering
         `assets` with no option given passed (`c7cc9b9`);
       - each of filed's files was smaller than a tick, so `files.js` answering a fetch whole while bytes of it were
         still to take passed: its `loud.bin` is now 1,500,000 B, fetched over three ticks (`db81c4d`);
       - each page run of filed passed its options after a `--` of the test's, so the tool's own `--` before the host
         went untested: a page run given no game options now reaches the game (`3dd60db`).

- **2026-12-21, the owner: questions 28 to 31, each the recommendation, the states and `appears`** (the ninety-fifth
  session, laying out step 4 from the code, asked in full in the chat, 30 twice). The owner: 28 "A: not in world"; 29
  the read, asking "if it should be "input" phase or "output" phase? I don't think it matters too much technically
  though. output can then feed the input basically", then, the phases explained, "Output"; 30 first "I'm not sure I
  understand the question... can you give a better example and context?", then, with fps' level as the example, "A:
  draw it, Output runs"; 31 "A: split + web retry".
  1. **Question 28: an entity is not in the world until it appears.**
     - **At load,** its records are laid and checked, so every record refusal is still the load's, and its files are
       asked for, its children's with them.
     - **Between frames, once its last file is in,** its tree is made, its rows and its children's, and its gain hooks
       run then, before the next step. A tree that waits for nothing is made at load, so a game naming no file starts
       as it did.
     - **Why:** a processor never sees an entity with a file missing, and a gain hook always sees its files, which
       KYR-10's part 3 needs: a collider's shape is "made from the model's mesh at load" (physics.md § Decided,
       2026-12-19, item 3), in its gain hook.
     - **What it costs:** each waiting tree's laid values, kept until it appears, and nothing a step. (B) would cost a
       flag a row, read by every processor every step, or a move between tables.
     - **What moves:** a start tree's gain hook now runs at the end of the first step's wait, after the window opens,
       so its refusal ends the run with 1 there, not before the window.
     - **The peers** (their key lines checked at source this session):

       | Peer | Before its data has loaded | What makes it live | Read at |
       |---|---|---|---|
       | Unity Entities 1.5.0 | not in the game's world: loaded into one of its own, `new World("LoadingWorld" + index, WorldFlags.Streaming)` | `EntityManager.MoveEntitiesFrom`, on the main thread, one section a frame by default | `Unity.Scenes/SceneSectionStreamingSystem.cs:227, 343, 71` (the needle-mirror copy) |
       | Bevy v0.16.0 | a scene's entities not spawned: the spawn queued again each frame until the asset exists | `spawn_queued_scenes`, then `SceneInstanceReady` | `crates/bevy_scene/src/scene_spawner.rs:369` |
       | Godot 4.8-stable | nodes exist only after `instantiate()`, outside the tree | `add_child`, on the main thread alone, then ready, registering with rendering and physics | `scene/main/node.cpp:1712` |
       | Roblox | absent on the client: `FindFirstChild()` returns "nil if the child has not streamed in"; `Atomic` streams a model in whole | streamed in | creator-docs, docs only |
       | Defold 1.14.2 | made at load, its objects and its physics world, neither updated nor drawn | "enable": update and render run only `if (proxy->m_Enabled)` | `engine/gamesys/src/gamesys/components/comp_collection_proxy.cpp:429` |
       | Unreal 5.9 | actors loaded from their package, outside the world, not ticking | `UWorld::AddToWorld`, over several frames, then `BeginPlay` registers their ticks | the API docs; its source is not public |

       Bevy's lone `Mesh3d` entity exists and is skipped in drawing until its mesh is in (`bevy_pbr/src/material.rs`,
       read by the research pass and not checked again).
     - **Rejected:** (B) made at load and held out of every processor and the render list until it appears.
  2. **Question 29: the states are one read, `const ref Loading`, which Output's processors alone take,** refused in
     any other phase and in a hook, naming why, as Output's own state is ("it changes with the frame rate, so only
     Output reads or writes it").
     - **Why Output and not Input** (the owner's question): Input, Update and Constraints are the simulation, run once a
       fixed step, and a replay runs them again from each step's recorded input, expecting the same world. Output runs
       once a display frame, after the steps, and a replay never needs it to match. Read in Input, a step could see 40%
       on one run and 60% on its replay, and the two would part there.
     - **How loading reaches the simulation,** as the owner put it ("output can then feed the input"): an entity's
       appearing on a step the simulation records, which it sees as its rows; and what Output decides, through recorded
       input, as text entry's ask does: Output shows "press to start", and the press comes back through Input.
     - **What it holds:** each level's state, waiting, loaded, or failed and why, and its progress, the files and bytes
       arrived of those it needs. The levels are what is built: the scene, the zone at the origin, the layer `main` and
       its block there, and each file by its `Asset<K>` handle. The entity level is counts per block until a run-time
       spawn hands back a handle before its files are in.
     - **The peers:**

       | Peer | How game code reads it | Progress | Read at |
       |---|---|---|---|
       | Bevy v0.20.1 | `AssetServer::load_state`, `get_recursive_dependency_load_state`, from any system; `Failed(Arc<AssetLoadError>)` | none | `crates/bevy_asset/src/server/mod.rs:2127` |
       | Godot 4.8-stable | `load_threaded_get_status(path, progress)`, "during different frames (e.g., in Node._process…)" | one 0 to 1 fraction | `doc/classes/ResourceLoader.xml:133` |
       | Unity Entities 1.5.0 | `GetSceneStreamingState`, `GetSectionStreamingState`, from systems | none | `Unity.Scenes/SceneSystem.cs` |
       | Unity Addressables 2.x | `Status`, `PercentComplete` | `GetDownloadStatus()`, in bytes | its docs |
       | Unreal 5.9 | `FStreamableHandle::GetProgress`, `GetLevelStreamingState` | ChunkDownloader's `FStats`, files and bytes | the API docs |
       | Defold 1.14.2 | collection proxy messages, `proxy_loading` | 0 to 1, sent only at 1.0 in this tag | `collectionproxy_ddf.proto:57` |

       Each lets any game code read it, and none states a rule against reading it in a simulation's code; none records
       a replay as slice B will.
     - **Rejected:** (B) every phase reading it, a game taking care not to branch its simulation on it.
  3. **Question 30: while the first step waits, what has appeared is drawn each frame, and Output's processors run,**
     reading `Loading`. The simulation's phases wait for the start's `Zone` and `Layer` blocks, as question 14
     decided, so a replay's start is the same on every machine.
     - **The example asked:** fps' level, a 30 MB `levels/yard.glb` once part 4 places it, takes about 10 s at
       25 Mbit/s, and until now the canvas showed the clear color throughout. fps may place a `splash`, a camera and a
       logo naming no file, with `"appears": "Entity"`: it waits for nothing, so it appears at the first frame and is
       drawn while the level loads.
     - **Still, until UI:** Output changes on screen only Output's own state, and nothing drawn is that yet, so a
       moving bar comes with UI (KYR-16, "values out through Output"), and taking a splash away with a layer turned off
       (KYR-61) or UI. A game placing nothing that appears early sees the clear color, as before.
     - `--quit-after`, `--fixed-fps` and `--input` still count from the first step's frame (question 23).
     - **The peers:**

       | Peer | While the first content loads | Read at |
       |---|---|---|
       | Unity Entities 1.5.0 | the main world updates every frame; "a loading screen that remains visible until all the scheduled streaming is complete", on `IsSceneLoaded` | `Documentation~/streaming-status.md:11` |
       | Bevy v0.20.1 | the app runs and draws; its loading screen a UI overlay a resource toggles | `examples/showcase/loading_screen.rs` |
       | Defold 1.14.2 | the bootstrap collection runs and draws a loader while other proxies load | its manual, `collection-proxy.md` |
       | Roblox | a ReplicatedFirst script draws while the rest replicates, waiting on `game.Loaded` | creator-docs, docs only |
       | Godot 4.8-stable | a boot splash through a blocking load of the main scene, then a loading scene that polls | `main/main.cpp:4807-4813` |
       | Unreal 5.9 | the game thread blocked, a MoviePlayer screen, the engine ticked only with `bAllowEngineTick` | the API docs |

     - **Rejected:** (B) nothing until the first step, so a splash appears only with the level; (C) a loading screen
       of the engine's own, the game choosing none.
  4. **Question 31: a refusal before the first step ends the run; after it, the file and its levels fail and the run
     goes on; and the web tries a fetch that may pass again.**
     - **Before the first step,** a file the start waits for refused, or a start tree's gain hook refusing, ends the run
       with 1, as question 23 built: the game cannot start. An `Entity` tree's refusal never does, at load included
       (question 38, 2026-12-22).
     - **After it,** the file fails, with why, and so does every level needing it. Nothing needing it appears, the
       refusal is printed once, and the run goes on; the game reads why in Output (question 29). A gain hook refusing
       a tree that appears after the first step fails that entity the same way, the tree taken back out first, as
       question 32 decided (2026-12-21, the ninety-sixth session).
     - **On the web,** a fetch the network refuses, a transfer cut short, or one answered 408, 429 or 5xx is tried
       again: 4 tries 1 s apart by default, Godot's page's, an app record setting beside `assetHost`. A 404, another
       4xx, a wrong size or a wrong hash is never tried again, each saying the host's content is not the manifest's.
       Natively nothing is: a read that failed fails again. The setting is `app.assetRetry`, built in the ninety-fifth
       session: `{ "tries": 4, "apart": 1 }` in the engine's content, `tries` the most fetches of one file, 1 meaning
       none again, and `apart` the pause in seconds after the tick that saw the refusal, as the input records' times
       are. A game's record lays each field over the engine's, as `app.window`'s are. A file tried again keeps its
       place among the asks, and its refusal after the last try says how many it had (`, tried 4 times`).
     - **The peers:**

       | Peer | A failed file reaches game code as | Does it end the run? | Tried again | Read at |
       |---|---|---|---|---|
       | Bevy v0.20.1 | `Failed(Arc<AssetLoadError>)` and an event; its dependents fail, and a queued scene never spawns | no | not built in; on the web a 403 or 404 is `NotFound` | `server/mod.rs:2127`, `io/wasm.rs:115` |
       | Godot 4.8-stable | `THREAD_LOAD_FAILED`, its reason only logged | a main scene that fails ends it: `ERR_FAIL_NULL_V_MSG(scene, EXIT_FAILURE, "Failed loading scene: "…)` | its page: `DOWNLOAD_ATTEMPTS_MAX = 4`, 1 s apart, then a notice | `main/main.cpp:4813`, `platform/web/js/engine/preloader.js:61` |
       | Unity Addressables 2.9.1 | `Status` Failed and `OperationException`; its dependents fail | no | per group, `int m_RetryCount = 0;` by default; a lasting error never | `Editor/Settings/GroupSchemas/BundledAssetGroupSchema.cs:542` |
       | Unity Entities 1.5.0 | `FailedLoadingSceneHeader`, `FailedToLoad`, the reason only logged | no | never: "If load fails, don't try to load the requestScene again." | `Unity.Scenes/SceneSectionStreamingSystem.cs:677` |
       | Unreal 5.9 | the level left `FailedToLoad`, a failed asset null | travel falls back to the default map | ChunkDownloader "retry until successful" | the API docs |
       | Defold 1.14.2 | `proxy_error`, a code and no reason | its page stops starting | its web loader, `retry_count` a project setting, and two more downloads after a wrong hash | `com.dynamo.cr/com.dynamo.cr.bob/src/com/dynamo/bob/bundle/resources/web/dmloader.js:26, 866` |

       What a game starts with failing stops it (Godot, both web pages); a later load is reported and the game goes on
       (each of them); and only the web's fetches are tried again.
     - **Rejected:** (B) every refusal ending the run, a file that only pops in later among them; (C) none ending it,
       so a start that cannot load shows a blank window for ever in a game with no loading screen.
  5. **Every way a game loads stays a game's choice** (the owner: "different games handle "loading" differently. Some
     games have loading screens. Some games ( like minecraft ) load in new zones as you move and you even see an empty
     void until it load in ( you can be blocked by invisible walls ). Some games load different elements streaming in
     or bulk. I assume we still support all of these variants?"):

     | How a game loads | What it writes | Built in |
     |---|---|---|
     | a loading screen, then its level whole | the level appearing with its layer, `Layer` by default, holding the first step; the screen what appears early (question 30) | step 4 |
     | pieces popping in one by one | `"appears": "Entity"`, on a layer, a prefab or a placement | step 4 |
     | Minecraft's zones loading as the player moves, empty until they do | `"appears": "Zone"`, zones loaded in rings around a streaming source | KYR-61 |
     | Minecraft's player stopped at the edge of what has loaded, the rest running | a streaming source's hold: the whole simulation paused while its zone loads (question 14), or the source alone stopped at the edge | KYR-61, the second written into its row as a game's choice (2026-12-21) |
     | a menu or a lobby running while its level loads behind it | the level a layer switched to `Loaded` while the menu's runs, then `Active` (question 13) | KYR-61 |

  6. **Settled with them, unobjected:**
     - `appears` is written on the layer in `scene.records.json` (`"layers": { "main": { "appears": "Entity" } }`), and
       as an entity's own key, beside `layer`, on a prefab and on a placement. A child's is refused, since a tree
       appears whole.
     - What appears is made between frames, before the frame's first owed step, in the start's order: the start list,
       then the placements by name. Slice B's log records the step.
     - A file's bytes are counted as they are taken: on the web each tick's piece, natively each file whole once read,
       until a pack's streaming read (KYR-21).
     - With one zone and one layer, a `Zone` group and a `Layer` group both hold the first step; they part once a zone
       holds several layers (KYR-61), and today when a placement overrides its layer.
  7. **The peers** were read by two research passes at source where it is public: Bevy v0.16.0 and v0.20.1, Godot
     4.8-stable, Defold 1.14.2, Unity Entities 1.5.0 and Addressables 2.9.1 through the needle-mirror copies of their
     packages; Unreal 5.9 and Roblox from their docs, neither's source being public. Each table's key lines were
     fetched again and checked.
  8. **Built:**
     - **`Loading` and the web's retries** (the ninety-fifth session): `Loading` and `Appears` in the frame tier
       (`7f8dc42`), 42 cases, 32 red on stubs; and the web's retries (`db10112`), 22 cases, 17 red on stubs, filed's
       page legs holding them in Chrome for Testing, debug and release.
     - **Their 47 mutations** (the ninety-sixth session), on a worktree of `2302c52`, each on the fixture of the case
       it proves: the engine's tests natively for `Loading`'s 24 and the retries' 20, and filed's page legs in the
       pinned Chrome for Testing, debug and release, for `files.js`' 3.
       - **34 were caught by the cases as they stood.** Two of them make the run trap: a level never named answering
         the scene's report reads past the levels, and a pause past the most accepted overflows the cast to
         nanoseconds. One, a wrong size or SHA-256 tried again, first read the file whole to decide, which took its
         bytes, so it failed every fetch; rewritten to keep what it read, it was caught by the two cases it targets.
       - **10 survived until their cases were sharpened** (`6cc53c6`), each then caught on a worktree of `6c3dd88`:
         - a group that appeared handed again;
         - a block keyed by its layer alone, across zones;
         - a tree joining a failed group not failing;
         - a file already arrived left out of a level's count;
         - bytes counted after a file is whole or refused;
         - a second arrival of one file counted again;
         - a file refused after it arrived failing it;
         - a later refusal overwriting a level's why;
         - a level with files still to come called loaded;
         - the retries' pause cut to whole nanoseconds instead of rounded.
       - **3 are equivalent:**
         - `appearing` not checking a tree's own state: a waiting group holds only waiting trees;
         - walking the trees when nothing changed: the flag only saves the walk;
         - a second ask for one file counted missing twice: its entries balance.
     - **`appears` read** (the ninety-sixth session, `6c3dd88`): on the layer in `scene.records.json`, and as an
       entity's own key beside `layer`, on a prefab and on a placement, `Layer` when nothing says. A child's is
       refused, and so is a misspelt value, by the engine's reader and the tool's in the same words. `Content` answers
       each start entry's and placement's. 15 engine cases, 9 red on stubs, and 5 tool refusal cases.
     - **The loop and the tool's start split** (the ninety-sixth session, `38a4670`). They are built together because
       Output drawing during the wait would otherwise show trees made at load whose files had not arrived.
       - **The loop:** each tick hands the world what came back, the bytes taken of a file (`FileArrival`'s `Took`,
         sent by the web's fetch loader), each file whole and each refused. Then `appear()` makes the trees whose
         files are all in.
       - **While the first step waits,** Output runs at step -1 over the frame's real seconds and what has appeared
         is drawn.
       - **A refusal prints once.** Before the first step it ends the run with 1 only when a `Zone` or `Layer` tree
         failed. An `Entity` tree fails alone, before the first step or after it.
       - **The generated start:** at load it lays every tree, reserves every tree's handles in the start's order, and
         places each in `Loading` with its files' sizes. It keeps each in `LaidTrees` until `Loading` hands it to
         `makeAppearing`.
       - **`const ref Loading`** is a parameter Output's processors alone take.
       - **filed** draws a splash at step -1 before any file is in. A tree that appears alone does so once its file
         is in, and its file refused fails it alone while the run goes on.
       - **`children`'s case is rewritten to the new rule.** A game holding no `Handle` field now reserves every
         tree's handles at load as well, where before it reserved none, and still lifts no path.
       - **A bug found on the way:** a field naming no file was counted among its tree's files, which failed filed's
         load. The emitter now leaves it out, as the store's `want` does.
       - **Counts:** engine cases 21 new and the wait's rewritten, 22 red on stubs. Tool cases 12 new and children's
         rewritten one, each red on the tool of `9e55376`.
       - **Checks:** filed's page legs in Chrome for Testing and Firefox, debug and release, 20 cases each, none
         failed. Over the take-back's commit, the hello cube's web code rises 7,160 B and fps' 6,649 B, each record
         raised with its reason (`ed4f64e`; fps `5a3fe03`). The take-back adds 8,605 B to fps, whose physics remove
         hooks it runs, and nothing to the hello cube.
       - **Its 38 mutations** (the ninety-seventh session), on worktrees of `2e9a36f`, each on the fixture of the
         case it proves: the engine's tests natively for the wait, the refusal split, `appear()` and `Took`'s report
         (26), and filed, misfiled and mishooked for the tool's start (12).
         - **35 were caught by the cases as they stood.** One, nothing made between frames, also hung the run to its
           cap.
         - **3 survived until their cases were sharpened** (`830863e`), each then caught:
           - a tree that could not be made whole not printed, and one never failing, both caught once filed's `tardy`,
             first in `app.start`, has a child whose gain hook refuses it between frames;
           - each file wanted at size 0, caught once filed's splash prints the bytes in of the bytes its trees need.
       - **filed's three cases of `tardy`'s refused file were flaky.** The mutation runs found it: the file was missed
         once in 12 runs on an idle machine, and every time under five runs' load. Placed in the yard, its file was
         asked for last, and a run of two frames could end before it was read. They now put `tardy` first in
         `app.start` (`942b111`), as the sharpened gain-hook case does, so its file is asked for first and refused
         before the first step, whatever the disk's timing.
     - **Settled at the step, unobjected:**
       - Output's `Time` and `FrameTime` during the wait are step -1, `Time`'s dt the frame's real seconds since the
         last frame waited through, 0 at the first.
       - What Output asks of the devices is handed on during the wait.
       - The first list during the wait is whole. Later ones are whole only when the platform asks, so the first
         step's list is no longer always whole.
       - Every tree's handles are reserved at load in the start's order, whether it appears then or later, so a
         handle never depends on when a file arrives.
       - Every tree is in the origin zone and the layer `main` until KYR-61.
       - Progress is a `FileArrival` case, which the web's fetch loader sends, never counting bytes again across
         tries. Natively a file counts whole as it arrives, until a pack's streaming read (KYR-21).
       - An `Entity` tree's refusal never ends the run, before the first step or after it. When its file arrives is
         the network's timing, so whether the run ended would depend on that timing. A tree made at load still ended
         it until question 38 (2026-12-22).
       - Every refusal prints as `kyoten: refused at load: <why>`, before the first step or after it.
       - A camera claims its view, and a full table refuses its row, when the tree is made, refused between frames as
         a gain hook's refusal is.

- **2026-12-21, the owner: question 32, (A), a gain hook refusing a tree after the first step takes the tree back
  out** (the ninety-sixth session, laying out step 4's loop from the code; asked in full in the chat, the owner: "A
  (Recommended)").
  - **What it meets:** a gain hook runs as each row of a tree is made, and the engine's three, `addCollider`,
    `addBody` and `addCharacter`, may refuse (physics.md § Decided, 2026-12-06, question 14): Jolt past its bodies, a
    shape it cannot hold, and from KYR-10's part 3 a collider made from a model's broken mesh. When one refuses, the
    rows made before it are in their tables, and the hooks that took them have run, a body perhaps already in the
    physics world. Question 31 decided that after the first step such a tree fails and the run goes on, but the
    generated world could not take a row back out: `Destroy` is not built (the queues, components.md), and no
    `onRemove` hook ran, though the engine's three physics remove hooks exist. Without more, a half-made entity would
    stay, stepped and drawn, as question 28 decided no entity is.
  - **The example asked:** fps places 20 crates with `"appears": "Entity"`, each a model whose collider is made from
    its mesh. Crate 7's mesh is broken and its collider's hook refuses. Left in, crate 7 is drawn with no body, and the
    player walks through it.
  - **When it meets it:** in step 4, only a tree that says `Entity` and needs a file appears after the first step,
    since `Zone` and `Layer` trees hold the first step and a tree needing no file is made at load. KYR-61's zones
    streaming in, and `Create<P>`, meet the same later.
  - **The answer:**
    - The tree is taken back out, which is the narrow half of `Destroy` it needs. A tree is made whole between frames,
      before anything else moves, so each of its rows is the last of its table.
    - On a refusal, each component's `onRemove` runs for each row whose `onAdd` took it, in reverse of the order made,
      and each row comes off the end of its table.
    - Its handles answer gone for good, as a reserved handle whose row is refused already does until `Destroy` frees
      slots (components.md § Decided, 2026-12-13).
    - Then `Loading` fails the tree, the refusal is printed once, and play goes on.
    - `Destroy` later runs the same lose hooks and adds swap-and-pop and slot reuse.
    - Before the first step a refusal still ends the run with 1, the tree taken out first all the same.
  - **Why:** no part of a refused tree is ever stepped or drawn, which is question 28's rule, and one bad file streamed
    in does not stop a game, which is question 31's.
  - **The peers** (physics.md question 14's table, read at source in the sixty-fifth session):
    - none lets an add hook refuse: Bevy's hooks and flecs' observers return nothing;
    - Godot's Jolt module prints an error once and keeps the object without its body;
    - Rapier and PhysX grow with no limit to meet.

    None takes an entity back out, since none has the refusal.
  - **Rejected:** (B), the run ended with 1 until `Destroy` is built, so one bad streamed crate stops the game; (C),
    the tree kept without what its refusing hook would have done, as Godot does, which question 28 rejected for loading
    and physics question 14 for load.
  - **Built** (the ninety-sixth session, `9e55376`):
    - **The generated world runs `onRemove` for the first time.** `pass_added` notes which of a row's gain hooks took
      it. A row refused has those hooks undone in the reverse of the order they ran, never the refusing hook's.
    - **`takeBack` takes a tree out,** each row newest first, its lose hooks run, then off the end of its table
      (`unmake`).
    - **`Lookup.retire` makes a handle answer gone:** it bumps the handle's generation and unplaces its slot, which is
      not issued again until `Destroy`.
    - **The loader takes a tree back out** when a row of it is refused: the rows made so far, and the handles reserved
      for the rest.
    - **Cases, red first:** 6 engine cases, 1 red on a `retire` that did nothing; `staged` and `physical` 4 each, 2 of
      each red on the tool before it.
    - **`retire`'s four mutations,** on a worktree of `9e55376`, the engine's tests natively:
      - a slot past the lookup's end not refused: caught, the run trapping;
      - the slot left placed: caught by 2 cases;
      - a stale handle not refused: caught once a case retired a handle naming a generation its live slot does not
        hold (`73fe8a9`), as one read from a save or the network may;
      - the generation not bumped: equivalent through the lookup's API. The slot is unplaced all the same, so every
        handle of it answers gone; the bump is seen only by `place`'s assert, which no case can hold without trapping.
    - **The take-back's 11 mutations** (the ninety-seventh session), on worktrees of `2e9a36f`, physical's and
      staged's:
      - **7 were caught by the cases as they stood:** `takeBack` oldest first, its lose hooks not run, the loader never
        taking a tree back, the refusing hook's own remove hook run in the undo, a refused row's undo never run, the
        undo run on every row, and a refusal not noted against its hook. Each of the 4 tool cases green on their first
        run turned red.
      - **2 survived until their cases were sharpened,** each then caught: a row's remove hooks run in the order its
        add hooks ran, caught once physical's cart has a shape of its own beside its bed's (`5e38569`); and the undo
        run oldest first, caught once staged's refused gate holds a second component with a remove hook alone, `Calm`
        (`0e8eb53`).
      - **2 are equivalent:**
        - `takeBack`'s own `unmake` removed: each prefab entity's path is a family of its own, so each row of a tree
          is the last of its table, and the loader unmakes each row after `takeBack` all the same;
        - a tree's handles reserved for rows never made left reserved: nothing places them again, and a failed tree
          is never handed out again, as `retire`'s generation above.
- **2026-12-22, the owner: questions 33 to 37, each the recommendation, a model's mesh placed by a record** (the
  ninety-seventh session, laying out KYR-10's part 2 from the code, asked in full in the chat, 33 and 35 asked twice).
  The owner: to 34, "white should not be the default... The file material would be chosen unless you override that";
  to 36, "I like the idea of loader thread(s)"; to 37, "A sounds good". Asked again, 33 and 35: "A (Recommended)".
  - **What the code holds,** read for the questions:
    - the drawing ignores `Mesh`: every drawn entity is one shared box (`engine/src/platform/draw.kama`), and
      `DrawnMesh.mesh` is never read;
    - only the generated world reads a store, and the platform sees the `RenderFrame` alone;
    - `@kama/graphics` at `123ebe8`:
      - `GLTFLoader.parse(bytes:, resolver:)` runs on the CPU and takes no device;
      - a `Resolver` hands a `.gltf` its other files;
      - meshes are given by index, each with the file's name;
      - materials are `MeshStandardMaterial`s from their factors, and no texture is drawn yet (GFX-2's second part).
  1. **Question 33: a model is read once, outside the fence, into plain data the simulation holds.**
     - `Model`, in the frame tier, holds each mesh by name, with its primitives' vertices, indices and materials, and
       later the node tree.
     - Its reader is the loader's, `kyoten::content`, through `@kama/graphics`' `parse`. A contract in the frame tier
       names it, as one names a source's `FileReader`.
     - Processors read it from `Assets<Model>`. The platform builds its GPU geometry from it once per mesh, and physics
       its colliders (part 3).
     - **The owner's question back:** "none of kama packages or kyoten should depend on 'files'. To me files are just
       one particular storage type for data and streams should be the more general... Are streams the most general and
       optimal for memory data and/or streaming data? ... we should not think of 'json files' as a limitation, but as a
       requirement that we probably need to add a more general purpose interface as well. That sounds like a kama
       graphics addition? Does that impact your rec at all?"
     - **The answer:**
       - **kama's general byte interface is already the stream:** `std::io`'s `Reader` and `Writer`
         (`lib/std/io/streams.kama`), which fs, net, compress and serialization build on, moving unbounded data
         through a fixed buffer. A buffer in memory is one more `Reader`.
       - **kyoten opens no file by its path:** a source hands a file's bytes (question 20), and on the web the body
         streams into wasm memory, hashed as it arrives (questions 18 and 26).
       - **`@kama/graphics`' `parse` takes bytes, and a `Resolver` kyoten implements over its sources.** Only its
         `load(path:)`, for a one-shot program, names a file.
       - **A stream suits a format read front to back:** audio, video, a compressed pack, a streamed level.
       - **glTF is not one:**
         - its JSON is read whole before a buffer means anything;
         - an accessor reaches any offset of a buffer;
         - Bevy's loader is handed a stream and reads it to the end first (`reader.read_to_end(&mut bytes)`,
           `crates/bevy_gltf/src/loader/mod.rs:1190`, v0.20.1).
       - **kyoten checks a file's SHA-256 before any of it is used** (question 18), so a whole file is in memory before
         a parse. Streaming one into a parser checked as it goes needs a hash per chunk, as BLAKE3's verified streaming
         has *(general knowledge, not checked)*. Streamed audio and KYR-61's levels would want that, not glTF.
       - **So `@kama/graphics` needs nothing new here, and (A) stands:**
         - std's serialization is outside the fence because it is built on io's streams (ai-first-api.md § Decided,
           2026-11-09), so it is the stream's generality that keeps parsing out of the simulation;
         - another reader changes where the bytes come from, not who parses them;
         - moving `load(path:)` into a module of its own, so the parser's module names no file, is a tidy for the Linux
           box, which changes nothing here.
     - **What it amends:** question 19's "a kind is one type implementing one contract: its reader and its
       extensions". A kind still states its extensions in code. A kind whose reading needs code outside the fence
       names a reader beside it, behind a contract in the frame tier, as Jolt's adapter implements `PhysicsBackend`
       (physics.md § Decided, question 6).
     - **The peers** each parse a model file once, into one engine-wide mesh type that the renderer and physics both
       read:
       - Bevy's `Mesh`, in `bevy_mesh`, a crate with no GPU, which its glTF loader makes (read at source);
       - Godot's `ArrayMesh`, Unity's `Mesh` sub-asset and Unreal's `UStaticMesh` *(general knowledge, not checked)*.

       Bevy keeps the CPU copy beside the GPU's by default *(general knowledge, not checked)*.
     - **Rejected:**
       - (B) the file's bytes alone in the simulation, each user parsing them: a model parsed up to three times,
         Jolt's adapter naming a graphics library, and no processor able to read a mesh;
       - (C) the fence widened for the loader, which reads files and holds the GPU.
  2. **Question 34: a model's mesh draws with the file's own materials, each primitive its own.**
     - A `Material` the record writes replaces them all, as Godot's `material_override` does.
     - `Mesh` no longer requires `Material`, and **a `Mesh` with no `Material` draws the missing magenta** (the owner:
       "white should not be the default. I would think the industry standard 'missing pink' material would probably be
       the best and most obvious visual queue that something wasn't set").
     - An override per material, by the file's material name, is a roadmap row after.
     - **The peers,** read at source by a research pass, Godot's and Bevy's lines re-checked:

       | Engine | By default | Override |
       |---|---|---|
       | Godot 4.8 | the file's, one a surface | `material_override`, then each surface's, then the mesh's own (`scene/3d/mesh_instance_3d.cpp:393-409`) |
       | Unity | the file's, imported as sub-assets (manual) | the renderer's `sharedMaterials`, by slot |
       | Unreal | the file's, as material slots (docs) | `OverrideMaterials`, by slot |
       | Bevy 0.20 | the file's when its scene is spawned; a primitive placed by hand draws nothing ("Requires a [`MeshMaterial3d`] to be rendered", `crates/bevy_mesh/src/components.rs:68`) | another `MeshMaterial3d` on a primitive's entity |

     - **Settled with it, for the owner to object to:**
       - the magenta is (1, 0, 1), Unity's error colour *(general knowledge, not checked)*. Bevy's default material is
         `Color::srgb(1.0, 0.0, 0.5)` (`crates/bevy_pbr/src/lib.rs:260-266`, v0.20.1);
       - a glTF primitive the file gives no material draws glTF's own default material, which the spec defines, as
         Bevy (`GltfAssetLabel::DefaultMaterial`) and three.js do. The file said something, so it is not missing;
       - the hello cube and fps' blocks, which write no `Material`, gain `"Material": {}`, so their frames hold.
     - **Rejected:** (B) an override per material now; (C) the record's alone, which loses the artist's materials.
  3. **Question 35: a mesh name the file does not hold, or holds twice, is refused at build.**
     - The refusal names the record, the file and the meshes the file holds. A mesh with no name cannot be placed.
     - `kyoten generate` reads the names and lists them in the model's manifest entry, so the loader turns a name into
       its place in the file and refuses in the same words.
     - **The owner's question back:** "do we currently care about names? I'm curious why you are saying option A?"
     - **The answer:**
       - the address is decided as the file's name for the mesh ([rendering.md](rendering.md) § Decided, 2026-12-19,
         item 1), the name an artist gave it;
       - part 4 lays a placed model's parts over by name ([components.md](components.md) § Decided, 2026-12-19,
         item 3), and an index shifts when the file is reordered;
       - unrefused, a re-export renaming `crate` draws nothing without a word, and a repeat picked silently lets a
         re-export that reorders the meshes change what is drawn;
       - the file the build reads is the one a player gets, its hash pinned in the manifest, so the check costs nothing
         at run time.
     - **The peers:** none refuses a repeat:
       - Bevy keeps the last (`named_meshes.insert`, `crates/bevy_gltf/src/loader/mod.rs:908`, v0.20.1);
       - Godot and three.js rename (`_gen_unique_name_static`, `createUniqueName`);
       - Unity's Addressables takes the first match (`BundledAssetProvider.cs`).

       A missing one is refused at load by Bevy's labels ("does not contain the labeled asset") and by Addressables.
     - **Rejected:** (B) a repeat taking the first; (C) an index beside the name, two ways to say one thing.
  4. **Question 36: natively a model is read on the loader thread,** after its file's read and check, and the plain
     `Model` crosses to the world.
     - On a threaded web build it is read on its worker too, with KYR-8's threaded build.
     - On a single-threaded web build, most of them, it is read on the page between frames (the owner: "I like the idea
       of loader thread(s) and that also is something on web when the web is using multiple threads... but when the
       web is single thread (which may be most cases) then yes it would be on the main").
     - **Probed before it is built** (the ninety-seventh session, on the pin, 0.9.1232, `@kama/graphics` at `123ebe8`):
       a program parses a GLB with `GLTFLoader.parse` and copies each primitive's positions, normals, indices and
       material factors into plain arrays, once on the main thread and once on a spawned isolate, the plain model sent
       back over a channel. Both answer the same, so the plain `Model` crosses between isolates as question 33 wants.
       Two files of our own, made by a script (`make_kit.py`), each timed warm, three runs each:

       | The file | Native, debug | Native, release | wasm under node, debug | wasm, release |
       |---|---|---|---|---|
       | a kit, 5,832 B: 3 meshes, 4 primitives, 96 vertices | 0.5 ms | 0.1–0.2 ms | 1.9 ms | 0.6–1.6 ms |
       | the kit and a ground grid, 23.6 MB: 491,497 vertices, 2,940,144 indices | 430–490 ms | 58–63 ms | 1.13–1.22 s | 130–270 ms |

       The first run of each wasm program was slower still, 32 ms and 76 ms for the kit, as node compiles it. So on a
       single-threaded web build a model of that size holds the page's thread for several frames while it loads,
       which a threaded build (KYR-8) moves off it.
     - **The peers:**
       - Bevy parses on its `IoTaskPool` (`crates/bevy_asset/src/server/mod.rs:427`), decoding textures in a parallel
         scope off the web;
       - Godot, Unity and Unreal convert at import, in the editor, and load their own form asynchronously;
       - Godot's run-time glTF loader runs on the calling thread.
     - **Rejected:** (B) the main thread everywhere.
  5. **Question 37: the files a `.gltf` names are the model's files.**
     - `kyoten generate` finds them by parsing the model, each resolved beside it, checks each is held, and lists it
       with its hash.
     - The loader asks for them with the model, which is read once all have arrived, their bytes handed to the parse
       through its `Resolver`.
     - An image is fetched before textures are drawn (step 14), since the loader checks it.
     - **The peers:**
       - Bevy loads a model's buffers and images as its dependencies, loaded "with dependencies" once all are
         (`crates/bevy_asset/src/server/mod.rs:1161`);
       - glTFast reimports a model when its `.bin` or an image changes (`DependsOnSourceAsset`, `GltfImporter.cs`);
       - Godot's run-time loader tracks none (a TODO since 2021, `modules/gltf/gltf_document.cpp`).
     - **Rejected:** (B) `.glb` alone until a later row.
  6. **Settled with them, for the owner to object to:**
     - a kind states its extensions as a constant the build reads through `kama query`, since kama's fix for KY-92
       answers a constant's value and not what a function returns. It is probed first. **Probed** (the ninety-seventh
       session, on the pin): a contract may require `comptime string extensions;`, and kama refuses a kind missing it
       ("requires the constant `extensions` — declare `public comptime string extensions = …;`") or declaring it of
       another type; `K::extensions` reads it generically; and the query the tool already runs, `--search "" --json`,
       answers each type's constant with its `container` and its `value`;
     - `Mesh` holds either a built-in shape or a model's mesh, and a record writing both is refused.
  7. **Built, the extensions** (the ninety-seventh session, `9cd4b59`, its fixture sharpened in `f96c466`):
     - **`AssetKind` requires `comptime string extensions;`** in place of `static fn string extensions()`, and `Bytes`
       states `"*"`.
     - **The tool reads each type's `comptime` strings** from the query it already runs, held on its index entry, the
       cache's format raised to 9.
     - **A file is read by its kind** when its name ends in a dot and one of the kind's extensions, the letters' case
       of both aside; `"*"` reads any. Settled with it, for the owner to object to: the case aside, as Godot matches
       (`p_path.right(ext.length()).nocasecmp_to(ext) == 0`, `core/io/resource_loader.cpp:77`, `1d0a6fe`), where
       Bevy keys its loaders by the extension as written (`extension_to_loaders`,
       `crates/bevy_asset/src/server/loaders.rs`, `640b444`), so a `B.GLB` exported on Windows is read.
     - **Refused at build,** in a record and in a placement:
       - a file its kind does not read, naming the kind and the extensions it reads;
       - a field of a type that states no `extensions`, once at its type, which kama's check refuses too, the build
         saying it first.

       KY-92's stopgap refusal of every kind but `Bytes` is gone.
     - **Cases, red first:** misfiled's two refusals of a file its kind does not read, and its count; then 21 cases
       green, filed's 39 and the engine's 1,635.
     - **Mutations,** on a worktree of `9cd4b59`, misfiled:
       - the file's name not lowered: caught, by 2 cases;
       - `"*"` not read as any: caught, by the count;
       - a type stating none not refused: caught, by 2;
       - the kind's extension not lowered, and the placement check not skipping a type that states none: both
         survived, since every kind stated lower case and no placement set such a field. misfiled's `Text` now states
         `"TXT"` and a placement sets `Noted` (`f96c466`), and both are caught, by 2 cases and by 3.
     - **Found by CI** (run 51214899611, the ninety-eighth session): c1 raised the tool's `cacheFormat()` to 9, a type's
       string constants cached, and two cases still held 8, spin's of an answer of another format and wrongstage's of
       the keys cached for `solver`, red on five of seven jobs. Both hold 9 since `7016a4a`, wrongstage's entry ending
       `"constants":{}`.
  8. **Built, the model** (the ninety-seventh session, `0a3d6d1` and `a8508aa`):
     - **A kind and how it is read are two contracts.**
       - `AssetKind` states the extensions alone.
       - A kind that reads itself from its bytes implements `ReadFromBytes`, whose `ctor read(bytes:)` the world calls.
         `Bytes` and a game's own are such kinds.
       - Any other kind is read by a type implementing `AssetReader<K>`, `Sendable`, whose `read(bytes:)` returns the
         kind. The world holds one and makes it by `make()` as the world is made.
       - The store's `readInto` became `hold(asset:, read:)`, which takes what was read, so a store names no way of
         reading.
       - Why: the frame tier names no module above it, so a reader outside the fence names the kind it reads, as
         Jolt's adapter names `PhysicsBackend`, and the build finds it. Bevy's `AssetLoader` is a type of its own,
         `Send + Sync`, its `type Asset` the kind it makes and the extensions its own
         (`crates/bevy_asset/src/loader.rs:32`, v0.20.1), and Godot's `ResourceFormatLoader` is one beside the
         resource it loads *(general knowledge, not checked)*.
     - **`Model`, in the frame tier, is plain data.**
       - Each mesh is held by the file's name, in the file's order. Each of its primitives holds every attribute
         `@kama/graphics` names, three.js's names (`position`, `normal`, `uv`, `color`…), each value a `float32`. A
         normalized integer is held as the number it stands for.
       - Each primitive also holds its indices as `uint32`s, glTF's mode as its topology, and its material as a
         `Material`: the file's colours turned from linear into sRGB by three.js's `LinearToSRGB`, as a record writes
         them, with metalness, roughness and emissive. A primitive the file gives no material holds glTF's default.
       - It states `"glb gltf"`.
     - **`kyoten::content::ModelReader`** parses through `@kama/graphics`' `GLTFLoader.parse` with no other files.
       Those are part 2's c5. A file glTF refuses is refused with the loader's reason. The content module's fence gains
       `std::math`, `graphics` and `graphics::loaders`, and `kyoten check` holds the engine to it. `Material` and
       `Color` declare `Sendable`, which a `Model` crossing to the loader thread (c6) needs.
     - **The build finds each kind's reader** through the `implements` kama's query answers.
       - A kind that is a `ReadFromBytes` needs none.
       - Each other kind is read by the one type the game or a dependency declares implementing `AssetReader` of it,
         exported and made by a public `make()` taking nothing. The generated world imports it and holds it beside the
         kind's store.
       - Refused at build, at the first file naming the kind: a kind no type reads, one two types read (naming both),
         and a reader the world cannot make or import.
       - Settled with it, for the owner to object to: one reader a kind. Bevy lets several loaders make one type, each
         by its own extensions, as above, and so does Godot *(general knowledge, not checked)*. A second reader of
         `Model`, an FBX one say, would then state its own extensions. That form is a roadmap row when it is wanted.
     - **The fixture `modeled`:** a prop names `models/kit.glb`, written by `make_kit.py` (no third-party file). The
       tool lists it in the game's manifest, and the generated world reads it with `ModelReader`. Natively, its
       generated `run` has the model parsed before the first step, and a processor reads each mesh and its primitives
       from `Assets<Model>`.
     - **Cases:** the engine's 14 model cases, on a GLB built in code (`model_tests.kama`): its attributes, 16-bit
       indices, a normalized colour, a strip, the file's material and glTF's default, a refused file, and the store
       holding it, 1,648 cases in all. The tool's, red on the tool of `0a3d6d1`: misfiled's four reader refusals and its
       count, 5 of its 25, and modeled's 3 of its 7 ("type `Model` has no constructor `read`").
     - **After the push:** the mutations of the engine's 14 model cases, green on their first run, and of the tool's
       reader.
     - **Its mutations** (the ninety-eighth session, on a worktree of `da2f24a`, each on the cases it proves): 55, 39
       caught at once. One is equivalent: the emissive's intensity left unread, since no `@kama/graphics` loader sets
       `emissiveIntensity`, so it is always the material's 1.0, which is `Material`'s too. 15 survived, each on a form
       the cases held none of: question 39's POINTS primitive (`aa8db18`) holds the points topology, and `ad69645`
       adds the rest:
       - the engine's `kinds()`, a second GLB built in code: lines on 32-bit indices, a line loop on 8-bit, a line strip
         whose texture coordinates are normalized 16-bit, and a fan with a normalized signed byte, a normalized signed
         16-bit held exactly, since its scale's mistake is below the cases' tolerance, and a uint32 attribute, which glTF
         allows for none and the loader reads all the same, beside a colour in sRGB's linear segment: the sRGB turn's
         linear segment, the normalized uint16, int8 and int16 scales, `atLeastMinusOne`, a uint32 attribute, 32- and
         8-bit indices, and the line, loop, strip and fan topologies, 12 in all;
       - misfiled's `Hushed`, whose reader's `make()` is private: the public check;
       - modeled's `Tag`, whose reader counts what it reads, two files of it, so a reader made for each file in place
         of the world's one shows.
       Their second run (the same session, on a worktree of `8a7752b`, the code of `ad69645` before its rebase): each
       of the 15 caught by the case written for it.

- **2026-12-22, the owner: questions 38 and 39, each (A)** (the ninety-seventh session, found as part 2's c2 was built
  and step 4's mutations ran; asked in full in the chat, the owner: "38 A, 39 A").
  1. **Question 38: an `Entity` tree's refusal never ends the run, a tree made at load included.**
     - **What it meets:** at load, `startWorld` makes each tree that waits for no file, its rows' gain hooks run as
       each is made, and every refusal joins the load's: the run ends with 1 before the window opens. A tree waiting
       for a file is made later, and an `Entity` one refused then fails alone while the run goes on. Question 31's
       "a start tree's gain hook refusing ends the run with 1" and step 4's settled "an `Entity` tree's refusal never
       ends the run, before the first step or after it" disagreed for a tree made at load, so a pickup's refused
       collider ended the game when it named no file and failed the pickup alone when it named one.
     - **Decided:** `startWorld` fails an `Entity` tree refused at load alone, the refusal printed once and the tree
       failed in `Loading` and the splash showing it, as the loop fails one between frames. Only a `Zone` or `Layer`
       tree's refusal at load ends the run, so whether a refusal ends it follows the tree's `appears` alone, never
       whether it waits for a file. This amends question 31's "a start tree's gain hook refusing ends the run with
       1" for an `Entity` tree.
     - **The peers,** from question 31's read: a failed asset never ends Bevy's run (v0.20.1) or Unity Addressables'
       (2.9.1), and Godot's only when the main scene fails (4.8-stable), the part a `Layer` tree plays here.
     - **Rejected:** (B), every refusal at load ending the run and the settled line amended instead.
     - **Built** (the ninety-eighth session, `e07d06e`):
       - **`startWorld` keeps the trees' refusals apart** from the load's: `makeAppearing` is handed a `LoadRefusals`
         of its own. When the world `cannotStart()`, a `Zone` or `Layer` tree having failed, or when anything else at
         load was refused, they join the load's (`LoadRefusals.addAll`, each line once, in its order) and the run ends
         with 1, as before.
       - **Otherwise the world keeps what they said** (`sayLater`), each `Entity` tree already failed in `Loading` by
         `treeRefused`, and `appear()` hands it back once, first, so the loop's `appearNow` says each line as it says a
         tree refused between frames. `startWorld` itself prints nothing.
       - **Cases, red first:** the engine's `addAll`, 1 case, red on a stub; physical's 3, on `refusedRecord()` with the
         cart and the crate each written `"appears": "Entity"`: the run goes on and ends 0, each refusal said once, and
         the walls and the player run on with both trees taken back out. Two were red on the tool before it, the run
         ending 1; the third, each said once, was green there too, as the run ending 1 also said each once, so a
         mutation proves it. physical's case of `Layer` trees still ends 1.
       - **Its 9 mutations** (on a worktree of `8a7752b`, the engine's tests and physical's): 7 caught, `addAll` adding
         a line twice or none, the trees' refusals never kept, kept twice or joined to the load's, and `appear` keeping
         what it said to say again or never handing it back. 2 survived, each half of `startWorld`'s
         `no.any() || world.cannotStart()`, since spin's mod made both true at once and no other case refused at load
         with only one:
         - without `no.any()`, an `Entity` tree's refusal beside another at load is kept for a loop that never runs,
           and never said;
         - without `cannotStart()`, a `Layer` tree's refusal alone is kept for the loop, which says it on its first
           tick and ends with 1 as before, but only after the window and the platform are open.

         spin's 2 cases in `1c867b6`, each green on its first run, catch them on a worktree of it: a second camera
         placed alone, a `Layer` tree, refuses the start, and one placed `"appears": "Entity"` beside the refused
         `Weather` world record is named among its refusals.
       - **Web code:** every game links the world's kept lines and `addAll`, though neither game refuses a tree: the
         hello cube 381,087 B to 381,758 B and fps 668,426 B to 668,690 B, all of it in the wasm, each measured at the
         commit before it to the byte and its record raised with its reason.
  2. **Question 39: what `@kama/graphics`' glTF loader says of a file reaches the game with the file's path.**
     - **What it meets:** `parse` is handed bytes, so its notices, printed to stderr as
       `@kama/graphics: glTF: <pointer>, <what>`, name no file, and a game reading many models cannot tell which one a
       notice is about.
     - **Decided:** the loader's notices come back as data, and kyoten prints each with its file's path, as it prints a
       refusal.
     - **Found after the answer, reading the loader:** `@kama/graphics` already hands them back, at kyoten's pinned
       `123ebe8` as on its origin's `7f7b478`. `GLTF.notDrawn()` lists what it reads and does not draw yet, and
       `GLTF.issues()` the glTF rules a file breaks, each typed, at its JSON pointer, with glTF-Validator's code.
       `parse` prints each one's `message()` and nothing else, and only while `GLTFLoader.printNotices()` is on, "off
       for a program that reads the list itself" (rendering.md § Decided, 2026-12-14). So the package needs no row,
       and the work is kyoten's, in KYR-10's part 2: `ModelReader`, which leaves the printing on today, turns it off
       and hands each notice back beside the `Model` (how: question 40, below), and the loop prints each as
       `kyoten: <path>: <notice>`, the path the arrival's own, as `takeArrivals` names a refused file.
     - **The peers** *(general knowledge, not checked)*: three.js's `GLTFLoader` warns through `console.warn`, naming
       no file, and Bevy's load errors carry the asset's path.
     - **Rejected:** (B), `parse` taking a name to prefix its own printing, which a game or a test could not route;
       (C), as it was.
- **2026-12-22, the owner: question 40, (A)** (the ninety-eighth session, found in plan mode as question 39's fix was
  laid out from the code; asked in full in the chat, the owner: "A (Recommended)").
  1. **Question 40: a reader hands back what it reads past through a list each read is handed.**
     - **What it meets:** question 39 has a model's notices come back to kyoten as data, printed with the file's path,
       but a reader is handed the file's bytes alone and returns the asset or a refusal. `AssetReader<K>.read(bytes:)`
       had nowhere to put a notice, so `ModelReader` could only leave `@kama/graphics`' own printing on, which names no
       file.
     - **Decided:** each read is handed a list to add its notices to, `ref DynamicArray<string> notices`, on both ways a
       kind is read: `AssetReader<K>.read(bytes:, notices:)` and `ReadFromBytes`' `ctor read(bytes:, notices:)`. A
       reader with nothing to say leaves it alone. The world hands each read a list of its own and prints each notice
       as `kyoten: <path>: <notice>`, the path the arrival's. The list travels with the read, so it crosses back from
       the loader thread with the model (c6).
     - **The peers:**

       | Peer | How a loader reports what it reads past | Read |
       |---|---|---|
       | Unity's `ScriptedImporter` | it is handed an `AssetImportContext`, whose `LogImportWarning(string, Object)` logs one | the script reference's page, Unity 6000.7 (its title); the importer handed the context *(general knowledge, not checked)* |
       | Bevy 0.20.1 | `AssetLoader::load` is handed a `&mut LoadContext`, which has `path()` and no warning method, and returns `Result<Asset, Error>` | `crates/bevy_asset/src/loader.rs` |
       | Godot | the resource and an error code; a warning goes to the log through `WARN_PRINT` | *(general knowledge, not checked)* |
       | `@kama/graphics` | its GLB reader is handed a list it adds to, `readGlb(bytes:, found: ref framing)` | `src/loaders/gltf.kama`, `123ebe8` |

     - **Rejected:** (B), `read` returning the asset and its notices together (`Result<Read<K>, …>`), which every reader
       wraps when it has nothing to say and whose refusal carries none; (C), the list on `AssetReader` alone, so a kind
       that reads itself could never say one, two ways and a gap.
  2. **Built, questions 39 and 40** (the ninety-eighth session, `aa8db18`):
     - **The two contracts take the list:** `AssetReader<K>.read(bytes:, notices:)` and `ReadFromBytes`' `ctor
       read(bytes:, notices:)`, `ref DynamicArray<string> notices`. `Bytes` says nothing. The frame tier's `World`
       takes it on `arrived(slot:, bytes:, notices:)`, and the generated world hands it to each store's read of the file.
     - **The loop says each** in `takeArrivals`, a list of its own for each file that arrives, as
       `kyoten: <path>: <notice>`, the path the arrival's, `content/models/kit.glb`, as a refused file is named.
     - **`ModelReader` turns the loader's printing off** (`printNoticesMut() = false`) and adds each `GLTF.notDrawn()`
       item's `message()`, then each `GLTF.issues()` item's, the order the loader printed them in.
     - **Cases, red first:** the engine's 3 on `dust()`, a GLB built in code whose one POINTS primitive's POSITION has no
       min or max: the reader hands back the not-drawn line, then the broken rule's, red with the loader printing them
       itself; a POINTS primitive read with its topology, and a file read whole handing back nothing, each green on its
       first run, so mutations prove them. modeled's 2, its kit's fourth mesh `dust` written by `make_kit.py`: the run
       says `kyoten: content/models/kit.glb: glTF: /meshes/3/primitives/0, a POINTS primitive, is read but not drawn
       yet` and no line of `@kama/graphics`' own, red before it, and the mesh read, green on its first run.
     - **Web code:** every game links the loop's list and its lines, though neither game names a file: the hello cube
       381,758 B to 381,553 B, 205 B less in the wasm, and fps 668,690 B to 669,046 B, 356 B more, each measured at the
       commit before it to the byte and its record written with its reason.
     - **Its 9 mutations** (on a worktree of `8a7752b`, the engine's tests and modeled's), each caught: the loader's
       own printing left on, what it does not draw or the rules a file breaks not handed back, the two in the other
       order, a notice handed back for every file, a POINTS primitive dropped, a notice said without its file's path
       or never said, and each read handed the loop's list in place of one of its own.

- **2026-12-23, the owner: question 41, (A), one source written whole** (the ninety-eighth session, raised laying out
  part 2's c3 from the code; asked in full in the chat with the peers' read at source, the owner: "one source written
  whole, as recommended"). Asking, the owner: "you can null fields out in overrides but it does seem a bit messy and I
  don't want to have ugly CSS style cascading issues", and "I think typically people would derive from assets in clean
  and organized ways and hopefully not super deep. prefabs are more composites".
  1. **Question 41: one `Mesh` holds a built-in shape or one mesh of a model, and a record writes it whole.**
     - **What it meets:** records are laid over a component's `default ctor` field by field, in layers (the engine's
       content, the game's, a base prefab, a variant, a placement's `values`), a field a layer leaves out keeping the
       one below. `Mesh` holds `shape` alone, and c3 adds the model form decided with question 33,
       `"Mesh": { "model": "models/kit.glb", "mesh": "crate" }`. As three fields side by side, a placement writing
       `"Mesh": { "shape": "Box" }` over a prefab drawing the kit's crate would keep the prefab's `model` and `mesh`,
       and draw the crate, unless it wrote each of them `null`.
     - **Decided:** what `Mesh` draws is one value, its source: a built-in shape, or a model and one of its meshes.
       A record writes it in either form, as decided: `"Mesh": { "shape": "Box" }` or
       `"Mesh": { "model": "models/kit.glb", "mesh": "crate" }`. A layer that writes any of `shape`, `model` and
       `mesh` writes the source whole and replaces the one below it, whichever form that was, so a variant or a
       placement switches between them with no `null`. A layer that writes none of them keeps the source below. A
       field of `Mesh` beside the source, such as GFX-4's `castShadows`, is laid field by field as every field is.
       `"Mesh": null` still drops the component.
     - **Refused, at build and at load in the same words:** a record writing both forms, `model` without `mesh`, and
       `mesh` without `model`. A variant changing only the mesh writes the model too.
     - **How the generated laying holds the source as one value** is laid out with c3 from the code, a probe first.
     - **The peers,** read at source (2026-12-22, the files kept in `.scratch/s98/peers41/`, machine-local):

       | Peer | What holds the mesh | A built-in shape and a file's mesh | An override |
       |---|---|---|---|
       | Godot 4.8 | `MeshInstance3D.mesh`, a `Ref<Mesh>` | one property: its hint lists `BoxMesh` with `ArrayMesh` and `Mesh` (`mesh_instance_3d.cpp` 938), `BoxMesh` a `PrimitiveMesh`, a `Mesh` (`primitive_meshes.h` 45, 161) | an instance saves what has changed (`packed_scene.cpp` 920), a resource by its reference, so `mesh` whole |
       | Bevy 0.20.1 | `Mesh3d(Handle<Mesh>)` | one handle: a `Cuboid` is made into a `Mesh` asset (`bevy_mesh`'s `primitives/dim3/cuboid.rs`) | a scene's patch "sets only the `width` field" of a struct, but "Enums require specifying every field" (`crates/bevy_scene/src/lib.rs` 242, 285) |
       | Unity 6000.0 | `MeshFilter.sharedMesh`, a `Mesh` | one reference: a built-in cube is a mesh among the built-in resources | an override per property, a reference one value; "If your project has many instance overrides, it can be hard to track which changes take effect, so consider using prefab variants" (the Manual's Prefab instance overrides) |
       | three.js r188 | `Mesh.geometry` | one object: `BoxGeometry extends BufferGeometry` | no prefabs |
       | PlayCanvas (engine `25f61f0`) | the render component's `type` beside its `asset` | a discriminator, `'asset'\|'box'\|…`, `asset` read only when `type` is `'asset'` (the render component's `component.js` 67, 298–307) | an override per field |
       | A-Frame 1.8.0 | the `geometry` or the `gltf-model` component | two components, each setting the entity's one `'mesh'` object, the later replacing the earlier | a mixin's properties merged one by one |
       | Roblox | `Part.Shape` or `MeshPart.MeshId` | two classes | not checked |

       None documents a limit on how deep variants go.
     - **Rejected:**
       - (B) three fields side by side, a named model drawn over the shape: a base's `model` lingers under a layer
         writing a shape until it is written `null`, the cascade the owner ruled out, and no peer holds a shape and a
         file's mesh as separate fields that both stay live;
       - (C) two components, a shape's and a model's, as A-Frame and Roblox have: two ways to draw one thing, a layer
         switching by dropping one and adding the other, and the decided `"Mesh": { "model": … }` form changed;
       - (D) a discriminator beside the fields, PlayCanvas's `type`: each field laid alone with no `null`, but the
         decided form gains `"shape": "Model"`, and a model's fields lie inert in the records under any other shape.
  2. **Laid out with c3, the probe first** (the ninety-ninth session, `.scratch/s99/mesh-source/`, on the pin,
     0.9.1232):
     - **The source is a kama enum with payloads:** `type enum MeshSource { Shape(MeshShape shape), Model(Asset<Model>
       model, uint32 mesh) }`, a `Mesh`'s field `source`, its default `Shape(Box)`. It compiles under
       `@generate(Serializable, Deserializable)`, is held in a `type value` and copied with it into `DrawnMesh`, and
       crosses as `Sendable` once each type it holds declares it.
     - **Its wire form,** for a save, a replay and the network, is kama's adjacently tagged one,
       `{"tag":"Model","value":{"model":{"slot":3},"mesh":2}}`, and kama's `mergeFrom` writes an enum whole: a case laid
       with one of its fields is refused, "missing field `source.Model.model`", as Bevy's scene patches require every
       field of an enum (question 41's table). So the type itself holds question 41's rule.
     - **The record form is lifted,** since the strict reader refuses `shape`, `model` and `mesh` once the field is
       `source`: the loader and the build lift the three out of each tree, as a collision layer's name is lifted, and
       set the source once the component is laid, the model's path to its slot and the mesh's name to its place in the
       file.
     - **Settled with it, for the owner to object to:**
       - the manifest lists the mesh names of each file a `Mesh` names, in the file's order, a mesh with no name as
         `""`, since only a `Mesh`'s source turns a name into a place in the file; `generate` reads them through
         `ModelReader` and keeps them in its hash cache beside the file's hash, so a file is parsed again only when it is
         hashed again;
       - a record writing `source`, the wire form, which names a slot, is refused, as one writing an `Asset`'s slot is;
       - a `.gltf` whose buffers are other files is refused at build with the loader's reason until c5 hands it them.
- **2026-12-23, the owner: question 42, (A), the missing magenta drawn unlit** (the ninety-ninth session, raised laying
  out c3 from the code; asked in full in the chat with the peers' read at source, the owner: "Unlit as recommended").
  1. **Question 42: a `Mesh` with no `Material` is drawn in an unlit (1, 0, 1).**
     - **What it meets:** question 34 has a `Mesh` with no `Material` draw the missing magenta, and settled its colour as
       Unity's error colour, but not how it is drawn. The platform makes each `Material` a `@kama/graphics`
       `MeshStandardMaterial`, which the sun and the ambient light shade; the library's `MeshBasicMaterial` is unlit, one
       flat colour (its FEATURES.md, "Unlit material", built).
     - **Decided:** the platform draws a shape with no `Material` in one `MeshBasicMaterial` of (1, 0, 1), shared by
       every such mesh. Each face is the same flat magenta in light and in shadow, which no material a record writes
       draws until `Material` gains an unlit flag (glTF's `KHR_materials_unlit`), so it is never mistaken for a chosen
       one. A model's mesh with no `Material` still draws the file's own materials (question 34).
     - **The peers,** read at source (2026-12-23):

       | Peer | A mesh with no material, or a broken one | Lit | Read at |
       |---|---|---|---|
       | Unity's URP | its error shader, `return float4(1,0,1,1);`, the vertex only transformed | no | `Packages/com.unity.render-pipelines.universal/Shaders/Utils/FallbackError.shader`, Graphics `master` |
       | Bevy 0.20.1 | the default handle's `StandardMaterial`, `base_color: Color::srgb(1.0, 0.0, 0.5)`; a `Mesh3d` alone "Requires a [`MeshMaterial3d`] to be rendered" | yes, `unlit` not set | `crates/bevy_pbr/src/lib.rs`, `PbrPlugin::build`; `crates/bevy_mesh/src/components.rs` |
       | Godot (master) | the default material, `ALBEDO = vec3(0.6); ROUGHNESS = 0.8; METALLIC = 0.2;`, no magenta | yes, no `unshaded` mode | `servers/rendering/renderer_rd/forward_clustered/scene_shader_forward_clustered.cpp` |
       | three.js r170 | `material = new MeshBasicMaterial()`, white | no, by its class *(its shader not read)* | `src/objects/Mesh.js` |
       | Unreal | not read | | |

     - **Rejected:** (B) a lit standard material of (1, 0, 1), as Bevy's default handle is, which adds no code to a
       game but reads as a dark purple, or not at all, in shadow and at night.
  2. **Built, c3 with it** (the ninety-ninth session), engine and tool together, since the engine's half changes what
     every generated game lays:
     - **The frame tier.** `Mesh` holds `source`, a `MeshSource`, whose default is `Shape(Box)`, and answers its
       model's `Asset<Model>` by `model()`, none for a shape. It is 12 bytes, where it was 4: the enum's 4-byte tag,
       then a model's slot and its mesh's place. `Mesh` requires `kyoten::world::Transform` alone. `DrawnMesh`'s
       material is an `Optional<Material>`, none for an entity holding no `Material`.
     - **The content tier lifts and sets the source,** so the build and the loader refuse in the same words.
       - `liftMeshSource` lifts `shape`, `model` and `mesh` out of each tree, lowest layer first, the highest
         writing any of them taking the source whole.
       - It refuses in each layer: both forms; `model` or `mesh` alone; a shape no `MeshShape` has, naming the ones
         it has; a path or a name of the wrong form; and `source`, the wire form.
       - Once the component is laid, `meshSourceOf` turns the model's path to its file's slot, as an `Asset` field's
         is, and the mesh's name to its place in the file through `meshNamed`, which refuses a name the file does not
         hold, naming its meshes, and one it holds more than once, naming both places.
       - A game whose records name no model reads none: its loader calls `meshShapeOf` instead, which refuses a model
         a later content layer writes, saying the game reads none. Settled with it, for the owner to object to, since it
         keeps a game drawing only shapes from linking `Model`'s store and reader. A mod drawing a model in such a game
         is a roadmap row of its own when it is wanted, with the mods themselves.
       - `ManifestEntry` lists the file's mesh names, and the manifest is format 2.
     - **The platform** draws a shape with no `Material` in the missing material: one `MeshBasicMaterial` of (1, 0, 1),
       made the first time a mesh needs it and shared since. A model's mesh is still drawn as the box until c4.
     - **The tool** (`tools/kyoten/src/mesh_sources.kama`) reads each `Mesh` of the prefabs, their variants, their
       children and each placement as the loader will, through the same `liftMeshSource` and `meshNamed`.
       - It finds the model through the sources, as an `Asset` field's file is found, and reads its mesh names
         through the content tier's document read, `meshNamesOf` (question 43), keeping them in the hash cache beside
         the file's hash. The cache is format 2, and a file is read again only when it is hashed again.
       - The manifest lists the meshes of each model a `Mesh` names, and `[]` for every other file.
       - A game whose only model is a `Mesh`'s gets a store of models and their reader in its world (`drawModels`).
         The generated loader hands such a family the asset table, and the world wants a row's model, so its tree
         appears once the file is held.
       - The extract lists a family holding no `Material` with none. The records that relied on `Mesh` bringing a
         `Material` now write `"Material": {}` on the line they had: the hello cube (still 15 lines), fps' `block`,
         and the fixtures `children` and `drawn`.
       - Its count line says "1 asset file" in the singular.
     - **The cases.**
       - The engine: `mesh_source_tests.kama`, the forms, each refusal, `meshNamed`, `meshSourceOf`, `meshShapeOf`
         and the wire form, and `draw_tests.kama`'s missing material, 44 cases.
       - The tool: `modeled` draws the kit's meshes by name, through a variant switching shape to model and back and
         three placements, its manifest and cache holding the mesh names. The new fixture `meshed` is a game whose one
         model is a `Mesh`'s. `misfiled` holds each refusal at build, 14 more, including a `.gltf` whose buffer is
         another file, refused with the loader's reason until c5. `requires`' crate is drawn in the missing magenta.
       - Each was green on its first run, so its mutations run after the push. **The engine's 18** (the 101st
         session, on a worktree of `16f81d2`'s code, the engine's tests natively in debug) were each caught:
         `liftMeshSource`'s four, `meshSourceOf`'s two, `meshShapeOf`'s, `meshNamed`'s four, the asset table's mesh
         names, the manifest's format and its entry's names, the missing material's colour and the platform's choice
         of it, and `meshNamesOf`'s two (question 43's item 3). **The tool's 14** (on a worktree of the same code, the
         tool's tests natively in debug, each on the group of the case it proves) were each caught, one by a hang:
         `ModelFiles`' two, the cache's model mark, the manifest's mesh names and its count of files, the named files'
         meshes, `checkMeshSources` and `checkZones`, `drawModels`' two, a `Mesh`'s model wanted and never asked for,
         the hang, the loader's lifted source of a prefab and of a placement, and `Mesh` requiring a `Material` again.
- **2026-12-23, the owner: question 43, (A), a document read with no GPU in `@kama/graphics`** (the ninety-ninth
  session, raised building c3's tool half; asked in full in the chat, the owner: "Add the GPU-free document read to
  kama-graphics, as recommended").
  1. **Question 43: how the build reads a model's mesh names.**
     - **What it meets:** `ModelReader` builds the model through `GLTFLoader.parse`, which reaches `@kama/graphics`' GPU
       types, so a tool linked to it needs `"webgpu": true` and wgpu-native's library to start.
     - **Decided:** `@kama/graphics` reads a file as a document alone, with no GPU, `GLTFDocument.read(bytes:,
       resolver:)`, which `parse` reads first, so the build refuses a file in the loader's words. The engine's content
       tier offers it beside `ModelReader`, and the tool reads each model's mesh names through it.
     - **Rejected:** (B) the tool linked to the GPU, which every machine building a game would then need wgpu-native
       for; (C) kyoten reading a `.glb`'s and a `.gltf`'s JSON for the names itself, a second glTF reader refusing in
       words of its own.
  2. **Built in `@kama/graphics`** (kama-graphics `f2fb5b7`, on `fc8f303`, the ninety-ninth session):
     - **What building it found:** kama reaches a dependency's files by what each imports, transitively, KR-437's rule
       ("an import of any name") holding file by file: a program reaching a file that imports any name of
       `@kama/gpu`'s, used or not, compiles that package's C and includes `<webgpu/webgpu.h>`, and a `friend` grant
       reaches its function's file too. A probe of two files, one importing `gpu::Device` and using none of it, fails so
       on 0.9.1126 and on 0.9.1232. So the read could be neither a method of the loader's nor a type in `gltf.kama`,
       which imports the scene's types.
     - **The read lives in two files that import no GPU type:** `src/loaders/gltf_document.kama`, the public
       `GLTFDocument`, `GLTFError`, `GLTFErrorKind` and `GLTFAsset`; and `src/loaders/gltf/file.kama`, internal,
       `readFile` and `GltfFile`, the JSON and the buffers with every bufferView and accessor held to what it points
       into, which `GLTFParser` now holds. glTF's materials moved from `gltf/meshes.kama` to `gltf/materials.kama`, so
       the meshes' rules import none.
     - **It reads no image.** An image the resolver cannot give is an issue of the file's, never a refusal, so the
       document stops after its buffers and their bounds, and `parse` reads the images after it. A build checking
       mesh names decodes no PNG.
     - **Held by** eight cases, and the corpus's 57 files read as documents alike with `load` (322 meshes, and its 5
       refusals in the loader's words). `examples/inspect` is built natively with no webgpu, debug and release: the
       C it compiles holds no GPU or window code, it is run on NegativeScaleTest and the Draco Box, and an unused GPU
       import in the document's file fails both legs. 1,688 cases are green natively in debug on 0.9.1126.
     - **Proved by mutation** (the 101st session, on a worktree of kama-graphics at `b8df3a7`, whose `readFile` reads
       in stages, on its pin 0.9.1126, the whole program natively in debug on WARP's goldens, each run's `ok` names
       read against the baseline's 1,729): 32, each caught. They cover the read kept or refused, the asset's three
       strings and its minVersion, the error's words, a `.glb`'s framing and its chunks, the JSON's words, the version
       and the extensions required, each buffer's rules and the resolver's percent-decoded uri, a camera's refusal, the
       bufferViews' and accessors' bounds at their ends, the mesh names and their order, and how the file is held. One,
       a `.glb`'s framing breaches dropped, was caught by a trap, a case of `tests/src/gltf_issues.kama:2431` indexing
       past the issues it was handed.
  3. **Built in kyoten, with c3** (the hundredth session, on kama-graphics `6c396ed`):
     - **The content tier's `meshNamesOf(bytes:)`** gives a model's mesh names from its bytes, through
       `GLTFDocument.read` with `NoFiles`, refusing in the loader's words. It lives in
       `engine/src/content/mesh_names.kama`, which imports no GPU type, so a program reaching it compiles no GPU code;
       the loader still reads a model whole through `ModelReader`.
     - **The tool reads each model's names through it,** and imports neither `ModelReader` nor `Model`. It is built
       with no `--webgpu`, as the gate builds it, which at c3 as first written failed for want of `webgpu/webgpu.h`.
     - **What building it found:** the document read holds a file's references and bounds, as `parse` reads first, but
       a rule only building the meshes finds, such as a skin's joints or a primitive's influences, is `parse`'s alone.
       So a file broken only so passes the build and is refused when the game loads it, with the loader's reason. The
       corpus's 57 files refuse alike under both reads (question 43's item 2), so none is broken only so.
     - **Held by** four engine cases, `meshNamesOf`'s: each name in the file's order, as the loader's reader names
       them; "" for a mesh the file names not, and a name two meshes give kept at each; a file glTF refuses, refused in
       the loader's words; and a `.gltf` whose buffers are other files, refused so until c5. The tool's `requires` (165
       cases) and `refusal` (224) groups are green on it natively in debug. Its two mutations, a read handing back no
       names and a file glTF refuses read as one of no meshes, were each caught (question 42's item 2).
- **2026-12-24, the owner: question 45, (A), each model carried in the render list as an event** (the hundredth
  session, raised laying out c4 from the code; asked in full in the chat, then again after a second read of the peers
  at the owner's word, "I would like to get a bit more info on how other peers do this and what is the production
  grade kama/kyoten solution", the owner: "Go with the event list as recommended, plus the four rows").
  1. **Question 45: how the platform gets a model's vertices, to draw a model's mesh (c4).**
     - **What it meets:** the platform sees the render list alone, and the GPU work reads only what was extracted, so
       drawing may later overlap the next steps (rendering.md § Decided, question 4, items 8 and 10). A model's
       vertices are in the world's `Assets<Model>`, which only the generated world holds, and since c3 a `DrawnMesh`
       names a model's slot and a mesh's place in it, which the platform draws as its one shared box.
     - **Decided:** the render list carries each model as an event, as Bevy's extract reads `AssetEvent`s: arrived,
       changed or left. A model's data is copied into the list once, when it arrives, and the world keeps its own,
       which physics reads in part 3 (a collider from a mesh, as Unity's mesh collider needs a readable mesh) and a
       game's code may. The platform builds a `@kama/graphics` geometry for each primitive from the copy, moving its
       arrays into the library's attributes, so no third copy is made, and lets it go when the model leaves. A whole
       list, which the platform asks for on its first frame and once its device is lost and made again
       (`engine/src/frame/render_frame.kama`), carries every model held, as it carries every drawn entity: the world's
       own copy is what lets it. c4 builds the arrival, the one event the store has: it is "unchanged while it runs"
       (`engine/src/frame/assets.kama`), so a change comes with hot reload (KYR-23) and a leaving with streaming
       (KYR-61).
     - **Four rows take it to the production end:** KYR-93, a model's arrays let go once uploaded, on `@kama/graphics`'
       GFX-23, so a model is held once on the CPU at steady state, the world's; KYR-94, a record's setting that moves a
       model's arrays to the platform rather than copying them, so none is held, its default decided with part 3;
       KYR-95, the bytes uploaded each frame limited, with the loader thread and streaming; and KYR-96, the copy
       replaced by a `Shared<immutable Model>` once kama's KR-329 (KY-18) lets an `immutable` type hold an array.
     - **The peers,** read at source in sparse clones, or in their official docs where so marked (2026-12-24):

       | Peer | How a mesh reaches the renderer | Its CPU copy once uploaded |
       |---|---|---|
       | Bevy 0.20.1 | `extract_render_asset` reads `AssetEvent` Added and Modified, clones the asset into the render world (`asset.clone()`), or moves it with `take_gpu_data` when its usage is `RENDER_WORLD` alone; `Removed` is ignored and `Unused`, its last handle dropped, removes it; `prepare_asset` takes the clone by value; `RenderAssetBytesPerFrame` limits the bytes a frame | the main world's kept by default, `MAIN_WORLD \| RENDER_WORLD`; `RENDER_WORLD` alone leaves only metadata ("removed from the cpu-side asset once it's been extracted and prepared") |
       | Godot 4.8 | `ArrayMesh::add_surface` hands the arrays to `RenderingServer::mesh_add_surface`; a call from another thread than the server's is queued | none: the resource keeps metadata, and reading its arrays reads the GPU's buffers back (`buffer_get_data`) |
       | Unreal 5.9 (docs) | "The rendering thread can never touch the memory of UPrimitiveComponent directly"; a scene proxy made on the game thread, render resources through `BeginInitResource`, which "enqueues a rendering command" | not read: "Allow CPU Access" is on Epic's API pages, which render in the browser and could not be fetched |
       | Unity 6000.7 (docs) | the importer uploads a mesh; `Mesh.UploadMeshData(markNoLongerReadable)` | dropped by default: with Read/Write off, its default, "Unity uploads the mesh data to GPU-addressable memory, and then removes it from CPU-addressable memory"; a Mesh Collider needs it on |
       | Filament 1.82 | `VertexBuffer::setBufferAt` takes a moved `BufferDescriptor`, which frees its memory through its callback once uploaded | gltfio's `releaseSourceData()` frees the loader's copy after `loadResources()` |
       | three.js r188 | a library on one thread with no world: the renderer reads the program's geometry itself, uploading it on first use | kept; `BufferAttribute.onUpload` frees it, "when attribute data are not needed anymore on the CPU side" |

       Read at: Bevy `crates/bevy_render/src/render_asset.rs:293-366`, `:76-77`, `:509`,
       `crates/bevy_asset/src/render_asset.rs:8-17`; Godot `scene/resources/mesh.cpp:1812-1842`,
       `servers/rendering/rendering_server_default.h:117-119`, `servers/rendering/renderer_rd/storage_rd/mesh_storage.cpp:670-681`;
       Unreal's "Threaded Rendering"; Unity's Model tab, `Mesh.UploadMeshData` and Mesh Collider pages; Filament
       `filament/include/filament/VertexBuffer.h:263-278`, `filament/backend/include/backend/BufferDescriptor.h:38-66`,
       `libs/gltfio/include/gltfio/FilamentAsset.h:236`; three.js `src/core/BufferAttribute.js:640-653`. No peer lets
       its renderer read the game's store across threads: each copies or moves a mesh's data across, as events.
     - **kama, measured on 0.9.1232:** a `Shared<Model>` held by the store and the list shares one model with no copy,
       and the list's handle still reads it after the store lets go. But a `Shared<T>` is `Sendable` only `when [T:
       Immutable]` (`lib/std/memory/shared.kama:56`), and a `type immutable resource Model` holding a
       `DynamicArray<float32>` is refused (KR-329, KY-18), so a shared model would tie the list to the world's thread,
       which item 10's overlap and c6's loader thread cannot take, and a write through the world's handle would move
       what the platform draws. One copy of 12 MB of vertices costs 1.38 ms in debug and 1.11 ms in release, best of
       nine, once on arrival. `@kama/graphics` already lets a texture's image go once uploaded (`keepsImageMut()`), and a
       geometry keeps its arrays.
     - **Rejected:** (B) the platform handed the world's `const ref Assets<Model>`, which breaks item 8, cannot be read
       from a render thread while the next steps write the store, and puts a store in the `Platform` contract that a
       game naming no model does not have; (C) the platform parsing the file again, which question 33 rejected and
       which a model made in code would have no file for.
  2. **Built, c4** (the hundredth session, on kama-graphics `6c396ed`): the platform draws a model's meshes.
     - **The frame tier.** `Model`, `ModelMesh`, `ModelPrimitive` and `ModelAttribute` are `Copyable`, a copy spelled
       (`copy model`) and deep, while a bare hand-off still moves; the platform takes a copy's arrays out of it
       (`takeMeshes`, `takePrimitives`, `takeAttributes`, `takeValues`, `takeIndices`), leaving it empty. `Assets<K>`
       lists each file held since it was last asked, once, in the order held (`takeArrived()`), a file read again
       listed again and one its kind refused not, and every file held by its slot (`slots()`). `RenderFrame` carries
       `ArrivedModel`s, a model's slot and its copy, cleared at `begin`: `addModel`, `modelCount`, `modelSlotAt`,
       `modelAt`, and `takeModel`, which leaves an empty model at its slot. So the `Platform` contract's `present` is
       handed the list by `ref`, and `Screen` and `Play` hand it so.
     - **The extract,** generated for a game whose records draw a model (`drawsModels`): each model held since the
       last list, or every one when the list is whole, copied into it, `into.addModel(slot:, model: copy …)`, after the
       zone size and before the entities.
     - **The platform's `Drawing`** takes each model out of the list first, then the meshes, the lights and the rest.
       - A primitive's arrays are moved into a `@kama/graphics` `BufferGeometry`'s attributes, `ofFloat32` each and
         `ofUint32` its indices, so no third copy is made. One geometry is built a primitive, shared by every entity
         drawing its mesh.
       - A model's mesh is drawn as one instance a primitive, each in the file's material, or in the entity's own
         `Material` over all of them (question 34). A primitive holding `COLOR_0` draws its colours, multiplying the
         file's material, in a material of its own, as three.js' loader clones one; the record's `Material` draws
         none.
       - Triangles, strips and fans are drawn as the triangle list the reader made of them; lines and points are not
         drawn yet, as `@kama/graphics` draws neither from a file.
       - A mesh whose model has not arrived draws nothing, and is drawn once it arrives; a model read again is drawn
         anew by every mesh drawing it, each entity's mesh made again; a whole list that carries a model no more lets
         it go, and its geometries with it.
       - A mesh whose source changes, a shape to a model or one mesh to another, is made again, as one whose model's
         `Material` is added or taken away.
     - **What building it found:**
       - `ModelReader` keeps a primitive's glTF mode, a strip or a fan, while its indices are already the triangle list
         `@kama/graphics` made of them (its `toTrianglesDrawMode`), so a reader taking the mode at its word reads them
         wrong. The platform draws them as the list. Whether `Model` should say `Triangles` for them is question 46,
         the owner's; part 3's colliders read the same indices.
       - `@kama/graphics`' glTF loader turns `vertexColors` on in the material a primitive with `COLOR_0` names, which
         every primitive naming that material shares (`src/loaders/gltf.kama:3283`), where three.js' clones it. The
         platform builds its own materials, so it is not hit. *(Corrected 2026-12-25: not a bug. It is the owner's
         decision of 2026-12-16, kept on 2026-12-25, rendering.md § Decided: a glTF material is one material, since
         there a geometry with no colour draws as with the flag off.)*
     - **Held by:**
       - the engine's 19 cases, `Assets`' four, `Model`'s copy two, `RenderFrame`'s three and `Drawing`'s ten, each red
         first, since none compiled without what it holds; 1,723 green natively in debug;
       - the tool's `meshed` fixture, given the engine's camera and sun and a background of its own, 5 new cases: its
         extract lists the copy, and its barrel is drawn from the file with no window, debug and release, 0.9 m across
         and 1.3 m tall, the metal body under its red rim, none of it the missing magenta. The extract's case and the
         two frames' were red first, the frames empty without the extract's lines;
       - fps's kit case, at rest natively, debug and release, and on the page: its crates' wood and its drums' red in
         sight, and no magenta. On c3's engine every piece was the missing magenta box. The frame readers read the
         missing magenta as the view's tone mapping draws it, about (201, 117, 202);
       - the tool's thirteen groups green on it natively in debug, and fps's page legs in Chrome for Testing, debug and
         release;
       - **its mutations** (the 101st session, on a worktree of `16f81d2`'s code, the engine's tests natively in
         debug): the engine's 22, each caught, `Assets`' arrivals four, `Model`'s copy four, `RenderFrame`'s models
         three, and `Drawing`'s eleven: the take, the drawing anew, the first arrival, lines and points, the entity's
         `Material` and the file's, the colours, the mesh named and the sweep; and the tool's five, each caught, on the
         same worktree with an fps worktree at `a386bca` inside it, the tool's tests natively in debug: `meshed`'s
         three, its model's mesh drawn as the missing magenta box, no model copied into the list and a whole list
         holding only the models arrived since the last, and fps's two, its kit drawn as the missing magenta box and in
         the default material.
     - **A fix, found by a review of its mutations** (the 101st session, `16f81d2`). `Drawing.redrawModels` made each
       mesh drawing a model again as named by the list in hand, so a whole list, which carries every model held, kept a
       mesh it named no more. A mesh made again now keeps the list that last named it. It was latent: a whole list
       reaches a `Drawing` holding meshes only after the zone size changes, and only an entity that left between the two
       lists was kept. Held by a case red first, 2 meshes kept on the code before: a whole list naming the crate and
       red, both drawing one model, then a whole list carrying the model and naming the crate alone, the crate kept in
       its two parts and red let go.
- **2026-12-24, the owner: question 46, (A), a model's primitive saying what its indices are** (the hundredth session,
  found as c4 was built; asked in full in the chat, then again at the owner's word, "is option A the production
  answer?", after three more reads, the owner: "I'll take your rec").
  1. **Question 46: what `Model` says of a strip or a fan whose indices are already a triangle list.**
     - **What it meets:** glTF writes a primitive's triangles as a list, three indices a triangle, a strip, each index
       after the second making a triangle with the two before it, or a fan, each making one with the first and the one
       before it. `@kama/graphics`' reader makes a strip and a fan the triangle list (`toTrianglesDrawMode`,
       `src/loaders/gltf.kama:3208-3209`), as three.js' does, and keeps the file's mode beside it,
       `GLTFPrimitive.mode()`, "the mode the file gave it". `ModelReader.topologyOf` copies that mode into `Model`, so a
       strip of `[0, 1, 2, 3]`, two triangles, is held as the list `[0, 1, 2, 3, 2, 1]` and called a strip, and a
       reader taking the topology at its word reads four triangles, each wrong. c4 draws them right only by not reading
       it; part 3's colliders would be the first to read it.
     - **Decided:** a primitive's topology says what its indices are. A strip or a fan is `Triangles`, and a line strip
       or a line loop, whose indices the reader leaves as the file wrote them, keeps its own. `ModelTopology` holds no
       `TriangleStrip` and no `TriangleFan`, so no `Model` can carry one: a strip made in code is made a list where it
       is made, as three.js' `toTrianglesDrawMode` does. The platform, physics and later navigation read one topology
       of triangles.
     - **Why:** every peer's mesh says what its indices are; three.js held strips and fans on a `Mesh` and dropped
       them in r112; indexed lists are what the GPU draws best; and everything after the reader takes lists. Read at
       source or in their own documents (2026-12-24):

       | Source | A strip | A fan | What the mesh says |
       |---|---|---|---|
       | three.js r188 | made a list | made a list | a list, the mode not kept (`examples/jsm/loaders/GLTFLoader.js:3919-3925`, `:3989-3991`); its migration guide, r111 to r112: "`Mesh.drawMode` and `Mesh.setDrawMode()` have been removed", and `WebGLRenderer` "does render meshes always with `THREE.TrianglesDrawMode` now" |
       | Unity 7000.0.0b2 (its C# reference source) | no strip | no fan | `MeshTopology` is `Triangles`, `Quads`, `Lines`, `LineStrip` and `Points` (`Runtime/Export/Graphics/GraphicsEnums.cs:258-265`), so its importers make lists |
       | Bevy 0.20.1 | kept a strip, its indices the file's | refused, unsupported | what its indices are (`crates/bevy_gltf/src/loader/gltf_ext/mesh.rs:20-30`) |
       | Godot 4.8 | kept a strip | called a list, its indices not made one, a TODO, so a fan draws wrong | what it draws, but for the fan (`modules/gltf/gltf_document.cpp:1486-1504`) |
       | meshoptimizer | | | "On most hardware, indexed triangle lists are the most efficient way to drive the GPU"; a strip holds about 50 to 60 % of a list's indices, at about 5 % worse vertex cache efficiency, and helps "on some older GPUs" or "on extremely memory constrained systems" (its `README.md`, "Triangle strip conversion") |
       | `@kama/gpu` | | | `PrimitiveTopology` is WebGPU's five, a strip and no fan (`src/gpu.kama:2881`) |
       | `@kama/jolt` | | | a mesh shape takes indexed triangles (`JPH_MeshShapeSettings_Create2`, `src/native/jolt.kama:261`) |

       No peer keeps the file's mode beside indices made a list. A strip costs native no shape it draws, only index
       memory on a file written as strips, which exporters rarely write.
     - **Rejected:** (B) the file's mode and its own indices kept, as Bevy and Godot keep a strip: kyoten would read
       the file's indices beside its own library, two readers of one file, every reader after it would take three
       layouts of triangles, and a fan would still be made a list for WebGPU; (C) `Triangles` with the file's mode in a
       field beside it: `GLTFPrimitive.mode()` already says what the file wrote, for a tool or a message to name, and no
       peer's runtime mesh holds it.
     - **What it changes, built next:** `topologyOf` (`engine/src/content/model_reader.kama:108-118`) says `Triangles`
       for a strip and a fan; `ModelTopology` loses its two; `Drawing`'s two arms of them go; `ModelReader`'s two cases
       holding the file's mode (`engine/tests/src/model_tests.kama:147`, `:230`) hold `Triangles`; and `Drawing`'s fan
       case (`engine/tests/src/draw_tests.kama:505-591`), which can no longer be written, gives way to `ModelReader`'s
       case of a fan read as the list, its triangles in the reader's order.
- **2026-12-25, built: question 46, a strip and a fan read as `Triangles`** (the entry above, "What it changes").
  - **`topologyOf`** says `Triangles` for glTF's modes 5 and 6, whose indices `@kama/graphics`' reader has made the
    triangle list, and keeps a line strip's and a line loop's own.
  - **`ModelTopology` is `Points`, `Lines`, `LineLoop`, `LineStrip` and `Triangles`,** so no `Model` carries a strip or
    a fan, and `Drawing.geometryOf` draws `Triangles` alone. The tool, its fixtures and the example games named
    neither.
  - **Tested:** the engine's cases went from 1,732 to 1,734, natively in debug:
    - **a GLB of a strip and a fan,** each two triangles on four vertices, their indices out of order (3, 1, 0, 2 and
      1, 3, 2, 0) so that a reader taking the file's indices is seen: each is `Triangles`, its indices the library's
      list in the order it writes them, the strip (3, 1, 0) then (2, 0, 1), its second triangle wound the other way,
      and the fan (1, 3, 2) then (1, 2, 0);
    - **the barrel's strip and the kinds' fan** hold `Triangles`, where they held the file's mode;
    - **`Drawing`'s fan case** can no longer be written and is gone, its lines and points case kept, and the kit's
      geometries are the crate's two.

    On the code before the change, the four cases of a strip or a fan failed. The order of the library's list was
    green with them, and its mutation, 16-bit indices read in reverse, failed the strip's case and the fan's among four
    (on a worktree of `16f81d2`'s code).
- **2026-12-25, the owner: question 47, (B), each map kyoten drops named, and a read that decodes no image** (the
  101st session, raised at the bump to kama-graphics `b8df3a7`, where the Linux box flagged the decode's cost for the
  owner; asked in full in the chat, the owner: "take your recs on 47, 48 and c5").
  1. **Question 47: what kyoten's reader does with a model's texture maps, and their decode.**
     - **What it meets:** `ModelReader` parses a model as `@kama/graphics` draws it, so the library decodes each PNG a
       base colour, metallic-roughness or emissive map names (kama-graphics `123ebe8`, `83ca53f` and `fc8f303`), and
       from `9e8d5e8` an occlusion map's. `materialOf` copies each material into kyoten's `Material`, which has no map,
       so each map is dropped. The library draws them, so its `notDrawn()` names none, and kyoten said nothing: the
       silent drop the owner's entry of 2026-12-14 rules out for the library. the-mallow-man's `grass_a.glb` holds a
       512 by 512 RGBA PNG base colour map, 309,196 B in the file and 1,048,576 B decoded, beside a JPEG
       metallic-roughness map, normal and occlusion maps, alpha MASK and `doubleSided`. kyoten passed on four notices,
       alpha, the metallic-roughness texture, normal and occlusion, and drew the grass in its flat colour. Read with
       and without that one PNG, best of 7:

       | Build | With the map | Without |
       |---|---|---|
       | native debug | 52,632 µs | 273 µs |
       | native release | 6,860 µs | 208 µs |
       | web debug | 121,931 µs | 526 µs |
       | web release | 6,646 µs | 103 µs |

       the-mallow-man's 75 GLBs hold 37 PNG base colour maps in 20 files, 41,156,608 B decoded and thrown away, and 96
       JPEG maps, not decoded yet.
     - **Decided:** kyoten's reader names each map it drops, a notice each, until step 14, textures, draws them; and
       `@kama/graphics`' loader gains a switch under which it decodes no image and still names the maps, which kyoten's
       reader sets until then. A server's read, or one for colliders alone, keeps it after, so it is the loader's
       feature, not kyoten's stopgap.
     - **Why:** two peers skip the decode by a switch, and the rest say what they drop (read at source, 2026-12-25):

       | Peer | A switch that skips images or materials | What it says of what it drops |
       |---|---|---|
       | Babylon.js | `skipMaterials`: no materials and no textures (`glTFFileLoader.pure.ts:271-274`, `glTFLoader.pure.ts:1196`) | |
       | Bevy 0.20.1 | `GltfLoaderSettings::load_materials`: no materials, but textures still decoded (`loader/mod.rs:678-679`) | warns of specific properties |
       | Godot | `HANDLE_BINARY_IMAGE_MODE_DISCARD_TEXTURES`: decodes, then drops (`gltf_document.cpp:2198-2204`, `:2422-2426`) | errors on an unsupported required extension |
       | glTFast | none | warns `ExtensionUnsupported` for a used extension it lacks (`GltfImport.cs:1625-1632`) |
       | three.js r188 | none | warns only of an unknown required extension |
       | Filament | none; with no `TextureProvider` it logs "Missing texture provider" and skips the decode | |
     - **Rejected:** (A) the notices alone, which keep the decode's cost, up to 122 ms a map in a debug web build,
       until step 14; (C) step 14 brought forward, ahead of c5, c6 and the FPS path, for a cost a switch removes.
     - **What it changes:**
       - **in kyoten, built next:** `ModelReader` names each map a material of the file's holds, once a material: its
         base colour map, its metallic-roughness map, its emissive map and its occlusion map, an unlit one's map and
         occlusion map alike, each at its JSON pointer in the library's words, "glTF: <pointer>, <what>, is read but not
         drawn yet", naming step 14 where the library names its FEATURES row;
       - **in `@kama/graphics`:** the switch is GFX-2's loader, the Linux box's claim, relayed there (FIRST-SLICE's
         Next). How its maps are named under it, the loader's own notices or a texture with no image, is GFX-2's to
         settle, and kyoten's reader sets it at the bump that takes it.
- **2026-12-25, the owner: question 48, (A), a material's side: front, back or both** (the 101st session, found
  measuring question 47; asked in full in the chat, the owner: "take your recs on 47, 48 and c5").
  1. **Question 48: a model's double side.**
     - **What it meets:** glTF's `doubleSided` is drawn by `@kama/graphics`, its loader setting the material's `side`
       to `Double`, and by each of six peers. kyoten's `Material` has no side, so `materialOf` dropped it with no word,
       and each face was drawn from its front alone, so a sheet one face thick, a leaf or a blade of grass, shows one
       side. the-mallow-man holds 56 double-sided materials.
     - **Decided:** `Material` gains `side`, `Front` by default, `Back` or `Double`, the library's `Side` and three.js'
       `side`. A record writes `"Material": { "side": "Double" }`, `ModelReader` reads glTF's `doubleSided` as
       `Double`, and the platform draws it, as unlit was.
     - **Why:** every peer draws `doubleSided` (read at source, 2026-12-25), and three-way is what the engines offer:
       Unity's `Cull Back`, `Front` and `Off`, Godot's `cull_mode` back, front and disabled.

       | Peer | How it draws glTF's `doubleSided` |
       |---|---|
       | three.js r188 | `materialParams.side = DoubleSide` (`GLTFLoader.js:3745-3747`) |
       | Bevy 0.20.1 | `double_sided`, and `cull_mode: None` (`loader/mod.rs:1444-1446`) |
       | Godot | `set_cull_mode(CULL_DISABLED)` (`gltf_document.cpp:3207-3211`) |
       | Babylon.js | `backFaceCulling = false`, `twoSidedLighting = true` (`glTFLoader.pure.ts:2513-2516`) |
       | Filament | `.doubleSided` in its material key (`AssetLoader.cpp:1647`) |
       | glTFast | `_CullMode` set to 0 (`BuiltInMaterialGenerator.cs:133-136`) |
     - **Rejected:** (B) a `doubleSided` bool, glTF's and Bevy's name, which cannot say back faces alone, as a sky
       dome's inside or an outline's hull is drawn; (C) a notice now and the side on a later row, a drop where drawing
       it costs one field.
     - **What it changes, built next:** `kyoten::frame::Side`, `Front`, `Back` and `Double`, and `Material.side`;
       `ModelReader` copying the library material's `side()`; the platform setting it on the material it makes, and
       `sameMaterialAs` comparing it; each case red first: the record, the reader on a double-sided GLB, the drawing,
       and `Material`'s size.
- **2026-12-25, the owner: question 49, (A), the files a glTF document names, built here in `@kama/graphics`** (the
  101st session, raised laying out c5; asked in full in the chat as c5's question, the owner: "take your recs on 47,
  48 and c5").
  1. **Question 49: who builds the list of a model's files in `@kama/graphics`.**
     - **What it meets:** c5, question 37's built half, lists each file a `.gltf` names, its buffers and its images, in
       the model's manifest entry, each hashed, and hands them to its reader. `GLTFDocument.read` asks its resolver for
       buffers alone and reads no image, and its API is `asset()` and `meshNames()`, so the build has no list of a
       model's files. The document read is this box's (`f2fb5b7`); GFX-2's loader, with its textures and images, is the
       Linux box's claim.
     - **Decided:** this box builds `GLTFDocument.files()` in `@kama/graphics`: each buffer's and each image's uri, as
       the file writes it and as resolved beside the model, leaving out a data URI, an image held in a buffer view and
       a GLB's own binary chunk, in the two files with no GPU it wrote, `gltf_document.kama` and `gltf/file.kama`. It is
       claimed as GFX-24 before the work starts.
     - **Why:** the document read is the GPU-free half the build reads a model through (question 43), so the list of
       a model's files is its, and it needs none of the texture code GFX-2's second part brings.
     - **Rejected:** (B) the Linux box building it under GFX-2, c5 waiting for its textures part.
     - **What it changes:** GFX-24 in kama-graphics' ROADMAP, claimed and pushed once its run on `c33355c` has ended,
       since a push cancels the run before it; then `files()`, red first, on kama-graphics' own pin; then kyoten's c5
       at the bump that takes it.
- **2026-12-25, built: question 48, a material's side** (the entry above, "What it changes"; `490bb52`).
  - **`kyoten::frame::Side`** is `Front`, `Back` and `Double`, read and written by its case name as `ToneMapping` is,
    and `Material.side` is `Front` by default, so `"Material": { "side": "Double" }` draws both faces of its mesh.
    `Material` is 44 B where it was 40.
  - **`ModelReader`** copies the library material's `side()`, lit or unlit, so glTF's `doubleSided` reads as `Double`.
  - **The platform** sets it on the library material it makes, `MeshStandardMaterial` or `MeshBasicMaterial`, and
    `sameMaterialAs` compares it, so two materials differing in their side alone are two entries.
  - **Tested:** the engine's cases went from 1,735 to 1,742, natively in debug on 0.9.1232 against kama-graphics
    `c33355c`:
    - **the record:** a `Material` draws its front faces alone by default, and a record naming `Double` or `Back`
      draws those, its other fields keeping their defaults; and `Material`'s size;
    - **the reader:** the sign's two materials, marked `doubleSided`, read as `Double`, lit and unlit alike, and the
      crate's, not marked, as `Front`;
    - **the drawing:** each side drawn as the library's, an unlit material's too, and two materials differing in
      their side alone kept as two.

    On the code before, the size case alone failed (Material 40). On a stub whose side no record read and nothing read
    or drew, 5 failed: the record, the reader's `Double` and the three drawing cases. Its 11 mutations were each
    caught, on a worktree of the change: both faces drawn by default; `sideOf` reading `Front` as `Double` and `Double`
    as `Front`; the side not copied by `standardOf` or by `unlitOf`; `sameMaterialAs` not comparing it; `madeFor` not
    setting it on a lit or on an unlit material; `librarySide` drawing `Back` or `Double` as `Front`; and the side read
    by no record.
- **2026-12-25, built: question 47's kyoten half, each map kyoten drops named** (the entry above, "What it changes";
  `078eac9`).
  - **`ModelReader`** walks `GLTF.materials()` after the library's own lines and names, once a material, a lit one's
    base colour, metallic-roughness, emissive and occlusion maps, and an unlit one's map and occlusion map, each at
    its texture info's pointer in the library's words: "glTF: /materials/0/pbrMetallicRoughness/baseColorTexture,
    a base colour map, is read but not drawn yet (kyoten: KYR-10's textures)". A metallic and a roughness map are
    one texture in glTF, so they are named once. A map the library does not draw, a JPEG's until it does, the library
    names itself, and the reader passes its line on with the rest.
  - **Tested:** the engine's cases went from 1,742 to 1,746, natively in debug, on a GLB of three materials over a 1
    by 1 PNG in a buffer view: a lit one holding all four maps, an unlit one holding its map, and one holding none.
    The file is read; each of the lit one's four maps is named; the unlit one's map is; and nothing else is, the
    plain material naming nothing. On the code before, the library read it with no notice at all, so the three cases
    of what is named failed, and the file's read was green. Its 8 mutations were each caught: each of the four
    lit maps, and the unlit map, not named; no map named at all; every map named at the first material's pointer;
    and a map named in other words. An unlit material's occlusion map is shown equivalent and dropped: the library
    never sets one from a file, its `Basic` arm setting the colour map alone (kama-graphics `c33355c`,
    `src/loaders/gltf.kama:3015-3018`), so no case can reach it.
  - **What follows:** GFX-2's switch, under which the loader decodes no image, is the Linux box's (FIRST-SLICE's
    Next); the reader sets it at the bump that takes it.
- **2026-12-25, built: question 49, the files a glTF document names** (the entry above, "What it changes";
  kama-graphics GFX-24, `bd164cd`).
  - **`GLTFDocument.files()`** lists each file a model names as `parse` asks its `Resolver` for it, each buffer's and
    then each image's, its percent-escapes decoded, each once where it is first named, as the model writes it,
    relative to the model. A data URI, an image held in a buffer view and a GLB's BIN chunk name none, nor does an image
    `parse` never reads from a file: one whose uri does not parse or decode, or one that keeps an extension
    glTF-Validator keeps. An image the resolver cannot give is listed, since `parse` asks for it. The document read
    still reads no image, so a missing image is the build's to refuse.
  - **One list, so the two cannot part:** what tells a file's uri from a data URI, and which extensions glTF-Validator
    keeps, move from the loader's half with a GPU into the document's GPU-free read, `src/loaders/gltf/file.kama`, two
    new beside them, `uriKindOf` and `schemeColon`; `fileUriOf` names the uri of an image `parse` reads from a file, and
    the loader reads one through it alone. The document read lists each path it hands its resolver for a buffer, then
    each image's that `fileUriOf` names.
  - **Tested:** kama-graphics' tests went from 1,803 cases to 1,807, natively in debug on its pin, 0.9.1232, each new
    case holding `files()` to what a `parse` of the same file asked its resolver for: two buffers and two images, one
    percent-encoded and one the resolver cannot give; a path named twice, listed once; a BIN chunk, data URIs and an
    image in a buffer view naming none; and the images `parse` never reads from a file. The corpus case holds each of
    its 58 files the same way, 47 files named. On a stub listing nothing the three cases naming a file and the corpus
    case failed. Its 20 mutations were each caught. `examples/inspect` builds debug and release with no WebGPU, and the
    library's cube's web code is 226,474 B, as its record holds, since it imports no loader.
  - **What follows:** kyoten's c5 at the bump that takes it (FIRST-SLICE's Next).
- **2026-12-26, built: question 47's switch, in `@kama/graphics`** (question 47's entry above, (B); kama-graphics
  `90cba3f`). `GLTFLoader.loadTextures()` is true by default. Off, no image is decoded and no material holds a map,
  and `notDrawn()` names each map the library would have drawn, its `reason()` `NotLoaded` (the owner, 2026-12-26:
  "No map, loader names it (Recommended)"). The decision, the peers read at source and the build are rendering.md's
  (§ Decided, 2026-12-26, both entries).
  - **What follows:** kyoten's reader sets it at the bump that takes it, and `mapsDropped` goes, its cases expecting
    the library's lines (FIRST-SLICE's Next).
- **2026-12-26, built: c5a, a `.gltf`'s other files at build** (question 37's entry above, item 5, and question 49's;
  `26cb913`).
  - **Every file read as `Model` is read at generate for its files,** a `Mesh`'s model and an `Asset<Model>` field's
    alike, where before only a `Mesh`'s was. `kyoten::content`'s `modelReadOf` reads it with `GLTFDocument.read`
    through `StackFiles`, a `Resolver` over the stack's content folders, each uri resolved beside the model by
    `@kama/graphics`' `resolveBeside` and found through the folders highest first, as every path is (item 1 below),
    then finds each file `GLTFDocument.files()` names the same way. It lives in the engine's content tier, since the
    tool's manifest names `kyoten` alone and cannot implement `@kama/graphics`' `Resolver`, and the tool alone imports
    it, so no game links it.
  - **Each file a model names is an entry of its own,** hashed, in the manifest of the source holding it, and the
    model's entry lists them, each name as the model writes it to its path in the stack (`ManifestEntry.files`; the
    manifest's format from 2 to 3).
  - **Refused at build, naming the model and the file as it writes it,** in place of the loader's words: a file no
    content folder holds; one spelled otherwise than the model writes it; a path a content folder leaves out; and a uri
    naming a URL, whose content is not held, so it cannot be hashed or checked (item 2).
  - **The hash cache** keeps each model's files with its mesh names, its format from 2 to 3, and a model is read again
    when it, or a file it names, changes or moves.
  - **Tested,** natively in debug: the engine's cases went from 1,746 to 1,759, and on a stub, the format at 2, `files`
    skipped, the resolver refusing every file and no file listed, 15 failed. The tool's `requires:filed` (46 cases), its
    manifests at format 3; `requires:modeled` (34), a `.gltf` with its `.bin` and a PNG, listed, hashed and cached, read
    again when its buffer is cut short and when its image is gone; and `refusal:misfiled` (48), `split.gltf` passing, a
    missing `.bin`, one spelled otherwise, a URL and a missing image refused, a `Mesh`'s, an `Asset<Model>` field's and
    a placement's, its refusals from 35 to 40. On the stub filed had 11 red, modeled 25 and misfiled 4.
  - **Its mutations** (the 104th session, on worktrees). The engine's 15 were each caught, three once cases were added
    (`f06acd7`): a uri naming the content folder itself, a buffer's file two buffers name listed once where a later
    one stops the read, and why a model is not read, in the loader's words for a file it was not handed. The tool's
    20: 14 were caught as the cases stood, and 3 once cases were added to `modeled` (`a278fc3` and `3dba392`): a
    cached model is not read again, one only an `Asset<Model>` field names is cached as a model, and a folder spelled
    otherwise since is refused though no file's stamp changed. 2 showed a check dead, that a kept model's mesh names
    and files are as they were, which its bytes alone decide, so it is gone with its two functions. The one left, a
    file no folder holds looked for in the lowest folder, changes nothing, since that folder does not hold it.
  - **Settled with it, for the owner to object to** (the 102nd session's layout, at the bump to `bd164cd`):
    1. **A model's file is found through the stack by its path, highest first, as every path is,** so a content layer
       holding `models/kit.bin` replaces the lower layer's for each model naming it: the table holds one slot a path.
       Bevy 0.17 reads a buffer beside its model in the model's asset source
       (`load_context.path().parent().unwrap().join(uri)`, `crates/bevy_gltf/src/loader/mod.rs:1743-1744`; a relative
       `AssetPath::resolve` keeps the base's source, `crates/bevy_asset/src/path.rs:369-379`), where a source is a
       namespace of its own; kyoten's layers are one namespace merged by path, so beside the model is the stack's path.
    2. **A model naming a URL is refused at build:** its content is not held, so it cannot be hashed or checked.
    3. **The files are gathered on the main thread in the world's `arrived`,** as reads are now; c6 moves the gathering
       with the read.
- **2026-12-26, built: c5b, a model read with the files it names** (question 37's entry above, item 5; `31ce85a`).
  - **`AssetReader.read` is handed `FilesNamed`,** the frame tier's: each file the read file names, by the name it
    writes, its bytes read-only, and `none()` for a file naming none. Every reader takes it, `ModelReader` and a game's
    own alike; `ReadFromBytes` is unchanged, a game's own kind naming other files being a later row.
  - **`ModelReader` parses through `HandedFiles`,** a `Resolver` over them, copying each file's bytes out as
    `Resolver.read` hands them back, owned. A name not held answers `NotFound`, so the library's own refusal names it:
    "glTF, at /buffers/0/uri: the resolver could not read 'kit.bin': not found".
  - **The asset table** gives the files the model at a slot names, each name to its slot (`AssetTable.filesAt`). A
    path a model names that no manifest lists, which only a manifest older than its model can hold, is refused at load,
    naming `kyoten generate` (`unlisted`), before any file is asked.
  - **The generated world wants a model's files with it:** each is asked once, and needed by the model's trees, so
    `Loading` counts it, and a refused one fails them in the words every refusal shares. The world tells its
    `FileGathering` (`kyoten::frame`) what each model names as it is first wanted, keeps each file a waiting model names
    and the model's own bytes until each is in, in whichever order they come, then reads the model with them: a file
    two models name is fetched once, copied into each read but the last, which takes it. A file refused leaves each
    model naming it unread, and drops what only those named. This is item 3 of c5a's entry, the gathering in the
    world's `arrived`, kept.
  - **The world tags each line with the file it is about** (`World.arrived`'s notices and refusals, each a `ReadSaid`):
    a model whose last file arrives is read on that file's arrival, so the platform's loop keeps each file's path as it
    arrives and says each line, and refuses each, by the path of its own file. `filed`'s own harness, which calls
    `arrived` itself, takes the new hand-off.
  - **Tested,** natively in debug: the engine's cases went from 1,759 to 1,781: the gathering's, the table's, the
    reader handed a `.bin` and refused without it, a name percent-decoded, and the loop naming a late read by its own
    file. On a stub, the table giving no file, every handed file `NotFound`, nothing ever ready and every line said
    under one file's name, 13 failed. The tool's `requires:modeled` (42 cases): the `.gltf` read before the first step
    and its mesh made, its base colour map named under its own path, a `.bin` whose hash differs refused at load with
    the model never drawn, and a manifest that no longer lists it refused, naming `kyoten generate`; on a stub asking
    for no model's files and checking no list, 16 failed. `requires:filed` (46) holds the new hand-off, and the tool's
    thirteen groups ran 867 cases, none failed.
  - **Its mutations** (the 104th session, on worktrees). The asset table's 6 and the reader's resolver's were each
    caught. `FileGathering`'s 15 ran on c6's code, which keeps it (the entry on c6 below): 12 were caught as it stood,
    2 once cases were added (`a278fc3`), a file in before any model names it and one it was never told names others,
    and one showed the last line of its `refused` dead, each file naming the refused one having let go of it by then,
    so the line is gone. The generated world's 3, a wanted model's files not asked for or not among what its tree
    needs, and the loader's check of a manifest older than its model were each caught, the first three by a run that
    waits for good. Those on the loop's naming and on the world's gathering, both of which c6 replaced, are c6's.
  - **What follows:** c5c, the fixtures drawn, its page leg question 50 (FIRST-SLICE's Next), then c6, the loader
    thread.
- **2026-12-26, the owner: question 50, (A), meshed drawn on the page** (the 103rd session, raised laying out c5c;
  asked in full in the chat, the owner: "go with browser:meshed").
  1. **Question 50: whether c5c gets a page leg.**
     - **What it meets:** on the page each file the world asks for is fetched on its own and handed to the world as it
       finishes, in whatever order, so c5b's gathering runs there as natively, and the engine's gathering cases run on
       wasm. No case loaded a model naming other files on the page and drew it: spin's and bare's frames draw no
       model, none of `filed`'s fetched files is a model, and fps's kit, drawn on the page, is one `.glb`, in an
       example's own repository.
     - **Decided:** `browser:meshed`, `meshed`'s two models, the `.glb`'s barrel and the `.gltf`'s crate, drawn on the
       page in each browser the gate names, debug and release, each frame held as the native one is, by the barrel's
       silhouette and the crate's wood, at the page's scale.
     - **Why:** the page is where a `.gltf`'s files arrive apart and in any order, and kyoten's own fixtures drew no
       model there.
     - **Peers read at source:** three.js screenshots every example in headless Chrome by Puppeteer, each compared with
       a stored image (`test/e2e/puppeteer.js`), its glTF example preferring the `.glb`; Bevy runs its examples
       natively for screenshots and type-checks its wasm alone (`example-run.yml`, `ci.yml`); Godot builds its web
       templates and runs nothing in a browser (`web_builds.yml`).
     - **Rejected:** (B) `filed` gaining the `.gltf`, its page legs holding the read by a line, drawing on the page
       left to fps; (C) no page leg, the page held by `filed`'s fetching and the engine's wasm cases.
     - **What it costs:** two web builds and their page runs a browser, on each job running the browser group:
       Windows' part 3, Linux's part 2 and macOS's part 1, whose gate step took 253 minutes on `9fa0d15`, the limit
       330.
- **2026-12-26, built: c5c, the fixtures drawn** (question 37's entry above, item 5, and question 50's; `d08b698` and
  `69d5787`).
  - **Natively** (`d08b698`): `meshed` places a crate from `models/split.gltf`, which names its buffer and an image,
    each another file, under its `.glb`'s barrel, so kyoten's own fixture draws both forms of a model, and the platform
    two models. `requires:meshed` (12 cases): the 4 files named and hashed, the crate's entity appearing, and each
    frame, debug and release, holding the crate's wood, 367 basis points of the frame here, held at 100; 4 failed on
    the fixture before. The barrel's red rim reads 95 pixels by `Tint`'s rule, too near its edge to hold on other GPUs,
    so the barrel is held by its silhouette alone.
  - **On the page** (`69d5787`): `browser:meshed`, `meshed` run by `kyoten run --target WASM`, which serves the
    game's files at its own asset host, the page fetching the `.glb`, the `.gltf`, its buffer and its image each on
    its own. Each leg holds the run ending 0, each model's entity appearing, the frame printed once and written, the
    frame the window's size in the page's pixels, and the frame as natively, by one check shared with the native
    legs. The gate fails a run holding fewer than two frames for each browser named, as it does spin's and bare's.
  - **Tested:** `browser:meshed`, 43 cases in Edge, Firefox and Chrome for Testing, debug and release, none failed, in
    27 minutes here, about 9 a browser, each leg building its page. The crate's wood is 365 basis points of each
    Chromium frame, drawn at a device scale of 1.5, and 367 of Firefox's, as natively. It passed on its first run, so
    mutations prove it (the 104th session, on c6's code). The reader finding none of the files it is handed fails
    `requires:meshed` natively, and `browser:meshed` in Edge, Firefox and Chrome for Testing, debug and release: the
    `.gltf` is refused and no frame is written.
  - **What follows:** c6, the loader thread (FIRST-SLICE's Next).
- **2026-12-26, the owner: question 51, (D), a file read on the loader thread lands itself** (the 104th session, raised
  laying out c6; asked in full in the chat, first with (A) recommended, then, at the owner's "give me your best
  production rec on the open design question", with (D); the owner: "yes, record it and build c6 once the bump is
  committed").
  1. **Question 51: how a value read on the loader thread reaches the world.**
     - **What it meets:** question 36 moves a model's read onto the loader thread, so its plain `Model` crosses to the
       main thread and not its bytes. The thread is the platform's, and the platform knows bytes alone (`FileReader`,
       `FileAsk`, `FileArrival`): a kind a game reads by its own `AssetReader` is known to its generated world only. So
       something carries "read this file as these kinds, and land each in its store" across the thread, typed.
     - **The case:** `meshed` places `models/split.gltf`, which names `split.bin` and `look.png`. Natively the thread
       reads the three, checks each, and reads them into one `Model`, and the main thread takes that `Model` into its
       store at the file's slot.
     - **Decided: (D), the value comes back in the platform's own arrivals and lands itself.**
       - The generated world hands the platform its reads once, beside the sources' readers: a frame-tier contract the
         tool generates a game's half of, holding each kind's reader.
       - Each ask names the kinds that want its file, and the platform runs the read wherever it reads files.
       - What comes back, in the arrivals' order and in place of the bytes, is a box of a frame-tier contract, its kind
         hidden. The loop calls its `land()` on the main thread, and the box, which was made knowing its kind, puts its
         value in that kind's inbox, which the world empties into its store. Nothing is narrowed or cast.
     - **Why:** one stream of arrivals, so their order, their waiting and closing stay as question 22 built them; the
       same code natively and on the web; and no platform, a console's private package among them, names a game's type.
     - **Probed on the pin** (0.9.1232, `.scratch/s104/c6/`), two kinds, the reads handed once: natively on a spawned
       isolate, 100 of 200 files landed and the program closed at once with the thread waiting on arrivals two deep;
       and on one thread, natively and on wasm under node, 1,000 files read before any landed, each then landed.
     - **Peers read at source:**

       | Peer | Where the read runs | How the typed value reaches its store |
       |---|---|---|
       | Bevy 0.20.1 | its `IoTaskPool` | sent back as `ErasedLoadedAsset { value: Box<dyn AssetContainer> }`, whose `insert`, run on the main thread, puts it in its own `Assets<A>` (`crates/bevy_asset/src/loader.rs`, `server/info.rs:474`): (D)'s shape, its store found in the `World` by type, where kyoten's box is made with the way to its inbox |
       | Godot 4.5 | its `WorkerThreadPool` | kept as the base `Ref<Resource>`, taken by `load_threaded_get` and cast by the caller (`core/io/resource_loader.cpp:655`, `:726`) |
       | glTFast 5.1.0 | Unity's jobs | its typed `NativeArray` made on the main thread as the jobs are scheduled, filled by them, then applied to the mesh (`Runtime/Scripts/VertexBufferConfig.cs:66`, `:377`) |
     - **Rejected:** (A) each value on a typed channel of the world's own, a second stream beside the arrivals. It
       hangs in two places, each reproduced: at close, since the loop drops the platform before the world, so a thread
       waiting for room in the world's channel is joined forever; and on one thread, a page reading more files in a
       frame than the channel holds waiting on itself. (B) a value narrowed back to its kind by a cast, as Godot's:
       kama narrows a boxed `Error` alone (KY-14, kama's KR-314). (C) the platform generic over each game's kinds, which
       compiles, and puts a game's type in every platform's signatures.
     - **What it costs:** closing waits for the one read in progress, which cannot be stopped part way, 58 to 63 ms in
       release and 430 to 490 ms in debug for question 36's 23.6 MB model, where a file's hashing stops between pieces;
       files still queued are dropped as now. A large model's read holds the files asked for behind it, there being one
       loader thread (question 22); more threads would each need readers of their own, and nothing here prevents them.
  2. **Settled with it, the owner not objecting:**
     - the reads are handed once, as a source's reader is, not a job an ask, a kind having one reader;
     - the gathering moves with the reads, one `FileGathering` in the frame tier, natively on the thread and on the web
       on the page: a file that names others waits for each, one named by several is asked for once while any not yet
       read names it, and a file refused leaves each naming it unread, in the words of now;
     - a game's own `AssetReader`, and a kind that reads itself, run on the thread natively, so they reach their
       arguments alone, as `Sendable` holds them to.
  - **What follows:** c6, built after the bump to kama-graphics `90cba3f` (FIRST-SLICE's Next).
- **2026-12-26, built: question 47's switch, in kyoten** (question 47's entry above, (B), and the switch's; the bump
  to kama-graphics `90cba3f`; `7307f78`).
  - **`ModelReader`** turns the library's `GLTFLoader.loadTextures()` off, so no image is decoded and no material
    holds a map, and says each line of `notDrawn()`. A map the library would have drawn, its `reason()` `NotLoaded`,
    is said at its pointer in the library's `what()`, with kyoten's row where the library names its switch, which no
    game reaches: "glTF: /materials/0/pbrMetallicRoughness/baseColorTexture, a material's base color texture, is read
    but not drawn yet (kyoten: KYR-10's textures)". Anything else, `NotYet`, is said in the library's own words.
    `mapsDropped` and `droppedMap` go, the library naming each map, as question 47's decision left to the bump.
  - **Tested:** the engine's cases went from 1,781 to 1,784, natively in debug. `mapCases`' four lines are the
    library's words. A new case reads the same GLB with its PNG's compressed data zeroed: it is read, nothing says the
    PNG does not decode, and its maps are named as any other's. On the reader before, with the switch on, the four
    changed and new cases failed: the library decoded the PNG, said "its PNG does not decode: chunk CRC in IDAT at
    byte 54 (glTF-Validator: IMAGE_DATA_INVALID, Error)", and named the maps in kyoten's old words. The tool's
    `requires:modeled` case on `split.gltf`'s map expects the library's words, 42 cases, and failed on the reader
    before. Its 9 mutations were each caught, one once the case on what the library does not draw compared its line
    whole (`a278fc3`): that line, reworded as kyoten's, had passed.
  - **The smoke:** `kama check` on the engine, physics_jolt and both tests programs, the tool's thirteen groups, 870
    cases, none failed, `kyoten check` on the engine and fps, and `kama check` on vr, natively in debug.
  - **Web code:** measured at the base, which measures each record to the byte, and at the bump: the hello cube's is
    unchanged at 409,208 B, and fps's goes from 951,502 B to 953,161 B, 1,658 B more in the wasm and 1 B in the JS.
    fps's record is written with c6's, the entry below.
- **2026-12-26, built: question 51's (D), c6, a file read where its bytes are, natively on the loader thread**
  (question 51's entry above; `7992de1` and its follow-up `a278fc3`).
  - **What crosses.** An ask carries the kinds that want its file, each by its number among the world's stores, and
    the files it names (`FileAsk`, from a `FileWant` and `AssetTable.askFor`). The loader's answer is the bytes, as
    before, now `FileAnswer`. What the platform hands the loop, `FileArrival`, is the file's reads, one `FileRead` a
    kind, none for a file only a model names. `World.arrived` lands each and takes each kind's from its inbox into its
    store (`holdLanded`), so neither the platform nor the loop names a kind, and nothing is narrowed. The decision had
    the loop call `land()`; the world does, so nothing can hand it a file not yet landed.
  - **What reads.** The generated world hands the platform its reads once (`world.reads()`): a `FileReading` over a
    generated `GameReads`, which holds one `KindReads<K>` a kind, its `AssetReader`, or `ReadsItself` where the kind
    reads itself, and the way back to its inbox. `FileReading` reads each answer as the kinds its ask named, and
    gathers a model with the files it names, natively on the loader thread and on the web on the page between frames,
    the same code on both. The world gathers nothing, and holds no reader.
  - **The platform holds a contract,** `AnswerReader`, which `FileReading` implements, and not `FileReading` itself: a
    game that names no file hands none over and links none of the reading, 14,926 B of the hello cube's web code when
    the platform named the type.
  - **The names.** A model gathered arrives under its own slot and name, so the loop keeps no list of the names files
    arrived by, and `ReadSaid` is gone: what a world says of a file is a line, said with that arrival's name.
  - **Settled as built, for the owner to object to:**
    - `AssetKind` requires `Sendable`, so a game's own kind declares it, and kama refuses at its line one that is not;
    - a file that names one refused is dropped unsaid whether it came before the refusal or after, where one that came
      after was read without the file until now, and refused a second time;
    - an ask before `readThrough` is refused natively too, in the web's words;
    - `Assets.hold` takes the file a kind read, a refusal being said where it lands.
  - **Tested:** natively in debug, the engine's cases went from 1,787 to 1,819. `file_reading_tests.kama` holds
    `FileReading`, `FileWants`, `KindReads` and `holdLanded`: each kind a file is read as, and in what order; a file
    waiting for those it names, one kept for the file that names it, one handed to each of two; a refusal said once,
    what named the file left unread, and read again once both are asked for again. `loader_tests.kama` holds the
    thread: a kind's reader runs on it while the frames go on, and the loader dropped with more read than its channel
    holds, and none taken, ends its thread, where the typed channel of question 51's (A) hung. `engine/tests` checks
    for the web. The tool's thirteen groups pass, 873 cases, none failed, and `browser:meshed`'s 45, debug and release
    in Edge, Firefox and Chrome for Testing. `kyoten check` passes on the engine and fps, and `kama check` on vr.
  - **Its mutations:** 40, on worktrees. 35 on the loading cases (`FileWants`, `FileReading`, `KindReads`,
    `holdLanded`, the loader and the page's), 34 caught, one of them once a case was added: a file refused, then read
    on another ask, brought back the model that had named it. The one left, a refused model's own files never dropped,
    changes only how long their bytes are kept, so no case can see it. 5 on the generated world, each caught, one once
    a case was added, since no game's own kind refused a file at load: `modeled` now empties a tag, whose reader
    refuses it, and holds that the reader's words are said and that no tree is made without its file.
  - **Web code:** the hello cube, which names no file, goes from 409,208 B to 409,456 B, 287 B more in its wasm and 39
    B less in its JS, and fps, whose world holds models, from 953,161 B to 960,679 B, 7,550 B more in its wasm and 32
    B less in its JS, measured with the follow-up. With `FileReading` named by the platform they had been 424,382 B
    and 961,332 B. Each record is written with its reason, fps's with the bump's.
  - **What follows:** KYR-10's part 3, colliders from meshes (FIRST-SLICE's Next).
- **2026-12-27, the owner: question 52, (A), a model's data dropped from the game's memory once it is used** (KYR-94; the
  105th session, asked in full in the chat with the peers' table, then again when they asked whether it was the
  production answer and better than the peers: "yes drop models after use").
  - **What it meets:** the world keeps each model's vertices and triangles after the platform has uploaded its copy
    (question 45), and since KYR-10's part 3 three things read them: a physics shape's making, once a mesh collided with;
    a game's own code asking for the models, `const ref Assets<Model>`; and a whole render list, after a lost device.
  - **Decided:** kyoten drops a model's arrays once they are uploaded and every shape its records make of them is made,
    and keeps its names, its meshes' places among them. It keeps the arrays only where a processor or a hook of the
    game's own reads the models, which the build knows from each one's parameters. Nothing is written in a record. The
    build says which models it keeps and what reads them. A file needed again, for a mod's collider or a lost device, is
    read again, its entity waiting as at an arrival. A model only a collider names is never sent to the platform.
  - **What it costs:** the scenery is a moment late after a lost device, and a game whose own code reads models keeps all
    of them.
  - **The peers,** read at their docs or source: dropped once uploaded in Unity 6 (its "Read/Write" import setting off,
    its default), Godot 4 (its arrays read back from the GPU) and Filament (freed by the upload's callback); kept in
    Bevy (`RenderAssetUsages` says otherwise an asset), Babylon.js (`clearCachedData()`), PlayCanvas and three.js
    (`onUpload`). Unreal's page could not be read. Dropping is the norm of the engines that ship large levels. None
    read works out the exceptions from the game's code, so that half has no precedent; its failure is memory held or a
    file read again, never a wrong result.
  - **Set aside:** (B), dropped unless a record keeps it, one more setting to learn, and a refusal for each mesh collider
    without it; and (C), kept unless a record drops it, where every game pays until someone finds the setting.
- **2026-12-27, built: question 52, (A)** (KYR-94, the 106th session).
  - **What decides is one type,** the frame tier's `ModelLifetime` (`AssetLifetime<K>` since 2026-12-30, when a
    `Texture` came to need the same, and `Model.namesOf` below is `leftOf`), which the generated extract calls once
    every mesh is listed, and which is tested with no generated code:
    - **Held whole while a placed tree waits for its file** (`Loading.waitsFor`), since physics makes a shape in the add
      hook of the entity that collides, so once none waits every shape the records ask for is made.
    - **Then moved to the platform and not copied,** its names left in the store (`Model.namesOf`), where a `Mesh` draws
      it or something placed may: a `Mesh` or an `Asset<Model>` field naming it, so a model loaded ahead to be shown
      later is there when it is first drawn. One a mesh draws while another tree still waits for the file goes as a copy.
    - **One only a `Collider` names is let go unsent.**
    - **Kept whole, the platform handed a copy, where the game's code reads models:** a processor that runs, or an add
      hook of a component some family holds, taking `const ref Assets<Model>`. The build prints it, naming each.
  - **A model the platform lacks comes back.** The platform says which models a list's meshes draw that it does not hold
    (`RenderFrame.lack`); the loop tells the world (`World.lacks`), whose next list carries it where the store holds it
    whole, and otherwise asks for its file again, with the files it names. The mesh draws nothing until it is in.
  - **The world asks for files at any time.** The loop takes them from it (`World.asks`), the start's before the window
    opens and any other after the frame that wanted it, so the world keeps the `AssetTable`, which asks without the
    layer stack.
  - **Measured** on the Windows box, natively at release, `meshed` drawing a crafted model of a million vertices and two
    million triangles, 46 MB of arrays: 348 MB of private memory at its peak and after it, before; 302 MB now, three
    runs of each within 1.5 MB. With its own small models it holds 257 MB either way, so of the two copies one is gone,
    and the one left is `@kama/graphics`', which KYR-93 lets go.
    **On the page the most it takes is the same,** 222.3 MB of wasm memory before and after, in Chrome for Testing: that
    is reached as the file is read, and a page's wasm memory never shrinks, so there the change leaves room for what
    loads next and takes nothing from the peak.
  - **Settled as built, for the owner to object to:**
    - a shape is still made as its entity appears and not as its file arrives, which the notes before it sketched: that
      wants a new kind of hook, whose one user KYR-99 (shapes made at build) would take away. So a start's models are
      each whole until its entities appear, as before;
    - a package's processor or add hook that reads models keeps them as the game's own does. The engine's own does not:
      it reads the one file its row names, as the row is made;
    - a second read that is refused is said once, and not asked for again until a whole list names the model;
    - a collider made from a mesh already let go, its shape never made, is refused by name (`PhysicsRefused::MeshLetGo`).
  - **Tested:** the engine's cases, 1,883 natively, 1,842 before, and 1,862 on wasm; physics_jolt's 69; and each of the
    tool's fixtures, `physical` with a mesh that comes to draw, ten steps in, the model its collider alone named, a
    `.gltf` whose buffer and image are read again with it. Its frame is taken after 200,000 steps: with no window they
    take some three seconds, where 600 gave the file a few milliseconds and a run of 200 was seen to end before it was
    in.
  - **Proved by mutation:** 56, 41 of the engine's half and 15 of the tool's, each on the case it proves. 53 were caught, one by hanging. Two
    change nothing that can happen: a first read refused counted as a second, since a model never held is never asked
    for again, and a refusal kept past the read that answers it, since the whole list that asks again has cleared it.
    One was missed, and has its case: a model something may draw, sent as a copy while a tree waited, sent again as it
    was let go. Four of the tool's rules had no case before theirs was written: a game's own add hook, a processor that
    runs on nothing, the engine's own hook, and a model a field alone names. The build's line called an add hook a
    processor, and names what reads the models alone now.
  - **The web code:** the hello cube's 410,054 B, 669 B more, and fps's 971,840 B, 2,020 B more, each written with its
    reason.
  - **Not covered yet:** a real lost device, which `@kama/graphics` does not recover from, so it is tested by a `Drawing`
    thrown away and made again under the loop; an entity created after the start whose collider needs a mesh let go,
    which nothing can make until `Create<P>` or KYR-61, whose rows take it; and the platform's own copy, KYR-93's.
