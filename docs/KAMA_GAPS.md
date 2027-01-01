# kama gaps and bugs

The running list of what kyoten hits in [kama](../../kama). Two kinds of entry:

- **BUG**: kama does something wrong. Each entry carries a repro, and these should be fixed upstream.
- **GAP**: kama does not do something yet. Some gaps belong upstream; some are ours to build.

**Status values:** `open` · `worked-around` (we ship a local fix; upstream is still open) · `not kama's` ·
`wontfix`. There is no `fixed`: a fixed entry is deleted from this file, and the commit that deletes it says
which kama version closed it.

**Verify by running a repro, never by reading a version string.** Each entry names the kama version it was
reproduced on.

Built against kama **0.9.803** (seeded 2026-11-01; KY-2 to KY-7 found on 0.9.803). Re-checked on **0.9.810**
(2026-11-02): KY-1, KY-4 and KY-7 are fixed and removed, and KY-8 was found there. Re-checked on **0.9.823**
(2026-11-03): KY-8 is fixed (KR-291, 0.9.820) and removed. KY-9 was filed the same day, against kama `9f601224`.
Re-checked on **0.9.839** (2026-11-04): the Android target shipped (KR-280, 0.9.830), so KY-2 is narrowed to the app
the launcher starts. KY-3, KY-5 and KY-6 are unchanged, and KY-10 was found there. KY-11 and KY-12 were filed on
**0.9.840** (2026-11-04). KY-13 to KY-16 were filed on **0.9.845** (2026-11-04), where KY-5 and KY-12 were re-checked.
The same day, on 0.9.845, three entries closed upstream and were removed:
- **KY-9** was ruled: `@kama/graphics` is a first-party package (kama KR-309, 2026-11-04). It is claimed by a downstream
  engine that builds it in its own repository, with its design in `cosmic-canopy/kama-graphics`.
- **KY-10** was fixed in 0.9.840 (kama `c03f794f`). `kama agents print` now says *"`main`'s exit status is a
  `cast<uint8>(…)`"*, and this repo's `AGENTS.md` is refreshed from it.
- **KY-11** was fixed in 0.9.842 by `importsOnly`, the importer's half of a module edge (kama KR-308). The repro now
  refuses `render`'s import of `audio` with *"module `eng::audio` is not in the `importsOnly` of `eng::render`"*, while
  the game imports both.

Re-checked on **0.9.850** (2026-11-04). **KY-16 was fixed in 0.9.849** (kama KR-316, `a5a30494`) and is removed.
`PriorityQueue` is now `Serializable`/`Deserializable`, written as its direction and its backing array in stored order.
`view()` borrows that array read-only for a hash. KY-16's repro now checks. A probe that pushes a `Timer` and counts
`view()` runs. KY-17 was filed the same day, on 0.9.850, and KY-18 on 2026-11-05, on 0.9.850.

Re-checked on **0.9.852** (2026-11-05), for kyoten's audit of kama's KR-3 pool brief
([research/kr3-audit.md](research/kr3-audit.md)), which kama's KR-3 row was waiting on.
- **Ruled upstream on 2026-11-05, and open until built:**
  - KY-12: the pool;
  - KY-5: decision 10;
  - KY-13: decision 11;
  - KY-15: decision 12.
- **Rows that are kama's, by id:** KY-14 is kama KR-314. KY-17 is kama KR-326, which asked kyoten which shape it needs,
  and the answer is in its row.
- **KY-19 was found that day,** on 0.9.852: `reproducible-float` does not cover `std::math`'s transcendental functions.
- **KY-20 was found the same day,** on 0.9.852, while components question 3 was prepared: a `parallel_for` body may read
  the container it splits by `ref`, which is a data race in safe code.
- **The rest:** the components probes, re-run after 0.9.851 (KR-323) tightened `parallel_for`'s captures, give the
  same results as on 0.9.850.

Re-checked on **0.9.854** (2026-11-05, kama `8813060d`), after kama ported the audit (`b6847d37`):
- **KY-18 is kama KR-329,** and **KY-19 is kama KR-328**, which kama's Windows machine claimed and briefed. Two
  findings from the brief: musl compiled in gives wasm's bits on all 28 functions at risk, and UCRT disagrees with
  itself across CPUs. The same executable, with UCRT's FMA3 paths on and off, differs on 16,914 of 5.8 million inputs.
- **KR-324's Windows half** (`cpuCount()` under a job object's cap) is fixed in 0.9.854.
- **KY-20 is not in kama's roadmap yet.** For the owner to relay.
- **KY-21 was filed on 0.9.854,** while components question 5 was prepared.

Read again on 2026-11-05 at kama `71cd144c`, while the binary here is still `0.9.854+ga65f0c41`:
- **KY-20 is kama KR-333,** fixed in `c39d620c`. It stays open here until its repro is refused by a binary built from
  that commit, since this one predates it.
- **KY-21 is kama KR-334** (`b638449b`), filed and open.
- **KY-22 was filed on 0.9.854,** at components question 6.

Re-checked on **0.9.857** (2026-11-07, `0.9.857+g9148d6bf`), at components question 8 part b:
- **KY-20 is fixed (kama KR-333, `c39d620c`) and removed.** Its repro is refused with *"`chunks` is split by this
  `parallel_for`: every worker writes its own elements of it while the body runs, so using it here, read or write, races
  with another worker"*, and the same loop without the read checks.
- **KY-23 to KY-29 were filed** that day, on 0.9.857.

Re-checked on **0.9.860** (2026-11-07, `0.9.860+g7a6b04f5`), while components question 8 part b's record spellings
were prepared: KY-30 and KY-31 were filed there.

Re-checked on **0.9.867** (2026-11-07, `0.9.867+g2560dd06`), after kama took the day's list. Each repro was run again,
and no fix commit names a KY id (each says it was reported by a game engine on kama).
- **Fixed and removed:**
  - **KY-24** in 0.9.863 (`db8cdd2d`): `--type` at a declaration answers *"function hit: fn void hit(ref Shot
    written, const ref Shot read, Shot copied)"*, and `--sighelp`, `--complete`, `--symbols --json` and `--search
    --json` carry each parameter's mode (`"mode":"const ref"`). This is what kyoten's generator reads.
  - **KY-25** in 0.9.862 (`8516aadd`): `draws.crti.unit(who: me)` reports *"`HitDraws` has no field `crti`"*.
  - **KY-26** in 0.9.861 (`e8190cc2`): `flyA(at: ref arr[0], live: arr)` and the four other shapes are refused,
    naming `at`. The same fix stops a call at run time when two `ref` elements of one container are the same
    element, as *"`xs[i]` and `xs[k]` name the same element in one call"*, which bears on kyoten's generated loops.
  - **KY-27** (docs, `d8da5d61`): SPEC now says a debug build emits one C file per source file, each kept by the
    object cache. The build itself was not re-measured.
  - **KY-29** in 0.9.864 (`480e9c03`): a listed module with no folder says so, quoted under KY-28.
  - **KY-30** in 0.9.866 (`2884f852`): *"`Updte` is not a `Phase` (at `phase`): expected `Input`, `Update`,
    `Constraints` or `Output`"*.
- **Filed upstream:** KY-22 is kama KR-336, KY-23 is KR-337 and KY-28 is KR-338 (`bc58aa81`), all open.
- **KY-31 is narrowed** to std's JSON reader (kama KR-339) and the comments left in `docs/packages.md`.
- **KY-32 and KY-33 were filed** there, found while the fixes were re-checked, and **KY-34** the same day, at
  components question 8's day-one components, and **KY-35** at question 9's coordinates.

Re-checked on **0.9.872** (2026-11-07, `0.9.872+g43002398`), the same day kama took the next list:
- **Fixed and removed:** **KY-32** in 0.9.868 (`a1688aa5`): `kama check` now refuses the unquoted value, *"`src/app.kama`
  is not a JSON value — a string is quoted: "src/app.kama" (line 6, column 12)"*. **KY-33** in 0.9.869 (`c766ec71`):
  *"module `game::gen` does not export `World`"*. **KY-34** in 0.9.872 (`b03dba6d`): a `Transform` holding
  `std::math::Vec3` and `Quat` reads `{"position": {"x": -20}}` from a record.
- **KY-31 is narrowed** to std's JSON reader (KR-339): `8116f5f0` took the comments out of `docs/packages.md`.
- **KY-35 is kama KR-343** (`43002398`).
- **KY-36 was filed,** at web-and-native question 2.

**KY-37 was filed on 0.9.873** (2026-11-07, `0.9.873+g7c0a6bd0`), at ai-first-api question 3.

Re-checked on **0.9.873** (2026-11-07, `0.9.873+g7c0a6bd0`), when the spike closed:
- **KY-19 is fixed and removed** (kama KR-328, `9148d6bf`, 0.9.857: *"`reproducible-float` makes `std::math`
  reproducible — musl compiled into every target"*). Its repro, built `--release` with `"reproducible-float": true`,
  now prints `sin` bits `4603985457226728704` natively and on `--target WASM` under node (natively it gave `…705`),
  and 200,000 inputs from −120 to 154 fold `sin`, `cos`, `exp`, `pow` and `atan2` to the same bits on both.
- **KY-36 is fixed and removed** (kama `7c0a6bd0`): `tools/check-target.sh` now says isolation costs *"cross-origin
  `no-cors` loads without a CORP header … its cross-origin iframes and `window.opener` to another origin — not a
  WebSocket, which Fetch never puts through the CORP check"*.
- **KY-2 moved upstream:** kama `1e5099bb` (KR-283 step 1) builds an installable APK with `"kind": "app"`. This
  machine's binary predates it, so KY-2 is re-checked on a build that has it.

**KY-37 is fixed and removed** (2026-11-07, kama KR-344, `546dd54e`, 0.9.875: *"`importsOnly` holds every import, and
the environment is `core::env`"*). Re-checked on this machine's binary, which reports `0.9.874+g1e5099bb` but was
built from kama's working tree with KR-344 in it before that commit. Its repro, a module `sim` with
`"importsOnly": []` importing `std::time::unixNow`, is now refused: *"module `std::time` is not in the `importsOnly`
of `ky37::sim` — that list in `kama.json` names every module it may import, its own package's and std's, `core`'s and
other packages' alike. Add "std::time" there if this edge is meant"*. With `"std::time"` listed it checks and prints
`stepped`. KR-344 also moved the command line and the environment into `core::env`: `import { core::args }` is
refused, naming `core::env::args`.

**KY-38 was filed on 0.9.876** (2026-11-08, `0.9.876+g1a969a1e`), while step 4 wrote the engine's notices for
`reproducible-float`, and **is fixed and removed** (2026-11-09, kama `64c7e2d2`, docs only): `docs/targets.md` now names
all three notices `include/kama_libm.h` carries, musl's MIT licence, Sun Microsystems' notice in its three forms (1993
SunPro, 1993 SunSoft, 2004) and Arm's MIT notice in its two (2018, 2017-2018), and says a bare-metal program calling
`std::math` carries them too. `engine/THIRD-PARTY-NOTICES.md` already held all three and keeps them.

**KY-39 was filed on 0.9.876** (2026-11-08, `0.9.876+g7ce86d36`), while step 5's questions were probed: the generator
reads a processor's parameters from `kama query`, and their types come back without a path.

**KY-40 and KY-41 were filed on 0.9.881** (2026-11-08, `0.9.881+g4267d2ec`, built at 09:59 from kama's working tree,
which held uncommitted changes to its emitter and driver), while step 5.1 built `kyoten::world`.

**KY-42 was filed on 0.9.884** (2026-11-08, `0.9.884+g88a0054c`), when the owner asked whether KY-41 was kama
refusing a platform-varying type on purpose. kama's source says it was not, and showed `usize`'s own fold to be wrong
on 32-bit targets.

**KY-43 to KY-46 were filed on 0.9.886** (2026-11-09, `0.9.886+g2159ce21`, kyoten's pin), while step 5.3's probes
were run for the `kyoten` tool (components § Decided, 2026-11-09).

**KY-47 was filed on 0.9.886** (2026-11-09, `0.9.886+g2159ce21`, kyoten's pin), while step 5.4 generated the first
tables, whose chunk row count comes from a row's bytes.

**Taken upstream on 2026-11-09** (kama `21bac390`, `e9ce33af` since kama rebased its `dev` that day, *"three defects and two `kama query` gaps, measured on 0.9.887"*):
KY-41 and KY-42 are kama's KR-357 (compile time at the target's pointer width, and `isize` a compile-time scalar),
KY-46 is KR-358, KY-43 is KR-359, and KY-39 with KY-44 is KR-360 (a query's full paths, whether a symbol is exported,
and a `default ctor` marked), each claimed by kama's session on this machine; KY-45 is KR-361, on kama's roadmap and
not yet claimed. Each stays open here until its repro passes on a binary built from the commit that fixes it. KY-47
was filed after; the owner relays it.

**KY-48 was filed on 0.9.886** (2026-11-09, `0.9.886+g2159ce21`, kyoten's pin), while the loader's questions were
probed at step 5.5; the owner relays it.

**KY-39, KY-41 to KY-44, KY-46 and KY-47 are fixed and removed** (2026-11-09). Each repro was re-run on kyoten's pin,
`0.9.899+gf32373ea`, built from a clean clone, and what each freed was taken test-first the same day:
- **KY-41 and KY-42,** kama KR-357 (`1ff7c096`, 0.9.893, *"`usize`, `isize`, `clong` and `culong` at the target's
  width, and every integer operation at its own type, as run time computes it"*). `.scratch/step5-world/isize`'s `b`
  and `c` print `C 8`, and `comptime isize N = R::rowsFor(rowBytes: cast<isize>(sizeof(Row)))` folds. KY-42's `w.kama`
  on wasm prints `sizeof(usize) 4, comptime Big + 1 = 0` with run time also 0 and no clang warning, and natively
  4294967296 for both. `ChunkSize::rowsFor` counts in `isize`.
- **KY-43,** KR-359 (`9d25f335`, 0.9.895). `.scratch/step5-tool/dupkey` prints ``refused: duplicate key `spins.a` ``,
  `` `title` `` and `` `spins.a.rate` ``. The tool names it with the file:
  ``content/twice.records.json: duplicate key `prefabs.twice` ``.
- **KY-46,** KR-358 (`c7828409`, 0.9.894). `.scratch/step5-tool/eqtemp` prints `calls true`, and the generated
  `CubePrefabId.fastCube() != CubePrefabId.default()` builds; the fixtures compare ids directly.
- **KY-47,** kama `957aa444` (0.9.896, *"`InlineDynamicArray`'s length is an `int32`, as `N` is, so over a fixed-width
  element it is one size on every target"*). `.scratch/step54-listsize` gives 78 rows natively and on wasm, where it
  gave 75 and 78. The `schedule` fixture's `crate` chunk (a 48-float list) holds 80 rows on both; on 0.9.886 it was
  200 bytes natively, 78 rows.
- **KY-39 and KY-44,** KR-360 (`d2b74c62`, 0.9.897). Each parameter carries `path` (`const ref Tick`, imported
  `as Tick`, is `kyoten::frame::Time`), every symbol `exported`, and an elected ctor's signature reads
  `default ctor make()`. The tool's two stopgaps are gone: `tools/kyoten/src/imports.kama` and `ctorIsDefault`. A
  component its module does not export is now refused by name.

KY-45 (kama KR-361, not started), KY-40 and KY-48 stay open.

**KY-49 was filed on 0.9.899** (2026-11-09, `0.9.899+gf32373ea`, kyoten's pin) after the loader was built: the tool's one
query analyzes the whole game, its root module's content loader included. The owner accepted the cost for now and
relays the ask.

**kama took KY-48 and KY-49 the same evening** (read in `../kama`'s log at `1d89a7f4`, 2026-11-09; not on kyoten's pin):
- **KY-48 is kama's KR-364, ruled.** Every keyed reader takes one required `strict:`, and a `JsonValue` mints its
  reader with the same argument: `c.mergeFrom(r: tree.getRef(key: "Spin").reader(strict: true))`.
  - The first half shipped in 0.9.904 (`1d89a7f4`): `JsonDeserializer.make(src:, strict:)` replaces `make(src:)` and
    `strict(src:)`, and the one-liners take `strict:`. This is a breaking rename. kyoten calls `JsonDeserializer.strict`
    in `engine/src/content/lay.kama`, the engine's tests and the tool's `index.kama`, and the compiler names each site.
  - The tree's reader was not committed yet; kama's working tree held changes to `json.kama`.
- **KY-49 is kama's KR-365, ruled, not built:** with a manifest, `kama query --modules sim,cube` roots the analysis at
  those modules' files.

Both stay open here until a pin that has them passes the suite.

**Both are on kyoten's pin since 2026-11-10** (`0.9.909+g64f011de`, `.kama-version`). kama rebased its `dev` overnight,
so the hashes above left its history: the rename is `9cc68e6d` (0.9.905), the tree's reader `32001182` (0.9.907) and
`--modules` `2f6bdd47` (0.9.909). The bump carried the rename's port alone, with every suite green. Each gap was removed
with the commit that took what it freed. **KY-49 is fixed and removed** (2026-11-10): the tool's query names the
game's modules but its root with `--modules`, at 0.09 times the whole package's cost on `spin` (components § Decided,
2026-11-10). **KY-48 is fixed and
removed** (2026-11-10): the loader reads each subtree through `JsonValue.reader(strict: true)`, with nothing written
back to text (components § Decided, 2026-11-10).

**Re-checked on 0.9.911** (2026-11-10, `0.9.911+ge76900bf`, kyoten's pin, the KR-367 bump): KY-40 and KY-45 are
unchanged. `lib/std/math` still holds no integer vector, and KY-45's repro (`.scratch/step5-tool/hello`) still answers
`--search Transform` with the game's own `transform` field alone, never the engine's type.

**KY-50 was filed on 0.9.911** (2026-11-11, `0.9.911+g238198b3`, kyoten's pin), at `@kama/gpu`'s GPU-3, decided by
the owner as kama's ("It sounds like C is the production answer"). **It is kama KR-377** (`db6147f8`, the same day,
re-measured on 0.9.923: "scheduled, design first"), and stays open here until `kama run --target WASM` runs a
package's tests in a browser.

**Re-checked on 0.9.928** (2026-11-12, `0.9.928+g94b8025b`, kyoten's pin since that day's bump). **KY-51 is fixed and
removed:** kama KR-380 (`fdd09083`) resolves a program path with a directory part before `CreateProcessW`. Its repro
(`.scratch/ky51-spawn/`) starts `sub/whoami.exe` with `NoDefaultCurrentDirectoryInExePath=1`. The `kyoten` tool's
tests, handed a plain `tools/kyoten/out/kyoten.exe` with that variable set, fail 163 of 175 cases built on 0.9.911 and
none built on 0.9.928. So `tools/test.sh` hands the plain path again.

**KY-50 is fixed and removed** (2026-11-12, on 0.9.928): kama KR-377 (`deb11208`, then `732ead84`) runs a wasm
program's page in a browser, `kama run kama.json --target WASM [--headless]`, any browser through `$KAMA_BROWSER`, with
no automation protocol. It runs both packages' browser legs (`@kama/window`'s WIN-18, measured in
`.scratch/win18-kamarun/`, its findings in that package's `ROADMAP_DETAIL.md`): Edge and Firefox 160 run every case
that needs neither trusted input nor a device scale, and WebGPU needs no flag in headless Chromium. What KY-50 also
asked is tracked elsewhere: trusted input is kama's own KR-378 (filed with KR-377's ruling, `4b198f1a`), and the
launch options a test needs are KY-52. The owner decided on 2026-11-12 (WIN-18) that the packages move to `kama run`
for every case it runs, and that their drivers keep only what waits on KR-378 and KY-52.

**KY-52 and KY-53 are fixed and removed** (2026-11-12, on 0.9.938, `0.9.938+g94365be5`, kyoten's pin since that
evening's bump):
- **KY-52:** `kama run --target WASM --scale <n> --window <w>x<h>` (`43f45f5a`) sets a browser run's device scale and
  window size. Its repro (`.scratch/ky52-scale/`) prints *"devicePixelRatio 1.5"* in Edge 157 and Firefox 160 with
  `--scale 1.5`, and 1 without it. So `@kama/window`'s scale cases run under `kama run` (its WIN-18, decision 3).
- **KY-53:** a browser that never asks for the page ends the run within 60 s (`090da76f`, `94365be5`), naming the
  browser and quoting what it said. The unzipped Chrome for Testing 157 is now reported after 62 s with its own
  *"Network service crashed or was terminated"*, exit 2, where the run waited silently. It still loads no page under
  `kama run`: the cause is that browser's sandboxed network service in a full headless session, not kama
  (`~/browsers/README.md`). So the packages' drivers keep it, with the trusted input that waits on kama's KR-378.
  **Measured on 2026-11-13** (kyoten's `.scratch/gfx1-probe/`, a plain page): started on the page's URL with
  `--disable-features=NetworkServiceSandbox`, that Chrome for Testing loads it and runs WebGPU, where it never does
  without the flag. `kama run` passes a browser no flag, so this is for `@kama/window`'s WIN-24 to weigh, not kama.

**KY-54 is fixed and removed** (2026-11-13, on 0.9.940, `0.9.940+g1873bcda`, kyoten's pin since that day's bump):
`kama run --target WASM --headless` sets Firefox's `layers.gpu-process.allow-headless` (`fa9e13c3`), so a headless
page in Firefox gets WebGPU. `@kama/gpu`'s Firefox leg, still passing `--adapter-optional`, found the Radeon 880M's
adapter and ran all 185 of its cases under `kama run`, none skipped. So that leg drops `--adapter-optional` and runs
the clear and the printErrors check too (its AGENTS.gpu.md item 11), and the stopgap `.scratch/ff-webgpu-headless/`
retires.

**KY-55 is fixed and removed** (2026-11-14, on 0.9.947, `0.9.947+gf919c10e`, kyoten's pin since that day's bump): a type's forms of one operator are told apart by every operand type, and a number's by its width (`f919c10e`), so `operator*(V rhs)` beside `operator*(float32 s)` builds, and `a * a * 0.5` runs and gives the right answer (`.scratch/gfx1-nodes/opprobe/dup.kama`, refused on 0.9.943). The node sketch takes a number on either side (`.scratch/gfx1-nodes-947/`: `sin(x: time()) * 0.5 + 0.5` prints `((sin(frame.time) * 0.5) + 0.5)`), so `@kama/graphics`' nodes need no longer put the number on the left.

**KY-56 is fixed and removed** (2026-11-14, on 0.9.949, `0.9.949+g9f1fdaef`, kyoten's pin since that day's bump): a native `kama run` builds into a directory of its own (`aac1a0a0`, 0.9.948), so two at once no longer write, compile and delete each other's generated C in the shared temp folder. Its repro (`.scratch/ky56/race.sh`, four `kama run hello.kama` at once, five rounds) failed 0 of 20 on 0.9.949 and 15 of 20 on 0.9.947 the same hour, and kyoten's suite then ran beside `@kama/gpu`'s, green. kama fixed it the morning it was filed. **Re-checked on 0.9.949 at the same bump:** KY-40, KY-45 and KY-57 are unchanged. `lib/std/math` holds no integer vector; KY-45's repro (`.scratch/step5-tool/hello`) answers `--search Transform` with the game's own generated `transform` field and not the engine's type; and the browser runner still starts a browser with the flags it chooses alone (`src/webrun/runner.mjs`).

**KY-57 is fixed and removed** (2026-11-14, on 0.9.956, `0.9.956+gdf5a6edf`, kyoten's pin since that day's bump): `kama run` hands a browser the flags a project and its command line name (`4323e8b2`, 0.9.956): repeatable `--chromium-arg`, `--firefox-arg` and `--firefox-pref <name>=<value>`, or `"browser": { "chromiumArgs", "firefoxArgs", "firefoxPrefs" }` in a project's `kama.json`, each reaching only the browser family it names. Measured that day with `@kama/graphics`' tests under `kama run --target WASM --headless -- --golden swiftshader`: Edge 157 given `--chromium-arg --enable-unsafe-webgpu` answered `forceFallbackAdapter` with SwiftShader (kind CPU, vendor `google`, architecture `swiftshader`) and matched both SwiftShader goldens, 32 cases; and the pinned Chrome for Testing 157, given that, `--enable-unsafe-swiftshader` and `--disable-features=NetworkServiceSandbox`, loaded the page under `kama run` for the first time and matched them too, 32 cases. So the packages' Chromium legs under `kama run` can now take SwiftShader, and their DevTools drivers are needed only for trusted input (kama's KR-378, `@kama/window`'s WIN-24). **Re-checked on 0.9.956 at the same bump:** KY-40 and KY-45 are unchanged. `lib/std/math/vec.kama` still holds float vectors alone, and KY-45's repro (`.scratch/step5-tool/hello`) answers `--search Transform` with the game's own generated `transform` field and not the engine's type.

**KY-58 was filed on 0.9.956** (2026-11-14, `0.9.956+gdf5a6edf`, kyoten's pin), at `@kama/graphics`' GFX-1 part 2: an object held in a `Shared` cannot reach its own handle, so `scene.add(object: cube)` cannot give the child a `Weak` back to the scene itself. Worked around with a shared part a node, at an allocation a node.

**KY-59 was filed on 0.9.956** (2026-11-15, `0.9.956+gdf5a6edf`, kyoten's pin), at `@kama/graphics`' GFX-1 part 3 probe: an overloaded operator whose operand is a resource passed by value (a `Copyable(bare: copy)` node) is handed the caller's object bitwise, with no copy ctor, and both release it: a use-after-free in safe code. The typed node builder's `RECIPROCAL_PI * diffuseColor` and `a + b` with a node local on the right freed nodes a function's body still held. Worked around by never handing a named node to an operator: a temporary (`b.again()`, a fresh handle) is released once.

**KY-59 is fixed and removed** (2026-11-15, on 0.9.960, `0.9.960+gb39fbaab`, kyoten's pin since that day's bump): an operator's by-value operand is handed over as a call's argument is (kama `f2c8b31b`), so a named `Copyable` operand copies and any other resource operand moves. `.scratch/ky59/` keeps the object alive on every route on the pin, and frees it on three on 0.9.956. **KY-58 is kama's KR-395** (`b39fbaab`), filed and open.

**KY-60 was filed on 0.9.960** (2026-11-15, `0.9.960+gb39fbaab`, kyoten's pin), at `@kama/graphics`' GFX-1 part 3: an operator's left operand that is itself an operator's result, `(x + y) + z`, is never dropped. Every chained node expression leaks a node. kama's working tree already holds a fix, uncommitted when this was filed, which drops the repro's every value.

**KY-61 was filed on 0.9.960** (2026-11-15, `0.9.960+gb39fbaab`, kyoten's pin), at `@kama/graphics`' GFX-1 part 3. Across packages, an operator's result is untyped unless the file imports the result's type, where a function's result needs no import. The message then misleads: it names the wrong operand's type and asks for an operator that exists. A program writing `cameraViewProjectionMatrix() * modelWorldMatrix()` must import `Mat4Node`, a type it never names.

**KY-60 is fixed upstream** (kama `84223945` 0.9.961 and `0769524f` 0.9.962, committed within hours of filing). On
`../kama`'s 0.9.962 binary, `.scratch/ky60/` prints `made 11, dropped 11`; on the pin it still prints `made 11, dropped
9`. 0.9.962 refines 0.9.961, which also dropped a borrowed left operand (`a[i]` of a container of strings), a double free
its own CI caught. The entry is removed when the pin moves. KY-61 is unchanged on 0.9.962.

**KY-60 is fixed and removed** (2026-11-15, on 0.9.962, `0.9.962+g0769524f`, kyoten's pin since that day's bump): a
temporary left operand is dropped (kama `84223945`, 0.9.961), and only a fresh call's or operator's result is, never a
borrow (`0769524f`, 0.9.962). `.scratch/ky60/` prints `made 11, dropped 11` on the pin, and `made 11, dropped 9` on
0.9.960. **Re-checked on 0.9.962 at the same bump:**
- KY-61 and KY-58 are unchanged: `.scratch/ky61/app` is refused with *"cannot resolve the receiver of `value`"*, and
  `.scratch/ky58/` with *"`ky58::Node` has no method `downgrade`"*;
- KY-40 is unchanged: `lib/std/math/vec.kama` holds float vectors alone;
- KY-45 is unchanged: `.scratch/step5-tool/hello` answers `--search Transform` with the game's own generated
  `transform` field and not the engine's type.

**KY-62 was filed on 0.9.962** (2026-11-15, `0.9.962+g0769524f`, kyoten's pin), at `@kama/graphics`' GFX-1 part 3. A generic function's type argument, inferred from an operator expression, is the left operand's type, not the operator's result. So `varying(value: modelNormalMatrix() * normalLocal())` is refused, although the product is a `Vec3Node`.

**KY-61 and KY-62 are fixed and removed** (2026-11-15, on 0.9.964, `0.9.964+g52032a3b`, kyoten's pin since that day's
bump), both by kama `52032a3b`, which types an operator expression as its operator's result, read in the file that
declares the operator:
- KY-61: `.scratch/ky61/app` builds and prints `3 10` on the pin, and is refused on 0.9.962 with *"cannot resolve the
  receiver of `value`"*;
- KY-62: `.scratch/ky62/main.kama` builds and prints `6 6` on the pin, and is refused on 0.9.962 with *"a local expects
  a `B`, so it cannot be given a `A`"*.

**Re-checked on 0.9.964 at the same bump:**
- KY-58 is unchanged: `.scratch/ky58/` is refused with *"`ky58::Node` has no method `downgrade`"*;
- KY-40 is unchanged: `lib/std/math/vec.kama` holds float vectors alone;
- KY-45 is unchanged: `.scratch/step5-tool/hello` answers `--search Transform` with the game's own generated
  `transform` field and not the engine's type.

**Re-checked on 0.9.965** (2026-11-16, `0.9.965+g8f8543d3`, kyoten's pin since that day's bump, kama's KR-332): KY-58,
KY-40 and KY-45 are unchanged, as above, and KY-6 reads `-O3` where it read `-Oz`, still with no Closure.

**KY-6 is fixed and removed** (2026-11-17, on 0.9.966, `0.9.966+gca0e88e7`, kyoten's pin since that day's bump):
kama `ca0e88e7` (KR-289) runs Closure over every wasm `--release` build, unless the root manifest says
`"release": { "closure": false }`, and refuses `--closure` in a flag key. Built at `--release` for the web from the
0.9.966 clone's `examples/webgpu`, the triangle's JS is 8,677 bytes of brotli on the pin and 15,440 on 0.9.965, and its
wasm is 11,958 on both, so the whole download is 20,635 bytes where it was 27,398 (`.scratch/s32/ky6/`).

The same bump found two breakages in the packages' JS glue, which no gate saw, since none built a wasm release.
`@kama/gpu`'s glue would not build under Closure, and `@kama/window`'s lost 119 keys of its DOM-code table to it. Both
were the packages' to fix, not kama's: emscripten 6.0.13 hands Closure no WebGPU declaration of `GPUTextureUsage`,
since Closure carries its own WebGPU externs (`tools/building.py`, `filter_closure_args`). Every wasm leg now runs debug
and release ([design/rendering.md](design/rendering.md) § Decided, 2026-11-17).

**Re-checked on 0.9.966 at the same bump:**
- KY-58 is unchanged: `.scratch/ky58/` is refused with *"`ky58::Node` has no method `downgrade`"*;
- KY-40 is unchanged: `lib/std/math/vec.kama` holds float32 vectors alone;
- KY-45 is unchanged: `.scratch/step5-tool/hello` answers `--search Transform` with the game's own generated
  `transform` field and not the engine's type.

**Re-checked on 0.9.978 on the Mac** (2026-11-18, `0.9.978+g5e542c55`, the Mac's pin rebuilt at Windows's bump): KY-3
is narrowed. kama has an iOS target, its triple spelled with its minimum (`aarch64-ios17.0-none`, and `-simulator`;
KR-281 decision 2, `ea84349c`, 0.9.969). A program builds for `aarch64-ios17.0-simulator` with Xcode 27.2, an
unversioned `aarch64-ios-none` is refused naming the versioned spelling, and `--target IOS` is still unknown. An app
entered through UIKit's loop is KR-281's next step, so the entry stays open. KY-23 is fixed upstream, not on the pin:
kama `8d139b5f` (KR-337, 0.9.980) lets a method be named `spawn`, and its repro builds and prints `made 2` on 0.9.981,
origin's head that day, where the pin still refuses it.

**KY-23, KY-63 and KY-64 are fixed and removed** (2026-11-21, on 0.9.1018, `0.9.1018+g575a9cc6`, kyoten's pin since
that day's bump):
- KY-23: kama `8d139b5f` (KR-337, 0.9.980) lets a method be named `spawn`. `.scratch/s45/bump/ky23/`, a `Pool` whose
  method is `spawn`, called as `p.spawn(n: 2)`, prints `made 2` on the pin, and 0.9.978 refuses it as a parse error.
- KY-63: kama `3aefd09d` (KR-432, 0.9.1017) lets any `select` value take `assets`. `.scratch/s45/bump/ky63/`, the repro
  with its directory moved into a value the player's build leaves out (`--select BUILD=PLAYER`), builds a JS of 4,642 B
  (2,072 B brotli), a wasm of 780 B and no `.data`, as the repro with no `assets` at all does, where 0.9.978's flagged
  build shipped a JS of 23,650 B (8,911 B brotli) that still loaded the package.
- KY-64: kama `575a9cc6` (KR-433, 0.9.1018) builds a project's `kama run` where `kama build` does, sharing its object
  cache. `.scratch/s45/bump/ky64/`, a fresh copy of the repro, took 61.2 s for its first `kama run` and 0.94 s and
  0.88 s for the next two, where every run took about 62 s on 0.9.978. kyoten's `tools/test.sh` takes 12 min 56 s alone,
  where it took 14 minutes; about 4 of them are its spin fixture's fresh-clone case, which erases the fixture's `out/`
  and with it the cache, a choice of kyoten's tests.

**Re-checked on 0.9.1018 at the same bump:**
- KY-58 is unchanged: `.scratch/ky58/` is refused with *"`ky58::Node` has no method `downgrade`"*;
- KY-40 is unchanged: `lib/std/math/vec.kama` holds float32 vectors alone;
- KY-45 is unchanged: `.scratch/step5-tool/hello` answers `--search Transform` with the game's own generated
  `transform` field and not the engine's type;
- KY-65 to KY-68 are unchanged (`.scratch/s45/bump/gaps-recheck.sh`): KY-65's repro passes `kama check` and its C does
  not compile, and its `v2` and `v3` exit 0 printing nothing; KY-66's traps at `std/time/time.kama:95`; KY-67's `app2`
  does not link (*"undefined reference to `lib_tick'"*); KY-68's `app` is refused with *"call to undeclared function
  'app_helper'"*, natively and for the web.

**KY-65, KY-66 and KY-68 are fixed and removed** (2026-11-22, on 0.9.1026, `0.9.1026+gb2f627b0`, kyoten's pin since
that day's bump), each repro re-run on it (`.scratch/s45/ready/gaps-recheck.sh`, its log `gaps-1026.log`):
- KY-65: kama `f4e36b5b` (KR-435, 0.9.1019) refuses a `return` with a value in a function that returns nothing, with
  *"this function returns `void`, so its `return` takes no value — make the expression a statement of its own, then
  `return;`"*, at `kama check`, the repro and its `v2` and `v3` alike.
- KY-66: kama `a4fbb1e8` (KR-436, 0.9.1020) moves a reading back by a negative span, panicking only when it would leave
  its clock's range, and moving an instant back is `now + (-d)`. The repro prints `back: 1000000 ns`. `@kama/window`'s
  tests dropped their `back(at:, nanos:)` for it (kama-window `6ac2f4b`).
- KY-68: kama `c00caaac` (KR-438, 0.9.1021) names the host header `<project>.kama.h`. The repro's `app` builds natively
  and for the web.

**Re-checked on 0.9.1026 at the same bump:** KY-58 is refused with *"`ky58::Node` has no method `downgrade`"*; for
KY-35 and KY-40, `lib/std/math/vec.kama` holds float32 vectors alone; KY-45's `.scratch/step5-tool/hello` answers
`--search Transform` with the game's own generated `transform` field; and KY-67's `app2` does not link (*"undefined
reference to `lib_tick'"*), KR-437 not yet built.

**KY-67 is fixed and removed** (2026-11-22, on 0.9.1027, `0.9.1027+g25d97c29`, kyoten's pin since that day's second
bump): kama `25d97c29` (KR-437, 0.9.1027) links a package's C with its kama. A program that reaches a package (an import
of any name) links its `csources`, one that reaches none links none, and a reached package emits every `expose fn`; a
package that is only C links whenever depended on. The repro's `app2`, run in a fresh copy on each compiler
(`.scratch/s46/ky67-recheck.sh`), builds and prints `app2: linked` on 0.9.1027, where 0.9.1026 refused it with
*"undefined reference to `lib_tick'"*. `@kama/window`'s C keeps reading kama's clock through `kama_time.h`, kama's
binding header for `std::time`, so nothing was ported. An unreached package's `link` libraries and flags still apply
(kama's KR-443).

**Re-checked on 0.9.1027 at the same bump** (`.scratch/s46/gaps-recheck.sh`): KY-58 is refused with *"`ky58::Node`
has no method `downgrade`"*; for KY-35 and KY-40, `lib/std/math/vec.kama` holds float32 vectors alone; and KY-45's
`.scratch/step5-tool/hello` answers `--search Transform` with the game's own generated `transform` field.

**KY-45, KY-69 and KY-70 are fixed and removed** (2026-11-26, on 0.9.1033, `0.9.1033+g03c39cb2`, kyoten's pin since
the fifty-second session's end):
- **KY-69 and KY-70** by kama `a557c235` (0.9.1033), which judges a name by the declaration it resolves to and closes
  KR-449 and KR-450: `.scratch/s51/probe/ky69.kama` and `scoped2.kama` fail on 0.9.1027 and pass on 0.9.1033. The view's
  component keeps the name `DrawnView`, at the owner's word, and spin's binding of `Views::world` to a local stays.
- **KY-45** by kama `00e3f371` (KR-361, 0.9.1032): `kama query <game> <file> --search Transform --deps` answers from the
  game's dependencies too, each result naming its package and module (`kyoten`, `kyoten::world`), in
  `.scratch/step5-tool/hello`.

**Re-checked on 0.9.1033 at the same bump:** KY-58 is refused with *"`ky58::Node` has no method `downgrade`"*; for KY-35
and KY-40, `lib/std/math` holds float32 vectors alone.

**KY-71 is fixed and removed** (2026-12-03, on 0.9.1051, `0.9.1051+g2f590b38`, kyoten's pin since the fifty-ninth
session's start), by kama `e2caa5c4` (KR-464): a box over a contract answers std's own members, so `one.deref().sides()`
calls through a `Shared<Shape>`, and `std::memory::sameObject(a:, b:)` tells two `Shared`s or two `Weak`s to one object
from two. `.scratch/s59/ky71` (KY-71's repro) is refused on 0.9.1045 with *"unknown contract method"*, and on 0.9.1051
with *"`a.deref()` is a contract value, its object and vtable, not a place. Whether two handles hold one object is
`std::memory::sameObject(a:, b:)`"*; `.scratch/s59/ky71b`, the same two handles through `sameObject`, prints *"same
true, different false, sides 4"* on 0.9.1051. `@kama/graphics` compares its materials, its flat scenes and its nodes'
anchors with `sameObject` since.

**Re-checked on 0.9.1051 at the same bump:** KY-58 is refused with *"`ky58::Node` has no method `downgrade`"*; for KY-35
and KY-40, `lib/std/math` holds float32 vectors alone.

**KY-5 and KY-13 are fixed and removed** (2026-12-04, on 0.9.1068, `0.9.1068+g41baf742`, kyoten's pin since the
sixty-second session's start), found when the bump re-checked KY-5 and KY-15 for 0.9.1061's and 0.9.1062's views. Both
were fixed long since: KY-5 by kama `182d84c1` (0.9.858, KR-288: children of one `scope` that only read share a place)
and KY-13 by `4ae1973a` (0.9.859, KR-313: an entry takes any number of arguments, each crossing by its own rule), as
KR-3's decisions 10 and 11 ruled. `.scratch/s62/ky5` (two `const ref` readers of one array), `ky5world` (two readers of
a world's field from its own method) and `ky13` (`spawn integrate(p: ref …, v: ref …)`) build and run on 0.9.1056 and
0.9.1068 alike, and `.scratch/s62/ky5view`'s two children read one `ConstView`, as isolates and as jobs. **KY-15 is
narrowed** the same day, its row says how.

**Re-checked on 0.9.1068 at the same bump:** KY-58 is refused with *"`ky58::Node` has no method `downgrade`"*; for KY-35
and KY-40, `lib/std/math` holds float32 vectors alone.

**KY-73, KY-74, KY-76 and KY-77 are fixed and removed, and KY-75 is narrowed** (2026-12-07, on 0.9.1085,
`0.9.1085+g30480394`, kyoten's pin since the sixty-sixth session's start). Each was run in its smallest form on the
0.9.1073 binary and on the new one:
- **KY-73** (KR-479, 0.9.1081: a web build names its preloaded data file by the name the page fetches).
  `.scratch/s62/ky73`, built with an absolute `-o`: its JS named `datafile_C:/Users/<user>/…/x.data` on 0.9.1073 and
  names `datafile_x.data` on 0.9.1085, and runs under node. kyoten's workaround, a web build made from inside its
  output folder (`tools/examples.sh`), is dropped in the commit after the bump's; its check that the JS names its data
  file alone stays, on a build named by an absolute path.
- **KY-74** (KR-478, 0.9.1079). `.scratch/s62/ky74`: kama refuses the file at its import, *"`View` is imported here …
  and declared in this file at line …"*, where 0.9.1073 passed `kama check` and failed in the C compiler.
  `@kama/graphics` keeps its type's other name.
- **KY-76** (KR-477, 0.9.1077: a generic's type argument inferred from a type another file declares instantiates the
  call). `.scratch/s65/ky76/game` failed in clang on 0.9.1073 and prints `steps 1` on 0.9.1085. The `kyoten` tool's
  workaround, the generated passes importing each backend, is dropped in the commit after the bump's.
- **KY-77** (KR-483, 0.9.1084: a build flag may gate on the C compiler's family, `CC_CLANG` and `CC_GCC`).
  `.scratch/s66/ky77`: with `-Wframe-larger-than=32768` and its `-Werror` spelled per family
  (`{ "flag": "-Werror=frame-larger-than", "compileFor": ["CC_CLANG"] }`,
  `{ "flag": "-Werror=frame-larger-than=32768", "compileFor": ["CC_GCC"] }`), a small frame builds and a 40 KB frame is
  refused under clang and under gcc alike. The engine's manifest takes the gcc spelling when a leg of the gate runs
  gcc with the guard on, which none does yet: the guard is off on Windows, and the Mac and the web are clang.
- **KY-75**, its row says how: `--impl` at a dependency's declaration now answers in the game's scope (KR-481,
  0.9.1080, and 0.9.1085); a type's contracts, a generic type's kind and the type parameters' bounds are kama's KR-482,
  not yet built.

**Re-checked on 0.9.1085 at the same bump:** KY-58 is refused with *"`ky58::Node` has no method `downgrade`"*; KY-14's
`.as<Store<Pos>>()` on an `Owned<Column>` with *"`.as<T>()` applies to a boxed error …"* (`.scratch/s66/ky14`); for
KY-35 and KY-40, `lib/std/math` holds float32 vectors alone.

**KY-75 and KY-78 are fixed and removed** (2026-12-09, on 0.9.1103, `0.9.1103+ga664c29b`, kyoten's pin since the
sixty-seventh session's bump). Each was run in its smallest form on the 0.9.1085 binary and on the new one:
- **KY-75** (KR-482, 0.9.1086: `kama query --json` schema 2). `.scratch/s65/ky75`: `--search Real` in the game's
  scope answered `"kind":"resource"` and nothing more on 0.9.1085, and adds `"implements":[{"path":"eng::Backend"}]`
  on 0.9.1103; `--search Holder` in `eng`'s answered `"kind":"generic-type"`, and answers `"kind":"resource"` with
  `"typeParams":[{"name":"B","bounds":["eng::Backend"]}]`. The `kyoten` tool reads both, and refuses a backend that
  does not implement the bound of the type parameter it fills at the record's line, where kama's check of the
  generated world refused it before.
- **KY-78** (KR-486, 0.9.1101: schema 3). `.scratch/s66/probe-q`: `report(const Transform transform)`'s parameter
  answered `"mode":"value"` on 0.9.1085, as a plain one's, and answers `"mode":"value","const":true` on 0.9.1103; a
  `const ref` parameter, `"mode":"const ref"` before, answers `"mode":"ref","const":true`. The tool's `constByValue`,
  which read the `const` out of the signature's text, is gone, and the mode is made from the flag.

**Re-checked on 0.9.1103 at the same bump:** KY-58 is refused with *"`ky58::Node` has no method `downgrade`"*; KY-14's
`.as<Store<Pos>>()` with *"`.as<T>()` applies to a boxed error …"*; for KY-35 and KY-40, `lib/std/math` holds float32
vectors alone; and for KY-79, kama passes emcc no `--output-eol`, so a JS built on Windows still ends its lines in CRLF.

**KY-79, KY-80 and KY-81 are fixed and removed** (2026-12-09, on 0.9.1111, `0.9.1111+g6e2992f4`, kyoten's pin since
the sixty-ninth session's bump, kama's newest, which the owner chose over 0.9.1104: web-and-native.md § Decided,
2026-12-09). Each was run in its smallest form on the 0.9.1103 binary and on the new one (`.scratch/s69/gaps.sh`):
- **KY-79** (KR-490, 0.9.1104: kama passes emcc `--output-eol linux`). `.scratch/s67/ky79/hello.kama` built for the
  web: its JS ends 1,642 of its 1,642 lines in CR LF on 0.9.1103 and none on 0.9.1111, counted by bytes. Question 6's
  stopgap was never built, and a web-size entry measures one number on every host.
- **KY-80** (KR-491, 0.9.1109: every `--json` answer carries an `imports` map). `.scratch/s67/scoped`: the parameter's
  `path` is `@probe/lib::Thing` on both, as kama ruled it stays, the declaration's identity, and 0.9.1111's answer adds
  `"imports": {"app": {"@probe/lib": "lib", …}, …}`, the name each package's files import each package by. The
  tool's stopgap, `unscoped`, stays until it reads the map, a side item of KYR-13's: it gives the right name for every
  game kyoten has, each naming a scoped dependency by its package's own name, and the wrong one for a dependency keyed
  under another.
- **KY-81** (KR-492, 0.9.1110: `Quat.fromMat3`, `Quat.fromMat4` and `Quat.nearestTo`). `.scratch/s69/ky81`: both
  constructors are refused on 0.9.1103 (*"type `Quat` has no constructor `fromMat3`"*); on 0.9.1111 `fromMat3` of a
  turn's matrix gives the turn back (their dot 1.0000001), and `nearestTo` of the sign on the wall's skewed part leaves
  Rᵀ M symmetric (its off-diagonal pair -0.30310887 and -0.3031089). kyoten's stopgap was never written:
  `WorldPlace.rotation()` is `nearestTo` (components.md § Decided, 2026-12-09).

**Re-checked on 0.9.1111 at the same bump:** KY-58 is refused with *"`ky58::Node` has no method `downgrade`"*, and for
KY-35 and KY-40, `lib/std/math` holds float32 vectors alone.

**KY-35 and KY-40 are fixed and removed** (2026-12-10, on 0.9.1113, `0.9.1113+gec35da78`, kyoten's pin since the
seventieth session's bump, at the owner's word). kama's KR-343 (0.9.1112) names every std::math type by its element and
adds `float64` and integer vectors beside the `float32` ones, renamed `F32Vec3` and the like with no aliases. Each was
run in its smallest form (`.scratch/s70/ky35/main.kama`, an `F64Vec3`'s length and two `I32Vec3`s added): refused on
0.9.1111 (*"module `std::math` does not export `F64Vec3`"*, and `I32Vec3` the same), and on 0.9.1113 it prints
*"float64 length 3, int32 sum 2 -4"*. `ZoneCoord` stays kyoten's domain type, as KY-40 said it would either way.

**KY-82 and KY-83 are fixed and removed** (2026-12-13, on 0.9.1136, `0.9.1136+g856223c0`, kyoten's pin since the
seventy-seventh session's bump, the kama that fixes KY-83, at the owner's word: web-and-native.md § Decided,
2026-12-13). Each was run in its smallest form on the 0.9.1126 binary and on the new one:
- **KY-82** (KR-517, 0.9.1134: an override reaches its package anywhere in the graph). `.scratch/s74/ky82/run.sh`:
  `app`'s install was refused on 0.9.1126 (*"override '@kama/image' in kama.local.json is not a dependency of this
  project — declare it in kama.json first"*), and on 0.9.1136 it installs with the override and prints *"@kama/image is
  the local checkout"*, nothing added to its `kama.json`, its `kama.lock` naming the registry's 0.1.0. kama also took
  the workspace file the entry asked to weigh: a `kama_workspace.local.json` holding `overrides` alone reaches every
  project the workspace lists, a project's own `kama.local.json` winning name by name. An override must now be at a
  version every range on its name admits. kyoten holds no `kama.local.json`; the four packages by version, each local
  through the overrides at the root, follow the bump (web-and-native.md § Decided, 2026-12-12).
- **KY-83** (KR-520, 0.9.1136: a field's query answer names its type and wire addressing). `.scratch/s77/ky83/run.sh`:
  on 0.9.1126 `head` answered its place, name and container alone; on 0.9.1136 it answers `"signature":"Ref head",
  "type":"Ref","path":"Ref"` and `"wire":{"name":"wire","id":0,"default":false,"deprecated":false}`, and `count`
  `"wire":{"skip":true}`, with no name. A field's `exported` is true only when the field is public and its type is
  exported. The `kyoten` tool reads all of it for a component's `Handle` fields (components.md § Decided, 2026-12-13,
  step 4's tool half).

**KY-84 is fixed and removed** (2026-12-13, on 0.9.1152, `0.9.1152+g7f9c5a4b`, kyoten's pin since the eightieth
session's bump, at the owner's word: "yes bump kama past KY-84"). kama's `10430f36` (0.9.1148): a literal expression
handed to a generic `T` takes its sibling's width, as a lone literal did, arithmetic, a parenthesized product, a small
shift, a literal ternary and a `match` of literal arms alike. Run in its smallest form on the 0.9.1136 binary and the
new one, `.scratch/s79/literal-gap/`: `b.kama` and `c.kama` were refused on 0.9.1136, *"cannot unify type parameter
'T' (float32 vs float64)"* at `lo: 0.0 - 100.0` and at `lo: 2.0 * 3.0`, and *"(int8 vs int32)"* at `lo: 0 - 5`; on
0.9.1152 each runs, printing *"2 1.5 3"* and *"1.5 3 6"*. The same commit range-checks a ternary's literal arm
against its destination, which built and wrapped before (`int8 a = c ? 1 : 200;`).

**KY-85 and KY-86 are fixed and removed** (2026-12-14, on 0.9.1165, `0.9.1165+gab82a732`, kyoten's pin since the
eighty-fourth session's bump: the owner had kama push the fixes, then "we need to bump at some point regardless. I will
let you decide"). Each was run on the 0.9.1152 binary and the new one:
- **KY-85** (kama's `861748ed`, 0.9.1157: a store through a `ref` method's place drops the old value and moves the new
  one in). `.scratch/s84/ky85/`, transpiled, since this machine has no AddressSanitizer: on 0.9.1152
  `b.nameMut() = label;` lowers to `(*…nameMut(&k_b)) = k_label;` and then `kama_string__kama_dtor(&k_label)`, a bit
  copy dropped under the place, the old string never dropped. On 0.9.1165 the bare store is refused, *"an owned hand-off
  into `b.nameMut()` must say `give` (move) or `copy` (deep)"*, and `b.nameMut() = give label;` drops the place's old
  string, moves the new one in and empties the local, as a call's result stored there twice does.
- **KY-86** (KR-537, kama's `f1df2f1b`, 0.9.1162). `.scratch/s84/ky86/`: `constref.kama` and `keyed.kama`, refused on
  0.9.1152, build on 0.9.1165. The shared-bit test is named `isDisjoint`, the entry's second name, so `intersects.kama`
  is refused on both and `disjoint.kama` builds on 0.9.1165 alone. `all.kama` prints *"disjoint ab false ac true"*,
  *"equals true differ false hash alike true"*, a set grown to 900 bits and cleared equal to one of 64 and hashing
  alike, *"keyed 7"* through a `Map<BitSet, int32>`, and *"const operand true"*.

**KY-91 to KY-94 are fixed and removed** (2026-12-20, on 0.9.1232, `0.9.1232+g94f35abb`, kyoten's pin since the
ninety-third session's bump, at the owner's word: "A: bump first (Recommended)", before step 3 of KYR-10 part 1). Each
was run on the 0.9.1165 binary and the new one:
- **KY-91** (kama's `91132028`, 0.9.1227: std's JSON reader refuses a missing comma and a comma before the first member
  or element). `.scratch/ky91/comma.kama`, `{"a": 1 "b": 2}`, `{,"a": 1}` and `{"a": 1, "b": 2}` read strictly into a
  record: on 0.9.1165 *"no comma: ok true"*, *"leading comma: ok true"*; on 0.9.1232 both *"ok false"*, the well formed
  one *"ok true"* on both. `@kama/graphics`' glTF loader can now hold a file missing a comma refused.
- **KY-92** (KR-598, kama's `b2ed29e2`, 0.9.1230, and KR-599, `73667a43`, 0.9.1232). `.scratch/ky92/`: `kama query
  constant.kama --type 4:15` answered *"constant COUNT"* on 0.9.1165, and answers *"constant COUNT: comptime int32 COUNT
  = 2"* on 0.9.1232; `text.kama`, `comptime string EXT = "glb gltf";`, was refused on 0.9.1165, *"a `comptime` is a value
  the compiler bakes into read-only storage, which owns nothing"*, and builds on 0.9.1232. The build can read a kind's
  extensions through `kama query` (content-delivery-tool.md § Decided, 2026-12-19, question 19), which part 2's `Model`
  takes up.
- **KY-93** (KR-597, kama's `d03d6589`, 0.9.1229: a generic type's own constant stores into a field).
  `.scratch/ky93/own.kama` was refused on 0.9.1165, *"a value-producing `match` / variant construction here needs a
  typed assignment target"*, and prints *"empty true, outside 7"* on 0.9.1232. `Asset<K>`'s field default, its
  workaround, can go.
- **KY-94** (KR-602, kama's `e862f033`, 0.9.1231: an argument's case is typed by its parameter, wherever the call's
  result goes). `.scratch/ky94/arg.kama` was refused on 0.9.1165, *"cannot borrow a `Optional<int32>` as `ref
  Optional<string>`"*, and builds and runs on 0.9.1232, exit 0. `readManifest`'s cases need not bind each path first.

Ids are `KY-<n>` and are permanent. **Next id: KY-112**

| Id | Kind | Status | Summary |
|---|---|---|---|
| KY-2 | GAP | open | **No installable Android app.** *(Narrowed 2026-11-04: the Android target this entry first asked for shipped as kama KR-280 in 0.9.830.)* Re-checked here on 0.9.839: `kama build hello.kama --target aarch64-linux-android29` finds NDK r30 through `$ANDROID_NDK_HOME` and writes *"ELF 64-bit LSB pie executable, ARM aarch64 … for Android 29, built by NDK r30"*. kama's `docs/targets.md` says such a program runs under `adb shell`, which was not tried from here. `--target ANDROID` and an unversioned `aarch64-linux-android` are refused by design, the second naming the fix (*"names no Android API level … write `aarch64-linux-android29`"*). **What Meta Quest's native route still needs is an app the launcher starts:** an APK whose `NativeActivity` loads the `.so`, signed, with Meta's manifest entries, and `main` kept as the entry with the activity's lifecycle delivered as events. That is kama's KR-283, claimed by its Windows machine (this one) and ruled 2026-11-02; its next step is a ruling on `kama.json`'s shape (kama `6cac55c7`, 2026-11-03). kyoten's VR needs it ([design/xr.md](design/xr.md) question 4; KYR-32). Repro: a `println` hello built for `aarch64-linux-android29`; no APK step exists to try. Reproduced on 0.9.839, Windows 11, msys2 UCRT64, NDK `30.0.16248370`. Filed upstream as kama KR-280 (shipped) and KR-283 (open). |
| KY-3 | GAP | open | **No iOS target.** `--target IOS` is refused as `ANDROID` is. `aarch64-ios-none` transpiles and derives `OS_IOS`, so std's `OS_MACOS` declarations (`std::net`'s `ListenOptions`, for one) fall to their generic branch, and since a triple's components are the only flags, nothing names what macOS and iOS share. **Apple's own spelling, `arm64-apple-ios`, derives `ARCH_ARM64` and `OS_APPLE`**: neither `ARCH_AARCH64` nor `OS_IOS` holds, a trap for a triple copied from Xcode. A shippable build also needs Apple's clang and the iOS SDK (so a Mac), an app entered through `UIApplicationMain` with frames from `CADisplayLink` (the OS owns the loop, as the browser does on wasm), and a signed `.app` with a provisioning profile. `dlopen` is barred there, so kama's planned hot reload is desktop-only (kama `docs/ROADMAP_DETAIL.md` § the hot-reload library). Reproduced on 0.9.803, Windows 11, by transpiling only; a build needs a Mac. Filed upstream as kama KR-281, with the spelling trap as KR-279, which also covers `aarch64-apple-darwin` on macOS (`cd549777`). KR-281 is done on a Mac, after KR-279, which kama's Windows machine claimed on 2026-11-02 (`62322f93`). **The spelling trap is fixed** (KR-279, 0.9.807; re-checked here on 0.9.810): `--target arm64-apple-ios` is refused with *"target triple 'arm64-apple-ios' has a vendor (`apple`) in the middle, as clang spells it; kama's triple is <arch>-<os>-<abi> — write `aarch64-ios-none`"*, and `aarch64-ios-none` still transpiles. The iOS target itself (KR-281) is still open. **Re-checked on 0.9.839** (2026-11-04): unchanged. `--target IOS` is refused, `aarch64-ios-none` transpiles, and KR-281 is open and unclaimed. **Narrowed on 0.9.978** (2026-11-18, on the Mac): `aarch64-ios17.0-simulator` builds a program with Xcode 27.2 (KR-281 decision 2, 0.9.969), an unversioned triple is refused naming the versioned spelling, and `--target IOS` is still unknown. What stays open is an iOS app, entered through UIKit's loop, KR-281's next step. |
| KY-12 | GAP | open | **No job pool for CPU work, so a phase cannot hand out its parallel work cheaply.** *(Narrowed 2026-12-27, on 0.9.1232: the pool is built, and all three asks hold. `parallel_for` runs on it since 0.9.889 and `spawn job` hands it work that differs; this entry's own `@noheap` body, its clause now `chunks:`, checks and runs; and `scope { spawn job add(to: ref a); add(to: ref b); }` borrows two locals and runs (`.scratch/jpeg-threads/ky12/`). **What is left is work that outlives its `scope`:** `Job<int32> j = spawn job twice(n: 21);` is refused, *"a held job (`Job<R>`) is not built yet (KR-3)"*, its step 4, with KR-320, which keeps such work from delaying a frame's barrier. **Measured for KR-320,** 16 cores, `--release`: a phase of 64 pieces handed out once every 16.7 ms takes 1.2 ms at the median, 5.7 ms while an isolate decodes 33 JPEGs in a `parallel_for` of its own, and 6.7 ms run by its caller alone, so long work on the pool costs a frame nearly all of its parallel speed; the same decode on 4 isolates of its own leaves it at 1.2 ms. kyoten's need of both is [design/frame-phases.md](design/frame-phases.md) question 11. For the owner to relay. What follows is as it was filed.)* kyoten's frame runs the subsystems of a phase in parallel wherever their stated access does not conflict ([design/frame-phases.md](design/frame-phases.md) § Decided, question 5). That means handing out work several times a frame. `parallel_for` spawns and joins its isolates on every call: 0.15 ms at 1 worker, 1.34–1.38 ms at 16, and 1.83 ms at 20 (measured on 0.9.793, [research/kama-for-engines.md](research/kama-for-engines.md) § 1). That is too slow for a barrier per phase. kama has already ruled the answer: KR-3's decision 5, *"a sized job pool for CPU work whose jobs may not park"*, which is step 9 of the fiber plan, while KR-3's next step is 7 (kama `docs/ROADMAP.md:86`, `6cac55c7`). KR-255 waits on the same step. **The ask (the owner, 2026-11-04):** raise step 9's priority. In the owner's words: *"we likely will need to get kama to put the pool as high priority"*. When kyoten first needs it is frame-phases question 7. Re-checked on 0.9.840 (`0.9.840+g6cac55c7`): `lib/std/concurrent/` holds no pool. The per-call cost was not re-measured, because a kama session was busy on this machine. For the owner to relay; upstream it is KR-3 itself. **Extended 2026-11-04 (frame-phases question 6), on 0.9.845:** two more things the pool must do, or kyoten loses the compile-time proof where the performance is. **(1) Run borrowing work.** KR-3's decision 5 makes the pool's unit *"a `Sendable` job"* (kama `docs/design/fibers.md:285`), which is moved in, and a moved job cannot borrow the world's stores. kyoten's parallel work is proven by `scope` and `parallel_for` borrows, so the ask is that a `scope`'s children and a `parallel_for`'s workers run on the pool's threads, as Rayon's `scope` runs borrowing work on its pool. Otherwise kyoten could use the pool only through `UnsafePtr`. **(2) Hand out work without a heap allocation per call.** `@noheap fn void step(ref DynamicArray<int32> xs) { parallel_for (ref int32 e in xs, workers: cpuCount()) { e = e + 1; } }` is refused: *"heap allocation (parallel_for heaps a per-worker argument bundle) is forbidden here — this code is `@noheap`"*. The owner wants allocation up front, or at least very controlled (VISION, 2026-11-04, budgets), and `@noheap` is how kama proves a step keeps to it. **Ruled upstream 2026-11-05** in KR-3's pool brief (kama `09a59b39`), all three asks as kyoten put them: `parallel_for` and the new `spawn job` run on the pool and may borrow (decisions 1 and 2), a hand-out allocates nothing (the `@noheap` proof is in its build order, step 2), and the pool is next in kama's order. Open until it is built; kyoten's audit of the brief is [research/kr3-audit.md](research/kr3-audit.md). |
| KY-14 | GAP | open | **A boxed contract cannot be narrowed back to its concrete type, except an `Error`, and then only as a copy.** Type erasure itself works: with `type contract Column for resource { fn isize length(); }` and `type resource Store<T> implements Column { DynamicArray<T> items; … }`, a `DynamicArray<Owned<Column>> cols` holds `new Store::<Pos>.make()`, and `cols[0].length()` dispatches. The way back does not: `Optional<Store<Pos>> back = cols[0].as<Store<Pos>>();` is refused, *"`.as<T>()` applies to a boxed error (an `Owned<Error>`/`Shared<Error>` or a borrowed `Error`) — its static type isn't a poly-dispatch contract"*. On an `Error`, `.as<T>()` answers a copy and refuses a type that owns memory (kama `docs/SPEC.md:6986-6993`, xfail `as_downcast_uncopyable`), so a store could not come back even there. **Why kyoten cares:** storage whose component types are chosen at run time needs a typed way back from an erased column. That covers an archetype ECS (components option C), an editor's inspector, mods, and the project database loading a type the engine never named. Today it takes `UnsafePtr` and hand-rolled type ids, outside kama's checks. **The ask:** `.as<T>()` on any boxed contract, answering a borrow (`ref` or `const ref`) rather than a copy. Wanted whether or not kyoten picks option C (the owner, 2026-11-04). Reproduced on 0.9.845, Windows 11, msys2 UCRT64. Filed upstream as kama KR-314 (*read*, its row in kama `docs/ROADMAP.md`). For the owner to relay. **A second consumer, `@kama/graphics` (2026-12-16, rendering.md § Decided, the owner's entry on reaching what the glTF loader built):** a scene's objects are `Shared<Object3D>` and a mesh's material a `Shared<Material>`, so a node found by `getObjectByName` cannot be narrowed to the `Mesh` it is, nor its material to a `MeshStandardMaterial`, and a program cannot recolour what it found. three.js narrows by `isMesh`, Godot by a cast, Unity by `GetComponent`, Bevy by a typed query. The glTF loader's typed lists stand in for a loaded file until then. The same refusal on a `Shared` of a contract, reproduced on 0.9.1165, Linux (`.scratch/ky14/shared.kama`). |
| KY-15 | GAP | open | **Parallel tasks cannot take parts of a container chosen at run time by their index.** *(Narrowed 2026-12-04, on 0.9.1068: a container split in two at an index chosen at run time reaches two children of a `scope`, as the halves of `View.splitAt(index:)`, since 0.9.1062, kama `cf196e01`, KR-3 decision 17. `.scratch/s62/ky15view` adds 1 and 2 to the halves of a buffer split at 3 or 7, and `.scratch/s62/ky15cols` writes two columns of a `DynamicArray<DynamicArray<int32>>` from two children, each over its half's columns. What is still refused is this entry's own shape, a chosen element per task, and a third part needs a split of a half.)* With `DynamicArray<DynamicArray<Pos>> cols` holding two columns, `scope { spawn step(col: ref cols[0]); spawn step(col: ref cols[1]); }` is refused at both spawns: *"An element (`a[i]`) or a call result names no place a static disjointness rule can pin — split a buffer with `parallel_for` instead"*. That is by design (kama `docs/SPEC.md:7477-7480`), and `parallel_for` covers an even split of one buffer, not a chosen part per task. **Why kyoten cares:** a scheduler that decides at run time which columns, zones or chunks each task gets. That covers option C's columns, and also option B's groups when load or region picks them. **The ask:** a split whose parts are proven distinct when it runs, as Rust's `get_disjoint_mut` does for a slice, and whose parts are places a `spawn` may borrow. Safe, with the check at run time instead of compile time. Wanted whether or not kyoten picks option C (the owner, 2026-11-04). Reproduced on 0.9.845, Windows 11, msys2 UCRT64. Filed upstream as kama KR-315, and **ruled 2026-11-05** as decision 12 of KR-3's pool brief: a fixed set of `spawn`s over a contiguous container's elements, the indices checked distinct when the scope runs and trapping as `xs[i]` traps. Open until it is built ([research/kr3-audit.md](research/kr3-audit.md)). **Re-checked on 0.9.1068** (2026-12-04, `0.9.1068+g41baf742`): the repro is refused at both spawns with the same error. |
| KY-17 | GAP | open | **An `Arena`'s allocator is not `Sendable`, so a store drawn from an arena cannot be handed to a task.** `Arena zone = Arena.make(capacity: 4096)`, then two `FixedArray<int32, BumpAllocator>`s `a` and `b`, each built with `FixedArray.filledWithAllocator(allocator: zone.handle(), size: 16, value: 0)`, then `scope { spawn bump(xs: ref a); spawn bump(xs: ref b); }` for `fn void bump(ref FixedArray<int32, BumpAllocator> xs)`. Both spawns are refused: *"cannot spawn with `std::collections::FixedArray<int32, std::collections::BumpAllocator>` as the bundle — its type argument `std::collections::BumpAllocator` (for `A`) is not `Sendable` (`std::collections::BumpAllocator` does not declare `implements Sendable`)"*. A resource that holds such a store and declares `implements Sendable` is refused at that field too. A `parallel_for` over the same arena-backed store checks, so data-parallel work over an arena's store works. Only a task that is handed the store is refused. The refusal is sound: a `BumpAllocator` is a value holding a raw pointer to its arena's `offset` and bumps it without synchronization (kama `lib/std/collections/allocator.kama:41-62`), so two tasks allocating from one arena would race. **Why kyoten cares:** budgets are per element and per zone, allocated up front or in very controlled steps ([VISION.md](VISION.md), 2026-11-04). The natural shape is one arena per zone, sized from its budgets when the zone loads and released in O(1) when it unloads (`reset()`). Components question 1's probes run each prefab's table as its own task in a `scope`, so every table in a zone would need the arena ([design/components.md](design/components.md)). **The workaround:** each table takes one `GlobalAllocator` allocation at zone load, so a zone makes several controlled allocations instead of one. **The ask:** arena-backed storage that may cross into a task. Two shapes are possible. One is a `Sendable` bump allocator whose offset advances atomically. The other is a frozen handle, made after a zone's stores are built, that may only free (a no-op), which makes it `Sendable`, since a store sized at load never allocates again. Wanted whether or not kyoten keeps this storage shape (the owner, 2026-11-04). Reproduced on 0.9.850 (`0.9.850+g1af2a80d`), first seen on 0.9.845, Windows 11, msys2 UCRT64. **Filed upstream as kama KR-326** (2026-11-05), *"Verdict: scheduled, design first, with the question to the engine that reported it: which shape does its work need?"* **kyoten's answer (2026-11-05): both.** The frozen handle serves components question 1, where a zone's tables are sized at load and each table is its own task. The atomic bump serves components question 2, decided the same day: owned per-entity data and lists that spill, in resource chunks that grow inside a worker, and later question 9's world-store cells. **It is refused even under `parallel_for` once the chunk owns arena memory:** `type resource ItemChunk { DynamicArray<int32, BumpAllocator> overflow; … }`, eight of them built with `DynamicArray.withAllocator(allocator: zone.handle())` from one `Arena`, then `parallel_for (ref ItemChunk c in chunks, workers: 8) { c.step(); }` where `step` adds to `overflow`: *"cannot spawn with `ItemChunk` as a `parallel_for` element — `ItemChunk` does not declare `implements Sendable`"*, and it cannot declare it while it holds a `BumpAllocator`. Sound, since eight workers would bump one offset. So kind-4 data splits across workers only on the global heap today, outside the zone's budget. Reproduced on 0.9.852 (`0.9.852+g4b6d33d8`). The whole answer is in [research/kr3-audit.md](research/kr3-audit.md). For the owner to relay. |
| KY-18 | GAP | open | **An `immutable` type cannot hold an array, so a typed read-only asset cannot be shared across tasks.** `Shared<immutable T>` is kama's way for many isolates to read one large read-only value with no copy: *"`Shared<immutable T>` \| every isolate \| unbounded \| nothing can change"* (kama `docs/SPEC.md:7336`). But `type immutable value Clip { public InlineArray<float32>#(64) keys; public int32 n; … }` is refused: *"`immutable` type `Clip` has a mutable member `keys` of type `InlineArray<float32>#(64)` — every part of an `immutable` type must itself be deeply immutable (a primitive, `string`, `enum`, or another `immutable` type); it may not hold an `UnsafePtr`, an `Owned`/`Shared`/`Weak`, or a mutable collection"*. A `DynamicArray<float32>` in a `type immutable resource` is refused the same way. A `string` field works: a `type immutable resource Blob { string bytes; int32 n; … }`, shared to two spawned tasks, runs. So the only array an asset can share is untyped bytes. With KY-5 (two tasks cannot share a `const ref`), two tasks cannot read one mesh, animation clip or navmesh at once in safe kama. One `parallel_for` can: a `const ref` parameter captured by its workers is read by all of them. **Why kyoten cares:** a component holds an asset by handle, and the systems of several prefab tables read the same assets as separate tasks ([design/components.md](design/components.md) questions 1 and 2). **The ask:** an array inside an `immutable` type counts as immutable when its elements do. An `InlineArray` of scalars is the least, and kama already admits one among the fields that every isolate may share in a global allocator (`docs/SPEC.md:1226`). The rest is a frozen array, built once and then read-only, for sizes known only at load. Unity's blob assets are the precedent: *"immutable binary data… you can access them safely in parallel"*, with `BlobArray` for their arrays. **The owner, 2026-11-05:** "a general good thing for kama to have as a general systems language". Any program that shares large read-only tables across threads needs it. Reproduced on 0.9.850 (`0.9.850+g1af2a80d`), Windows 11, msys2 UCRT64. **KR-3's pool brief makes it more needed, not less (2026-11-05).** KR-288 (decision 10) lets a `scope`'s children share a `const ref`, which closes KY-5's half. But the held `Job<R>` (decision 3) takes a moved `Sendable` bundle and cannot borrow. A held job is how kyoten runs work that spans frames: a generator reading biome tables, a navmesh build reading level geometry, a streaming decode ([research/kr3-audit.md](research/kr3-audit.md)). Such a job can read shared data only through `Shared<immutable T>`. **Filed upstream as kama KR-329** (2026-11-05, `b6847d37`): scheduled, design first. **Held with KR-532's `const` arc** (`911adeaa`, 2026-12-17): it shares KR-544's question of what `immutable` closes, and kama's Linux box decides it once KR-544's rule lands in KR-532's step 2. **Still refused on 0.9.1232** (2026-12-24, a `type immutable resource Model` holding a `DynamicArray<float32>`, in the same words), and **kyoten's KYR-96 waits on it:** the render list's model shared with the platform rather than copied (content-delivery-tool question 45). |
| KY-21 | BUG | open | **A bounded list given more elements than it holds is reported as a type mismatch.** With `@generate(Serializable, Deserializable) type value Patrol { @field(default) public InlineDynamicArray<int32>#(4) stops = InlineDynamicArray.empty(); … }`, both `deserializeJsonBuffer::<Patrol>(src: "{\"stops\":[1,2,3,4,5]}")` and `mergeJsonBuffer` of the same into a `Patrol` fail with ``type mismatch at `stops[4]` ``. Refusing is right, and so is the path, but every element has the right type: the list is full. **Why kyoten cares:** a record's bounded lists are components question 2's kind 2, and agents and designers write the records ([design/components.md](design/components.md) question 5). An error that names the wrong cause sends the reader to the wrong fix. **The ask:** a kind of its own, such as ``too many elements at `stops[4]`: holds 4``. Reproduced on 0.9.854 (`0.9.854+ga65f0c41`), Windows 11, msys2 UCRT64. **Filed upstream as kama KR-334** (`b638449b`, 2026-11-05), open. |
| KY-22 | GAP | open | **Nothing bounds a program's stack, so a chain of frames that each pass a frame guard overruns the stack at run time, and on Windows the guard cannot be set at all.** kama states each stack: 8 MiB on a 64-bit native target, 2 MiB on 32-bit, 256 KiB on wasm (kama `docs/SPEC.md` § The stack). The only check a project can make is the C compiler's per-frame one, which friendly-fire-department sets in its manifest as `-Wframe-larger-than=32768 -Werror=frame-larger-than`. **The repro:** ten functions `l0` to `l9`, each `fn int32 lN(int32 k) { InlineArray<int32>#(7000) xs = [0; 7000]; xs[k] = N; return xs[k] + lN+1(k: k); }` (28,000 B, under the guard), called in a chain from `main`, with those `cflags` in `kama.json`. `kama check` is clean. The native build passes the guard and prints `sum 45`. `kama build --target WASM` passes it too, and under node fails with *"Stack overflow detected. You can try increasing -sSTACK_SIZE (currently set to 262144)"*, then `RuntimeError: memory access out of bounds` in `frames__kF_main__l9`. **On Windows the guard cannot be used.** `import { std::fs::readText }` and one call stop the build with *"stack frame size (65688) exceeds limit (32768) in 'kama__open'"*, and 65,624 in `kama__wpath_long`. kama keeps those frames deliberately, and its `docs/platforms/windows.md` says a guard below ~132 KB cannot be set on the Windows arm of a project that imports `std::fs`. So friendly-fire-department's Windows arm has no guard, and the-mallow-man wrote `tools/check-frames` to run it there. **Why kyoten cares:** every kyoten game ships on the web, where the stack is 256 KiB (friendly-fire-department chose 64 KiB), and what overruns it is a chain of systems, engine modules and kama's own calls, not one frame. A program that passes on desktop fails in the browser, at run time, on a path someone happens to take ([design/components.md](design/components.md) question 6, choice 5). **The ask:** kama computes the worst-case stack of each entry point from the call graph: `main`, each isolate, each `parallel_for` worker, and later each pool job. It counts its own runtime's frames, and reports a program whose bound exceeds the stack it states for the target, with the chain that does, as `@noheap` reports a chain. A recursion leaves the bound unknown, which is KR-79's *no recursion*. kama's KR-79 (declared reachability properties) already names *"no recursion (bounded stack …)"*, and kama's `windows.md` names *"a computed stack bound (KR-79)"*. This asks for the number on top of that property. friendly-fire-department asks the same in its own KG-41, as *"WANTED, NOT BLOCKING"*. The owner (2026-11-05): "you can file a KAMA GAP and we can let kama determine". Reproduced on 0.9.854 (`0.9.854+ga65f0c41`), Windows 11, msys2 UCRT64 (clang), emsdk 6.0.13, node 24.21. **Filed upstream as kama KR-336** (`bc58aa81`, 2026-11-07), *"A computed stack bound per entry point"*, unscoped, waiting on KR-79's design pass. **The owner asks kama to schedule it** (2026-12-08, for the owner to relay): kyoten's guard is now 64 KiB per frame, a quarter of the 256 KiB web stack the engine pins (design/components.md § Decided, 2026-12-08), chosen for the developers who will build on kyoten, so four frames at the guard fill the stack where eight did, and the computed bound is the check that lets the guard stay roomy. Still unclaimed on kama's `dev` at `25b5daac` (0.9.1091), its ROADMAP row's owner column empty. |
| KY-28 | GAP | open | **A manifest cannot run a generator before analysis, so a project whose sources import generated code fails on a fresh clone.** kyoten generates part of each game's kama from its records (components question 1), and on 2026-11-07 the owner decided the output is not committed. A game's own sources import the generated module (`import { game::gen::World }`), so until a tool has written it, `kama check`, `kama build`, `kama run`, `kama query` and the language server all fail. The probe is a package with modules `towers`, `player` and `gen`, where `gen` is listed in `kama.json`. With `src/gen` removed, as git leaves it on a fresh clone, `kama check kama.json` exits 1 with *"cannot resolve module 'game::gen'"*; restored, it reports *"kama.json OK (5 units analyzed)"*. None of the manifest keys `docs/packages.md` lists runs a step first, and kama's roadmap has no row for one (both read at `7a6b04f5`). Prior art: Cargo runs a package's `build.rs` before compiling it, writing into `OUT_DIR`; Go's `go generate` is run by hand and its output committed *(general knowledge)*. **The ask:** a manifest entry naming a step (a kama program, such as a workspace member under `tools/`, so it needs no shell) that kama runs before analysis, with its inputs and its output module declared. Then kama can skip it when nothing changed, and `kama query` and the language server see its output. The spelling is kama's to design. The owner (2026-11-07): "That does sound like a good general purpose tool for kama so yes you can file that as a gap". Reproduced on 0.9.857 (`0.9.857+g9148d6bf`), Windows 11, msys2 UCRT64. **Filed upstream as kama KR-338** (`bc58aa81`, 2026-11-07), *"A manifest step that generates code before analysis"*, scheduled with its design first. Still fails on 0.9.867, where KY-29's fix now says what is missing: *"./kama.json lists `game::gen`, but its folder src/gen does not exist — a listed module resolves once a `.kama` file is there, so if a tool generates it, run that first"*. |
| KY-31 | GAP | open | **std's JSON reader takes no comments.** *(Narrowed twice on 2026-11-07. On 0.9.867 kama `2560dd06` ruled that `kama.json` stays strict JSON and gave every manifest parse error a line and column. Then `8116f5f0` took the comments out of `docs/packages.md`'s examples; on 0.9.872 none is left in a ```` ```json ```` block.)* **What is left:** std's `JsonDeserializer` refuses a `//` comment, a `/* */` comment and a trailing comma, each as *"malformed input"*, with only its `make` and `strict` constructors. kama has filed it as KR-339, *"A JSON reader that takes comments, for hand-written files"*, scheduled with its design first. **Why kyoten cares:** kyoten's records are hand-written strict JSON with a `note` field in place of comments (components question 8 part b), so this would only widen a choice. Reproduced on 0.9.867 (`0.9.867+g2560dd06`), Windows 11, msys2 UCRT64. Upstream as KR-339. |
| KY-58 | GAP | open | **An object held in a `Shared` cannot reach its own handle, so a parent cannot give a child a `Weak` link back to itself from a method.** `@kama/graphics`' scene graph holds its nodes through `Shared` with a `Weak` link to the parent (kyoten's rendering.md § Decided, the design pass's area 1, item 3), and three.js spells adding a child `scene.add(cube)`, a method of the parent. Inside that method `this` is the object, never the `Shared` that holds it, and nothing reaches one: `.scratch/ky58/` (`type resource Node` with `public fn void add(Shared<Node> child) { Weak<Node> me = this.downgrade(); … }`) is refused on 0.9.956 (`0.9.956+gdf5a6edf`) with *"`ky58::Node` has no method `downgrade`"*. Other languages give one: C++'s `enable_shared_from_this` (`weak_from_this()`), Rust's `Rc::new_cyclic` (the value is built holding a `Weak` to its own box), Swift's `self` (a class value is its reference). **Worked around in `@kama/graphics`' GFX-1 part 2** (`.scratch/gfx1-part2/sketch/`): each node owns a small `Shared` part holding its children and world matrix, made in its ctor, and a child's parent link is a `Weak` to that part. It costs an allocation and an indirection a node, and `parent()` cannot hand back the parent node itself, since the part does not know which `Shared` holds its owner. Wanted: a way for a method of a `Shared`-held object to reach a `Weak` (or `Shared`) of its holder, refused where the object is not held by one. Filed upstream as kama KR-395 (`b39fbaab`, 2026-11-15); refused unchanged on 0.9.960, and on 0.9.1136 (`0.9.1136+g856223c0`, 2026-12-13: *"`Node` has no method `downgrade`"*). **A second consumer** (rendering.md § Decided, 2026-12-13): three.js's `getObjectByName` checks the node itself first and returns `this`, so `@kama/graphics`' searches only a node's children until KR-395 lands, still in kama's QUEUED, "scheduled, design first", on its `dev` of 2026-12-13 (7f9c5a4b). **Moving on kama's `dev` at `31c2176e`** (fetched 2026-12-14): KR-395 is claimed, briefed and ruled, D1 to D8 as recommended, as a `shared fn`, a method whose receiver is the `Shared` holding its object (Rust's `self: &Rc<Self>`); its next step comes after KR-531, whose rule a `shared const fn`'s handle follows. **Its step 1 is on kama's `dev`** (fetched 2026-12-16): *"A `shared fn` receives the `Shared` holding its object (KR-395 step 1, 0.9.1174)"* (`027b8f77`), steps 2 and 3 claimed; kyoten's pin, 0.9.1165, is below it, so the repro is re-run and `getObjectByName`'s check of the node itself built at the bump that carries it. |
| KY-87 | GAP | open | **A build's bytes change with the line a trap is written on, in release too, and nothing leaves the lines out: a web-size record moves when a comment is added.** kama's SPEC says it on purpose (`docs/SPEC.md`, the clean trap, read at `856223c0`): a panic writes its "message + `file:line` to stderr", and "Every trap names the same location", "in every build". So each trap site carries its line as a constant, and the binary each file's name. **The repro:** `fn int32 pick(const ref DynamicArray<int32> xs, isize at) { return xs[at]; }`, called with an index only the run knows, built `--release --target WASM` and run past the array's end, prints `kama: panic: DynamicArray index out of bounds (lines.kama:3)`. The same file with a comment and a blank line above it builds to a wasm of the same 9,479 B with one byte changed, `(i32.const 3)` now `(i32.const 5)`, and the same JS (`.scratch/ky87/lines.kama` and `lines_moved.kama`, each built as `w/lines.kama`). `--no-line` changes nothing there, being the C's `#line`. **Where kyoten meets it:** every web-size record, held to the byte after brotli. `@kama/graphics`' cube is 377 B more at kama-graphics 28ef7de, on 0.9.1136 and on 0.9.1126, for code the cube never calls: before brotli its wasm is the same 580,801 B, every function and data segment the size it was (a `--profiling-funcs` build of each), and 166 bytes differ, 67 line constants and one string, `@kama/graphics/geometry.kama:539` now `:579`, 75 lines having been added above and among code the cube runs. On 0.9.1152 the same change is 13 B less. At kama-graphics 87e97f2 (2026-12-16, on 0.9.1126), moving the library's two copies of its stderr line into one internal module, eight lines fewer above code the cube runs, made the cube's web code 408 B more, 207,433 B to 207,841 B: its raw wasm was the same 610,135 B and its C differed in `#line` alone, and the same tree with eight comment lines put back measured 207,433 B to the byte. So an edit that changes no code a game runs moves a record by some hundreds of bytes either way, each move takes a written reason, and a real change of that size is told from it only by the two builds compared function by function. A player's download carries the lines and the file names too, 53 `file:line` strings in the cube's wasm. **The ask,** kama's to rule: a release build's switch that leaves each trap's source line out, or says it as one number a file kept beside the build maps back, as a symbol file does; or the ruling that the lines stay in every build, and then kyoten's records are read with that noise. Reproduced on 0.9.1152 (`0.9.1152+g7f9c5a4b`), Linux, emcc 7.0.4: `.scratch/ky87/run.sh`, which builds both, counts the bytes that differ and runs each past the array's end, the second printing `(lines.kama:5)`. **Filed upstream as kama KR-548** (`14798b95`, 2026-12-16), claimed by kama's Windows box for its brief and build (`8560dc86`). **Briefed** (`f468089d`, 2026-12-17, measured on 0.9.1183): a release build's trap locations cost 0.9% and 3.5% of two programs' wasm, and are all an edit changing no code can move; its recommendation is that the lines stay by default, and that a program may leave them out of its release builds with `release.locations: false`, as Rust and the kernel spell it. **Ruled** as recommended (`f51add50`, 2026-12-18) and **built** in 0.9.1218 (`4b2d1edb`): the root manifest's `"release": { "locations": false }`, or a target entry's, leaves every site's location out of that target's release builds, std's included, a trap printing its message alone, and a debug build keeps them; kama's `tools/check-release-locations.sh` holds that two lines added above the code change no byte, natively and on wasm. It stays open here until a pin past 0.9.1218 takes it, read on the Linux box on 2026-12-19 from kama's `dev`, not yet tried. |
| KY-88 | GAP | open | **A `Shared` cannot say whether it is the last handle, so a graph of `Shared` nodes is freed by recursion, a level of the stack a node, and a long chain overflows it.** Letting a node's last handle go runs its destructor, which lets its own handles go, which runs the next node's, and so on down the chain. `.scratch/ky88/chain.kama` (`type resource Link { Optional<Shared<Link>> next; }`, a chain of n made in a block and let go at its end) on 0.9.1165 (`0.9.1165+gab82a732`), Linux, an 8 MiB stack: the debug build frees 30,000 links and dies of SIGSEGV at 100,000 (exit 139), the release build frees 300,000 and dies at 1,000,000. The web's stack is far smaller: `@kama/graphics`' node graph, freed the same way, overflowed at about 3,250 nodes on its debug web build (*"Stack overflow! Stack cookie has been overwritten"*) and about 7,800 on release (*"Maximum call stack size exceeded"*). **Rust's answer is `Rc::into_inner`** (stable since 1.70): *"Returns the inner value, if the `Rc` has exactly one strong reference. Otherwise, [`None`] is returned and the `Rc` is dropped"*, and *"If `Rc::into_inner` is called on every clone of this `Rc`, it is guaranteed that exactly one of the calls returns the inner value"*. `Arc::into_inner`'s own example is this gap: *"Dropping a long `LinkedList<T>` relying on the destructor of `Arc` can cause a stack overflow. To prevent this, we can provide a manual `Drop` implementation that does the destruction in a loop"*, `while let Some(arc_node) = link.take() { if let Some(Node(_value, next)) = Arc::into_inner(arc_node) { link = next; } }` (`library/alloc/src/rcs/rc.rs` and `arc.rs`, read at rust-lang/rust `2c3183f9ce`). kama's std already gives `Locked` and `ReadWriteLocked` the same call, `intoInner` (KR-262, `std/concurrent/locked.kama`: *"the handle whose release is the LAST gets `Some`, any other `None`"*), and `Shared` keeps its strong count in its `Ctrl` but offers neither that nor the count. **Worked around in `@kama/graphics`** (kyoten's rendering.md § Decided, 2026-12-16, part 1): a node's destructor frees its graph from a to-do list, and for each handle taken off it, downgrades it to a `Weak`, swaps the node's own handles out into locals, lets the handle go and asks the `Weak` to upgrade: `None` says the node went, and its handles join the list; `Some` says another holder keeps it, and its handles are swapped back. It costs a `Weak` made and dropped and two swaps a node, a `friend` grant on each type, and a reader's patience. **The ask:** `Shared.intoInner()`, as `Locked`'s, `Some` to the last strong handle and `None` to any other, so that loop is Rust's three lines. For the owner to relay. |
| KY-89 | BUG | open | **`kama check` passes a `match` on a field of a value a call returns, and the C compiler refuses it.** `.scratch/ky89/field.kama`: `type value Holder { public Optional<int64> target; … }`, `fn Holder made()`, then `int64 t = match (made().target) { case Some(value: v): v; case None: -1; };`. `kama check` says *"OK (1 unit analyzed)"*, and `kama build` stops in clang: *"field.kama:12:56: error: cannot take the address of an rvalue of type 'kama__Optional__kama_of__int64__kama_end'"*. The borrowing `match` takes its subject's address, and a field of a temporary has none. `.scratch/ky89/call.kama`, `match (given())` on the call's own `Optional<int64>`, builds and prints 7, so a call's result is made a place and a field of one is not. **Where kyoten met it:** `@kama/graphics`' glTF loader, `match (json.viewAt(at: i).target)`, the JSON view returned by value (kyoten's rendering.md § Decided, 2026-12-17, GFX-2's step 1d's fourth part); binding the field to a local first builds. **The ask:** either the match makes the field's temporary a place, as it does a call's result, or `kama check` refuses it, naming the local to bind, as AGENTS.md's *"The subject must be a local — bind a call's result first"* would have it; a check that passes what the C compiler refuses is the bug. Reproduced on 0.9.1165 (`0.9.1165+gab82a732`) and on `dev`'s 0.9.1179 (`911adeaa`), Linux. kama's ROADMAP_DETAIL § 4 names a nearer case, a temporary passed to a contract-typed parameter, *"takes the address of an rvalue in the emitted C — a bug, its own row"*; this is another shape of it. For the owner to relay. |
| KY-90 | GAP | open | **std's JSON reader cannot say which keys it skipped: a lenient read drops a key no field claims without a word, and a strict one refuses the whole document at the first.** `.scratch/ky90/unknown.kama`: `@generate(Deserializable) type value Material { @field public float64 metalness = 0.0; @field(default) public float64 roughness = 1.0; }`, read from `{"metalness": 0.5, "roughnes": 0.25}`, its author's `roughness` misspelt. `deserializeJsonBuffer::<Material>(src: …, strict: false)` gives a `Material` whose roughness is *"1"*, its default, and nothing says `roughnes` was skipped; `strict: true` gives *"unknown field `roughnes`"* and no `Material`. The reader knows each skipped key's path: `.scratch/ky90/nested.kama`'s strict read names *"unknown field `materials[1].pbrMetallicRoughness.roughnesFactor`"*, and a lenient one drops it in `unknownField()`, which skips the value (std's `json.kama:639`). **Where kyoten met it:** `@kama/graphics`' glTF loader reads a file through `deserializeJsonBuffer::<GltfJson>(src: …, strict: false)`, as a glTF reader must, since a file may carry an extension's members and a newer minor version's. glTF-Validator names each member glTF does not define, `UNEXPECTED_PROPERTY`, a Warning (its `main` at 40a561d, `checkMembers` in `lib/src/utils.dart`), and the owner decided on 2026-12-17 that the loader names it by default, through kama's reader, as it names every other Warning (kyoten's rendering.md § Decided). No peer loader names one: three.js r187, Godot, glTFast, gltf-rs and cgltf each skip such a key unread. **The ask:** an opt-in third setting of the reader, lenient and reporting: each key no field claims skipped as `strict: false` skips it, and its path handed back after the read, in the document's order, every existing caller unchanged. Rust has the same add-on over any serde `Deserializer`, `serde_ignored` (dtolnay/serde-ignored at `4c888acd5b`, its README: *"invokes a callback on every ignored field. You can use this to warn users about extraneous keys in a config file"*), which Cargo depends on (its `Cargo.toml` at `b3cdfc1da6`). The strict error's dotted path serves, or a JSON pointer (RFC 6901), `/materials/1/pbrMetallicRoughness/roughnesFactor`, which glTF-Validator's report gives. Reproduced on 0.9.1165 (`0.9.1165+gab82a732`), Linux; `dev`'s reader at `15dcd599` (0.9.1184) has the same `unknownField()`. **Filed upstream as kama KR-595** (`ab86e823`, 2026-12-19), measured there on 0.9.1222 with this entry's `roughnes`: scheduled, design first, beside KR-339, which widens the same reader setting, with Rust's `serde_ignored`, Jackson's `handleUnknownProperty` and .NET's `[JsonExtensionData]` as its precedents; read on the Linux box on 2026-12-20 from kama's `dev`. |
| KY-95 | BUG | open | **A module a dependency does not list is reported as the dependency not installed.** `.scratch/ky95/`: `app` depends on `@x/lib` by path and is installed (`kama pkg install app/kama.json`, `app/.kama/deps/@x/lib` there), and imports `lib::missing::one`, a module `lib` does not list. `kama check app/kama.json` says *"cannot resolve module 'lib::missing'"*, then *"note: app/kama.json declares `lib`, but it is not installed — run `kama pkg install app/kama.json`"*. Installing again changes nothing, and `lib::one` resolves. Found adding `@kama/image`'s `image::header`, a test importing it before the folder was listed. Reproduced on 0.9.1165 and 0.9.1179. kama's `dev` at `94f35abb` still prints the note wherever the dependency is declared and its link is not dangling (`src/kama.driver.cpp`, the `prod` branch). It never asks whether the missing piece is a module, as it does for the project's own (*"lists `%s`, but its folder … does not exist"*). Wanted: a note naming the module the dependency does not list. |
| KY-96 | GAP | open | **A web build's `preloadFiles` packs a folder whole, and nothing packs only the files of one kind inside it: emcc's `--exclude-file`, which kama hands its packager, matches folders as well as files, against their full paths.** `.scratch/ky96/`: a project whose `content/` holds `a.records.json`, `levels/b.records.json` and `models/crate.glb` (200,000 B), its `"preloadFiles": ["content@/ky96/content"]`, built `--target WASM` and run under node, packs all three, a 200,030 B `.data`: *"records true, nested records true, model true"*. `"ldflags": ["--exclude-file", "*.glb"]` leaves the model out, a 30 B `.data`, *"model false"*, since kama's driver hands each `--exclude-file` to emscripten's packager as `--exclude` (`src/kama.driver.cpp`, `22cfb208`, 0.9.1081), which `docs/targets.md` does not name. But a build cannot pack the records alone, whatever else sits beside them: `["--exclude-file", "*", "--exclude-file", "!*.records.json"]` fails, *"file_packager: error: Nothing to do!"*, because the packager's `should_ignore` matches each pattern with `fnmatch` against a full path, the folder `preloadFiles` names and each folder under it as well as each file (`tools/file_packager.py`, `should_ignore` and `add`, emsdk 7.0.4), so `*` skips the content folder itself; and `*.*` would match every path below a folder whose name holds a dot anywhere above it. **Where kyoten met it:** kyoten's web build fetches each asset file from the asset host by its hash, as it is asked for, and a game's content folder holds its records and its asset files side by side ([design/content-delivery-tool.md](design/content-delivery-tool.md) § Decided, 2026-12-20, question 27, and 2026-12-19, question 20), so a `.data` holding the folder whole would have a player download each asset file twice. **The ask:** a way for `preloadFiles` to pack only the files a pattern names inside a folder, such as an include, or an exclude matched against files alone by their path inside the folder; and `--exclude-file` named in `docs/targets.md`. Reproduced on 0.9.1165 (`0.9.1165+gab82a732`, kyoten's pin) and 0.9.1232 (`0.9.1232+g94f35abb`), Windows 11, msys2 UCRT64, emsdk 7.0.4. For the owner to relay. |
| KY-97 | BUG | worked-around | **A named `Shared` of a contract stored with `give` through a `ref` method's place is refused as a give out of a field, on 0.9.1232 alone.** `.scratch/ky97/`: a `type resource Holder` keeps a `Shared<Look>`, `Look` a `type contract … for resource`, and a `Shared<Red>`, `Red` implementing it, each behind a `public fn ref …Mut()`. `h.redMut() = give r2;` stores a named `Shared<Red>`, and `h.lookMut() = give l2;`, a named `Shared<Look>`, is refused at its place: *"cannot `give` out of a field/element — it would leave the owner holding a moved-from value; `replace(place: …, with: …)` from `std::memory` hands it out"*. `l2` is a local, so there is no field to give out of. A call's result is stored, `h.lookMut() = new Red.make(v: 7);` and a function handing its parameter back alike, and `replace` is refused too, a `ref` parameter naming a smart pointer. Reproduced on 0.9.1232 (`94f35abb`), kyoten's pin, Linux. 0.9.1126 builds it, and so does kama's `dev` at 0.9.1332 (`9de9525c`), each running it to *"sum 75"*, so it is fixed upstream, not on the pin. **Found** moving `@kama/graphics`' own pin to 0.9.1232 (rendering.md § Decided, 2026-12-25): its tests' `setStandIn` stores a renderer's stand-in, a `Shared<Material>`, through `standInMut()`. **Worked around** there by handing it through a function, `handedOn`, whose result is moved in; it goes at the bump past it. |
| KY-98 | BUG | open | **A build deletes files of the user's that stand beside its output: `<output>.c` in a release build and `<output>.gen.h` in any, with no word.** `.scratch/ky98/`: a program that imports `std::time::monotonicNow`, so of two units or more, with a `thing.c` and a `thing.gen.h` of its own beside its `kama.json`. `kama build kama.json -o thing` leaves `thing.c` and removes `thing.gen.h`; `kama build kama.json --release -o thing` removes both, and so does a loose build of `src/main.kama`. A program of one unit removes neither. A release build folds its units into one C file at the output's folder and name, written over whatever is there and removed after the link (`src/kama.driver.cpp:19902-19903`, read at `b6fd6567a`), and the parts' shared header is written and removed the same way (`:9923-9935`). **Why kyoten cares:** a probe's C source beside its kama program is this project's own habit, and one was lost to it on 2026-12-26 (rebuilt, uncommitted scratch); a package with a C seam named as its program would lose a source file. **The ask:** generated files in `.kama-cache` or under a name of kama's own, or a build that refuses to write over a file it did not write, as `kamaWroteHeader` already tells for the host header. Reproduced on 0.9.1232 (`0.9.1232+g94f35abb`), Linux. Until then: no source file named as the output beside it. |
| KY-99 | GAP | open | **A by-value `foreach` over a `DynamicArray` of a move-only element is refused as if the array had no iterator.** `.scratch/ky99/repro.kama`: `Arrival` is an enum one of whose cases holds a `type resource Box`, so it is move-only, and `foreach (Arrival a in got)` over a `DynamicArray<Arrival>` is refused: *"`foreach` over `std::collections::DynamicArray<Arrival>` needs a nullary `iterator()`, or a nullary `next()` returning `Optional<T>`"*. The array has one, `iterator() when [T: Copyable<T>]` (`lib/std/collections/dynamic_array.kama:298`), whose comment says a move-only element is borrowed instead; the refusal names neither the constraint nor the borrow. With a `string` in that case instead, the same loop is accepted, so the loop reads as broken by its payload. `borrow.kama`, `foreach (ref Arrival a in got)`, and `works.kama`, each element popped, are accepted. Found probing c6's loader thread (the 104th session), where a typed arrival carries a `Model`. **The ask:** the refusal says the element's type is not `Copyable`, and names the two spellings that take a move-only element, the borrow and a pop. Reproduced on 0.9.1232 (kyoten's pin) and 0.9.1340 (`24d34241`), Windows 11, msys2 UCRT64. kama's KR-740, claimed there 2026-12-26. |
| KY-100 | GAP | open | **Checking or building a program takes about 30 ms for each generic type it names, so a small game's front end takes minutes.** `.scratch/ky100/gen.py` writes projects whose `n` value types each go in a `DynamicArray` of their own, one `add` and one `length()` called. Alone on a Windows 11 desktop, `kama check` takes 1 s for 5 and 3 s for 100; ten at once, 1.0 s for 5, 6.2 s for 100 and 11.6 s for 200 with 200 files beside them. 1,600 types with no generic among them take 4 s, and 400 more files add about 3.5 s, so it is neither the lines nor the files. A kyoten game names thousands: a fixture game of 1,829 lines (`tools/kyoten/tests/fixtures/physical`) becomes 193,148 lines of C with 3,978 structs of generics, and the hello cube, one spinning cube, checks in 112 s alone, 111 of them one core's processor time, 749 MB at its peak. A stack sampled 28 times over the fixture's check was in `emitGenericTypeInst`, writing an instance's every method, in 17, below it mostly name lookups and copies: `ScopedClassHome` copies the whole `NsCtx` twice a use, and `unimportedFuncKey` and `siblingPrivateKey` walk every file's context for one name. It is no regression, 0.9.1136, 0.9.1232 and 0.9.1323 within 15 % of each other on the arrays: kyoten's games name more of them than they did. It is a large part of kyoten's CI, where every build and check runs it whole, `kama check` on the engine and its tests going from 243 s to 1,088 in two weeks on GitHub's macOS runner, and it is what a game's author waits on after each edit. **The ask:** a generic's method checked once, as its template is, and written for an instance only where something calls it, as C++, Rust and Zig do; and an unchanged unit's analysis kept between builds, as the C objects are in `.kama-cache/`. Reproduced on 0.9.1232 (kyoten's pin) and 0.9.1323 (`1157305f`), Windows 11, msys2 UCRT64. **kama's KR-767** (read on its `dev`, `443b65dd`, 2026-12-28): the same case, claimed and its decisions ruled, `kama check` a fifth faster since 0.9.1369. |
| KY-101 | GAP | open | **A program nothing changed in is analyzed, written to C and linked again by every `kama build` and `kama run`, a built page cannot be opened again, and a package's C is compiled once for each project that uses it.** On the fixture game `tools/kyoten/tests/fixtures/physical`, two units running at once, a second `kyoten run` with no file changed took 133 s: 118 of them kama's, and about 2 the game itself. `.scratch/ky101/`, on KY-100's project of 100 arrays (`.scratch/ky100/proj/i100f0`), on a loaded machine: a first `kama build` 13.0 s, a second 5.2, a third 3.7, `kama run` 6.8, and the program alone 0.2. Three parts. (1) `.kama-cache/` keeps a debug build's C objects, but nothing says the program itself is up to date, so the front end (KY-100) and the link run each time; a release build keeps nothing. (2) `kama run` deletes the native program it built, and a page's run is linked into the page (`kama run --target WASM` adds a JS of kama's own to the build), so a page built once cannot be opened in a second browser, or with a second set of arguments, without building it again: kyoten's `browser` tests open 8 pages 26 times and build 26. (3) 262 of that game's 460 objects are its packages' vendored C, 205 of them SDL 3's, and each project compiles its own, the cache standing beside the output and its stamps naming the project's absolute paths. Two builds of the one game, at two output paths, made all 262 the same to the byte and each compiled them. **What peers do:** Cargo runs a program whose inputs' fingerprints are unchanged with no compile, and `CARGO_TARGET_DIR` shares dependencies' objects between projects; Go keeps one build cache for the machine, a package compiled once for every program; Zig keeps a global cache beside the project's; Ninja and MSBuild link nothing whose inputs are older. **The ask:** a build whose sources, manifests, flags and compiler are those of the last one ends at once, saying so; a page built once run again in any browser with any arguments; a package's C objects kept once a machine, keyed by their contents and flags. Until then kyoten builds a game once with `-o` and runs that program for each case natively, since a native game reads its content as it starts (web-and-native.md § Decided, 2026-12-27); the pages have no such way. Reproduced on 0.9.1232 (kyoten's pin), Windows 11, msys2 UCRT64. **kama's KR-768** (read on its `dev`, `443b65dd`, 2026-12-28): the same three, filed with its brief, not claimed. |
| KY-102 | GAP | open | **A web build compiles every C file of the program one after another and keeps none, so a small change costs the whole build again.** `.scratch/ky102/repro/gen.py` writes a project of `n` small files, and `measure.sh` times a debug build of 60, 66 C files with std's. On the Linux box, 16 cores, beside other work: natively 8.6 s the first time, 3.3 s again with nothing changed and 2.8 s with one file edited; with `--target WASM`, 25.6 s, 24.6 s and 26.7 s. The driver hands emcc all the files in one command, which compiles them in turn (`ccInputs.size() < 2 \|\| wasm \|\| isZig(compiler)` sets one job, `src/kama.driver.cpp`), giving emcc's Python startup as the reason, and only the per-file path keeps objects in `.kama-cache/`. **Measured against that reason:** the same builds through a stand-in `emcc` that compiles each file by its own emcc, ten at a time, and keeps each object by its content (`.scratch/ky102/bin/emcc`) take 6.4 s, 2.2 s and 2.6 s, front end included. On a real program, `@kama/graphics`' tests, 197 C files: about 250 s in one command, 26 s ten at a time, under 1 s with every object kept. **What it costs kyoten:** `kama run --target WASM` builds again before it opens the browser, which KY-101 asks an end to, so each debug browser leg of a gate pays the build twice, and `@kama/graphics`' passed 300 s on a busy machine; its gate now gives a run the seconds its build took beside them. `@kama/audio`'s tests are 116 s a build on the Mac mini, built ten times a gate in debug, and on CI's Mac nine of those ten runs passed 300 s (2026-12-31). A game's author on the web, kyoten's first platform, waits for it at each edit, beside KY-100's front end. **The ask:** a wasm debug build's files compiled each on its own over the `-j` pool, and kept, as a native one's are. KY-101 asks that an unchanged build end at once and that a package's C be compiled once a machine; this is the web's half of what the native build has already. Filed as kama's KR-782 (2026-12-28, its `bfbca74f`). Reproduced on 0.9.1232 (kyoten's pin), Linux, emcc 7.0.4; the rule is unchanged at 0.9.1410's source (`f634e763`). |
| KY-103 | GAP | worked-around | **A unary operator cannot be written on a type that holds a `Shared` and hands it on, since it has no form that takes its operand by value.** `.scratch/ky103/unary.kama`: a `Copyable(bare: copy)` `Node` over a `Shared<Leaf>`, whose `operator-()` returns a new `Node` on a copy of the same handle. kama 0.9.1232 takes it, and 0.9.1370 (`443b65dd`) refuses the copy, an operator reading `this` as a `const fn` does and a copy out of a `const` place staying read-only. SPEC's answer is the free form, "which takes both operands by value (`T operator+(T a, T b)`)", and it serves a binary operator, as the same file's `operator+` shows. Arity picks the form, so one operand is always the method form on `this`, and `-x`, `!x` and `~x` have no way out. **Met by** `@kama/graphics`' shader nodes, whose 33 operators build an expression graph out of shared nodes: 31 are written free, and `-x` on `FloatNode` and `Vec3Node` reaches its node through `cast<UnsafePtr<FloatNode>>(addr(of: this))` in an `unsafe` operator, a stopgap this replaces. **Wanted:** a unary operator that takes its operand by value, spelled so it cannot be read as the binary method form. |
| KY-104 | BUG | worked-around | **A `const` handle of a contract or a base, copied from an element of a `const` array, passes `kama check` and does not compile as C.** `.scratch/ky104/widen.kama`: with `const ref DynamicArray<Shared<Leaf>> all`, `const Shared<Named> n = copy all[0];` builds and runs on 0.9.1232, and on 0.9.1370 (`443b65dd`) clang refuses the C: "passing 'const …Shared…Leaf… *' to parameter of type '…Shared…Leaf… *'", the widening calling `derefMut` on the place the new `const ref T operator[]` hands out. With no widening (`same.kama`), or the element named first (`twostep.kama`: `const Shared<Leaf> leaf = copy all[0]; const Shared<Named> n = copy leaf;`), it builds. **Met by** `@kama/graphics`' tests, twice, a camera and a light held as an `Object3D`; its library has none. The element is named first there. |
| KY-105 | GAP | worked-around | **A large program's `--release` build does not link on Windows: its one C file makes an object of more than 32,767 sections, which msys2's GNU ld cannot read.** kama folds a release into one C file and compiles it with `-ffunction-sections -fdata-sections`. On COFF a function then takes three sections, `.text$f`, `.pdata$f` and `.xdata$f`, and a constant one more. clang writes an ordinary object up to 65,279 sections, but GNU ld through binutils 2.47 reads a symbol's section number as a signed short (`(short) H_GET_16 (abfd, ext->e_scnum)`, `bfd/peXXigen.c`), so each reference into a later section fails: *"relocation truncated to fit: IMAGE_REL_AMD64_REL32 against `.rdata'"*. **Met by** the engine's tests, whose Windows release has not linked on CI since `@kama/audio` joined the engine (`c6fc253`, 2026-12-28; green at `5412ec3`). kama's C for each commit, written on the Mac with `--target x86_64-windows-gnu` and compiled by clang 21 on mingw-w64's headers, holds 29,192 sections at `5412ec3` and 34,581 at `fdfd0c1`; Homebrew's GNU ld 2.47 takes the first and gives that message for the second. CI's Windows runner confirmed it: with the flag left out and nothing else changed for that leg, it linked and ran green (`6dc8b00`, 2026-12-29). **Not only tests:** the FPS demo, a small game, is at 22,010. **The repro, with no kama in it:** `.scratch/ky105/gen.py <n>` writes a C program of `n` functions; `clang --target=x86_64-w64-windows-gnu -O1 -fno-builtin -ffunction-sections -fdata-sections -c` at 11,200 functions makes 44,813 sections, and GNU ld refuses it from `f10359` on. **Upstream:** binutils' main branch has the fix, *"PE/COFF: raise normal PE section limit safely"* (July 2026), and its 2.47 branch, which msys2 ships as 2.47-5, does not, so the next binutils ends it for whoever updates. LLVM's lld and zig have no such limit. **The ask, until then:** leave `-ffunction-sections` out of a Windows GNU release, or out of one past a count. kama already compiles only what a program reaches (KR-130), so the linker finds little more to drop: without the flag the FPS demo's own code holds 5,159 sections and is 1.2% larger (5,462,528 to 5,529,088 B). Failing that, a manifest's `cflags` could follow kama's own release flags, so a program can turn one off; today they come first, and `-fno-function-sections` there does nothing. **Worked around** in the gate alone: `tools/test.sh` builds that one leg with `CCC_OVERRIDE_OPTIONS=#x-ffunction-sections`, clang's own switch, which leaves 10,273 sections. A game that meets the limit has the same way out. On 0.9.1232 (`94f35abb`). |
| KY-106 | BUG | worked-around | **A method, a call or a local variable named as a free function of another file in its module brings that file, and all it imports, into the program, though neither names the other.** `.scratch/ky106/`: package `clash` has a module `m` of two files that share nothing: `holder.kama`, whose `Holder` has a private method `helper` called as `this.helper(by: 2)`, and `other.kama`, which has a private `fn int32 helper(…)` and imports `std::serialization::text::json::JsonValue`. `app` imports `clash::m::Holder` alone. On 0.9.1232 `kama build` compiles 24 objects, `other.kama` and 21 of std's with it; with the method renamed `scaled`, 2, `app`'s own and `holder.kama`. Both print nothing wrong and exit 0, so nothing says it happened. A local variable is enough: in `.scratch/ky106/local/`, `twice` holds `int32 helper = this.n * 2;` and calls nothing, and the build keeps 24 C files, `other.kama`'s among them; with the local named `scaled`, 2. **Met by** `kyoten::content`: a method `modelOf` on `Content` brought in `model_reader.kama`, whose private `modelOf` parses a model, and with it `@kama/graphics`' renderer and `@kama/gpu`, so a program that reads records alone stopped in clang at `'webgpu/webgpu.h' file not found`. The method is named `modelNamedBy` there. **And by** `@kama/graphics`' GFX-26: a document's read that gives a color came to import the renderer, since `color.kama`'s `byteOf` had a local named `scaled`, a private free function of `material.kama`, and once through a call of the schema's method `perspectiveOf`, a private free function of `gltf.kama`; `examples/inspect`, built with no `webgpu`, found both. The local is named `level` there. |
| KY-107 | GAP | worked-around | **A sibling file's function imported under another name still takes its own: after `import { plain as other };`, a local named `plain` is refused.** `.scratch/ky-alias/`: `other.kama` exports `fn int32 plain()`, and `main.kama` imports it as `other` and declares `int32 plain = other();`. `kama check` says "local `plain` has the name of a function in scope — kama has no shadowing, so one name means one thing; rename it", where the name in scope is `other`. A function of another module renamed the same way is free: with `import { std::math::sqrt as root };`, a local `sqrt` checks. The same on 0.9.1232 and on 0.9.1397 (`7577c892`). Found 2026-12-29 in `@kama/graphics`' tests, a file importing two helpers whose names its locals had; the locals were renamed. *Asked:* a scope-less entry's `as` renames as a scoped one's does. |
| KY-108 | GAP | worked-around | **`std::math`'s vectors, quaternions and matrices declare no byte view, so none can be a field of a value sent to the GPU as it lies.** `.scratch/ky108/`: `@generate(of, BytesViewable) type value Placed { public F32Mat4 world; public F32Vec3 at; public float32 scale; public F32Quat turn; }` is refused, "field `world` (`F32Mat4`): `std::math::F32Mat4` does not declare `@generate(BytesViewable)`". The same on 0.9.1232 and on 0.9.1402 (`f32c4511`). SPEC's rule is that such a field "itself declares the view", and each of these types is numbers alone with no padding, which is all the proof asks. **Met by** `@kama/graphics`' `ObjectRecord` (its `src/object_record.kama`), an instance's 192 bytes as its shader reads them: it holds each matrix as an `InlineArray<float32>#(16)` and copies it across, both ways, where a field would be the matrix itself. *Asked:* `BytesViewable`, and `Blittable` since every field is a number, in `tools/math-templates/`, for every element type. Found 2026-12-30. |
| KY-109 | GAP | worked-around | **An overriding checkout's own dependencies are not read where a published version satisfies the range on it, so two packages cannot move together before either is published.** `.scratch/ky109/run.sh`: `app` asks for `@kama/graphics` `^0.2.0` and overrides it with a checkout, 0.2.0 too, that asks for `@kama/gpu` `^0.2.0`, and overrides `@kama/gpu` with a checkout at 0.2.0. `kama pkg install` refuses it: "override '@kama/gpu' in kama.local.json is version 0.2.0, which does not satisfy "^0.1.1" (required by @kama/graphics)". No manifest here says `^0.1.1`: the published `@kama/graphics` 0.2.0 does. kama resolves the graph from the registry and links the overrides over it after (`src/kama.driver.cpp`, the overrides' loop at the end of an install); only a name no release satisfies is resolved from its override (KR-160). The same on 0.9.1232 and on 0.9.1420 (`f7915223`). The Cargo book works this case, a library and the new version of its dependency both unpublished: `[patch]` "applies transitively" (Overriding Dependencies, "Working with an unpublished minor version"). **Met by** `@kama/gpu` 0.2.0 before its publish: `@kama/graphics` alone can be built on it, its range raised, and the engine cannot, though both checkouts agree. **Worked around** by numbering the release 0.1.2, which every published range takes; nothing in it breaks a caller, so it lost nothing, and a release that does break one would meet this again. *Asked:* a package that is overridden is resolved from its override's manifest, its version and its dependencies both. Found 2026-12-30. |
| KY-110 | GAP | worked-around | **A `foreach` over the list a method makes and hands back by value freezes the method's receiver, so the loop cannot write it, though nothing of it is walked.** `.scratch/ky110/method.kama`: `levelsOf` is a `const fn` that returns an `InlineArray<isize>#(2)` of its own, and `foreach (isize l in this.levelsOf(tree: tree)) { this.levels[l] = this.levels[l] + 1; }` is refused: "`this.levels[…]` is frozen by the `foreach` at line 9 that is iterating it". The spec roots an operand "through its receiver", which `foreach (v in m.values())` needs, since that iterator borrows `m`; a list of `isize` returned by value borrows nothing. `free.kama`, the same list made by a free function, checks clean, and so does `local.kama`, the result bound to a local first. 0.9.1232 takes all three and 0.9.1523 refuses the first. **Worked around** in `engine/src/frame/loading.kama`, four loops, by binding the list first. **Asked:** that an operand freezes its receiver only where what the call returns can hold a view or a pointer into it. |
| KY-111 | BUG | worked-around | **A read of a list's element inside the arguments of another read of that list stops the program.** `.scratch/ky111/traps.kama`: `public fn uint8 last() { return this.rows[0][this.rows[0].length() - 1]; }`, `rows` a `DynamicArray<DynamicArray<uint8>>`, called through a `Shared`, prints 2 on 0.9.1323 and panics on 0.9.1523, debug and release: "a `Shared` value is mutated while a borrow into it is live", both places it names line 12. Nothing is mutated. The inner `this.rows[0]` is taken as a write, its method not being `const`, while the outer one is held. `kama check` says nothing. It needs a type some `Shared` in the program holds, even where this value is in none; a method that is not a `const fn`; and an outer read that hands back an element or a view: `this.sent[at].slice(from: n, count: this.sent[at].length() - n)` does it, in a `DynamicArray` and a `FixedArray` alike. `const.kama`, the same method a `const fn`, prints 2, and so does `bound.kama`, the inner read bound to a local first. **Worked around** in `engine/tests/src/fetch_tests.kama`, the one place of kyoten's and the seven packages' that has the shape, by binding it. **Asked:** that an element reached only to be read is held as a read. |
