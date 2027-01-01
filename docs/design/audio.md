# Audio, and the DAW tool

**Status:** KYR-15 started on 2026-11-13 as `@kama/audio` (`../kama-audio`), designed and built on the Mac Mini in
parallel with Track 1 (§ Decided). The package plays an fps's sounds and mixes them, and builds on kyoten's kama since
2026-12-28, when kyoten's own half was designed (§ Decided, that day); its first version is built since 2026-12-29, and
what a shipping game needs next is KYR-101. The DAW waits for KYR-35. Below, the questions as
kyoten first wrote them; the package's design pass answers 1, 2, 4 and 5 in its own `AGENTS.audio.md`, and 3, 6 and 7
stay kyoten's.

## What the vision asks

- **Web Audio** on the web: the browser's own audio engine, rather than a heavy replacement shipped to it.
- **Native implements the same interface.**
- **Audio tools like a DAW** for humans to tune with.

## What already exists

- The peers' audio: how each reaches Web Audio and a native callback, mixing, voice (Opus). See
  [../research/peer-games.md](../research/peer-games.md) § platform split.
- What kama offers for audio (std, examples, the real-time constraints of a callback such as `@noheap`, and
  "a lock window cannot wait"). See [../research/kama-for-engines.md](../research/kama-for-engines.md).

## The questions

1. **The runtime interface.** A graph of nodes, as Web Audio is (sources, gain, filters, panners, a mixer), or a
   smaller engine-level API (play this sound here, with this bus) that maps onto it? Designed against Web Audio's
   own concepts, per the web-first rule?
2. **Custom DSP.** An AudioWorklet on the web (and kama compiled to wasm inside it?) and a native callback: the
   same kama DSP code in both?
3. **Clock and phases.** Audio runs on its own clock, not the frame. Does the Output phase schedule events with
   timestamps a little ahead, as Web Audio expects? What does a sound triggered in the Update phase look like?
4. **Native backend.** What implements the interface natively (a small C library such as miniaudio, the OS APIs,
   or the peers' existing code)?
5. **Spatial audio** and the listener: in the first slice, or later?
6. **The DAW tool.** Tracks, clips, a mixer, effects, automation, export. Does it edit project-database records
   ([project-database.md](project-database.md)) that the runtime plays, so what a human tunes is exactly what
   ships? Does it share a clock and transport with the timeline tool ([timeline.md](timeline.md))?
7. **What comes from cosmic-forge** (generated sounds, voice) and what is authored in the DAW?

## Decided

- **2026-11-13, the owner: audio is its own package, `@kama/audio`, in its own repository (`kama-audio`), designed
  and developed on the Mac Mini in parallel with the graphics track here.** "Should we do that in a separate kama-audio
  package? It seems like that is probably a good way to do it? Then other apps can use the same audio engine." Then:
  "If you could seed kama audio I could add a remote for it and we can push that so the mac box can focus on that
  part... The mac kyoten clone can then design it and develop it in parallel to what we are doing here for graphics."
  - **How:** architecture.md § Decided (2026-11-02) had already put each engine module on a general-purpose library,
    and audio's under `@kama/<noun>` "when KYR-15 comes up"; this starts it. Seeded on 2026-11-13 with `kama seed` on
    0.9.938. Its `AGENTS.audio.md` holds the design pass: its open questions, where the evidence is, its rules, and
    how the two machines share the work. Its decisions are recorded there, and this doc keeps what binds kyoten: how
    kyoten's phases schedule sound (question 3), the DAW (question 6), what comes from cosmic-forge (question 7), and
    what kyoten's audio module presents.
  - **Its first users:** cosmic-forge, whose page cannot play a loop exact to the sample (its KAMA_GAPS CF-24); kyoten's
    audio module; later the DAW.
  - **The owner asked for "the most cutting edge audio (webaudio 2?)".** There is no Web Audio 2: the v2 work became
    Web Audio API 1.1, a W3C Working Draft since November 2024 (`setSinkId`, `renderSizeHint`). Natively, the
    candidates are web-audio-api-rs (Web Audio's spec, natively), miniaudio (the games' device) and the OS APIs. The
    design pass measures them before the owner decides.
  - **Why its own package:** the same as `@kama/graphics`' (architecture.md, 2026-11-02): only a package boundary keeps
    it from importing the engine, and the owner wants other apps to use the same audio engine.
- **2026-11-01, the owner: deferred past the first slice** when the spike was narrowed
  ([../SPIKE.md](../SPIKE.md#narrowed-2026-11-01)). Questions 1–5 and 7 are taken up with KYR-15, and question 6, the
  DAW, with KYR-35.
- **2026-11-13, the owner: question 2 is answered by `@kama/audio`** (its `AGENTS.audio.md` § Decided, 1): the same
  kama DSP runs on both legs. On the web it is the processor of one `AudioWorkletNode`, and Web Audio supplies the
  audio thread, the device, the clock, the microphone, decoding where it is reliable, and MIDI. Natively it runs in the
  device's callback. A built-in node is used only where a measurement shows it is the better tool. § What the vision
  asks still holds ("rather than a heavy replacement shipped to it"): the wasm carries only the DSP. Measured in the package's
  `RESEARCH.md`: the built-in nodes sound different in each browser, and one worklet is 2.7 to 4 times cheaper for many
  voices.
- **2026-11-13, the owner: question 1 is answered by `@kama/audio`** (§ Decided, 2): both, as two tiers of one
  package. The lower tier is Web Audio's graph of nodes and `AudioParam`s, and the upper tier is the engine-level API:
  sounds, voices, buses, snapshots, and emitters with a listener, built only on the graph. What kyoten's components bind to
  is KYR-15's. The split is "similar to what we are doing with kama graphics" (the owner).
- **2026-11-13, the owner: `@kama/audio`'s area 2 binds kyoten in three ways** (its `AGENTS.audio.md` § Decided, 3 to
  11). The rest of area 2 (names, ownership, the rings) is the package's own.
  - **The upper tier runs in the context's `update()`, on the thread that owns the context, once a frame.** The
    library starts no thread. So kyoten's audio module calls `update()` from a phase, which question 3 decides.
  - **Times are Web Audio's:** float64 seconds on the context's clock, each stamped once into an int64 sample frame.
    "A little ahead" (question 3) is the stamp kyoten chooses.
  - **Audio's memory is declared:** every capacity is a field of the context's options, and everything the library
    allocates comes from an `Allocator` the program hands it. So kyoten sizes audio's block from a Budget record
    ([components.md](components.md) question 6), as it sizes a zone's. Which scope that budget has is KYR-15's.
- **2026-11-13, the owner: question 4 is answered by `@kama/audio`'s area 3, which binds kyoten in four ways** (its
  `AGENTS.audio.md` § Decided, 12 to 19). The rest of area 3 is the package's own.
  - **Natively, the backend is miniaudio's device layer inside `@kama/audio`** (decision 17), with small seams of the
    package's own for what miniaudio lacks. So kyoten's audio module vendors and links nothing for sound. A console's
    private package implements miniaudio's custom backend. The owner foresees kama-native backends replacing it later,
    inside the package.
  - **The web's two routes fit [web-and-native.md](web-and-native.md) § Decided, item 5** (decision 12). A threaded
    game's build is the shared route: its `main` in a worker, the `AudioContext` on the page's thread, and the ring.
    Its single-threaded build is the other route, and gains a second artifact, the same program built for the
    AudioWorklet. The loader that picks by `crossOriginIsolated` is the one item 5 already decided. Until kama can
    build that artifact (the package's KAUD-5), kyoten's generator writes what the package's template asks for.
  - **`reproducible-float` is the program's choice** (decision 14). kyoten sets it, which is what makes a game's sound
    the same on every leg and in every build.
  - **Render workers are a declared count** (decision 19): 0 by default (the device's own thread), more for a large mix.
    They are the one kind of thread the package starts, natively only (amended 2026-11-14: decision 25 adds a decode
    thread, below). A game's count, like its audio budget, is KYR-15's.
- **2026-11-13, the owner: `@kama/audio`'s area 4, questions 1 and 2, bind kyoten's question 5 in three ways** (its
  `AGENTS.audio.md` § Decided, 20 to 22). Whether spatial audio is in the first slice stays deferred (2026-11-01).
  - **Spatial sound is the package's own rungs, the same on every leg** (decision 20): equal-power panning, HRTF
    binaural and Ambisonics, chosen per sound. kyoten's emitters and listener bind to them, and an XR head pose turns
    the Ambisonics field.
  - **The room is the program's input until the package's geometric-acoustics tier exists** (decision 20). The inputs
    are occlusion and transmission filters, reverb sends, and a slot for a reflection impulse response, and kyoten's
    audio module sets them from its world. That later tier takes triangles with acoustic materials and a ray-tracing
    contract, which kyoten fills with its own scene (the physics one, or a WebGPU tracer).
  - **HRTF data is converted when a game is built** (decision 22), by the package's converter, from the game's chosen
    SOFA set or the default (SADIE II's KU100 set, about 1 MB). When the audio module links the package, two notices
    join `engine/THIRD-PARTY-NOTICES.md`: pffft's FFTPACK notice (decision 21) and SADIE II's citation.
  - **On the web, a game's voice count waits on kama:** a wasm release is always `-Oz`, where the renderer costs 5 to 10
    times what it does at `-O3` (the package's KAUD-6).
- **2026-11-14, the owner: `@kama/audio`'s area 4, questions 3 and 4, bind kyoten in two ways** (its `AGENTS.audio.md`
  § Decided, 23 and 24).
  - **A game's sounds decode the same on every leg, except AAC** (decision 23). The package decodes WAV, FLAC, MP3,
    Vorbis and Opus itself, each codec a module the game opts into, and AAC through the platform. So kyoten's asset
    pipeline prefers Opus, Vorbis or FLAC wherever a sound must equal itself across legs (a bounce, a replay). Each
    codec the game ships adds 21 to 168 KB to its wasm, so the game's records decide which ship (KYR-15's).
  - **Each sound chooses its resampling rung** (decision 24): linear and cubic are cheap and alias; band-limited
    interpolation costs more per voice. A file at another rate than the context's is converted once, at load. Which
    rung a sound record names, and its default, are KYR-15's.
- **2026-11-14, the owner: `@kama/audio`'s area 4, questions 5 and 6, bind kyoten in three ways** (its `AGENTS.audio.md`
  § Decided, 25 and 26).
  - **A game's long sounds are streams** (decision 25): music, dialogue and ambience beds. The package decodes each a
    little ahead into a ring, on every leg. A stream starts, stops and hands off to the next on a stamped frame, so
    music's sections join with no gap, and a seek plays the file's own samples. Which sounds a game's records mark as
    streams is KYR-15's. So is each stream's ring, a declared capacity (341 ms by default) that the audio Budget record
    sizes.
  - **The package starts a decode thread** natively (a declared count, 1 by default), besides its render workers. On
    the web, a threaded game's build decodes in a Wasm Worker. A single-threaded build gains a third artifact, a
    decode Worker beside the AudioWorklet's (decision 12's second artifact), which kyoten's generator writes until kama
    can build it (the package's KAUD-5).
  - **The room's reverb is the package's own convolver on every leg** (decision 26), never the browser's
    `ConvolverNode`. So kyoten's reverb sends and the room's reflection slot (decision 20) are fed by impulse responses
    the game loads as assets, and they sound the same on every leg.
- **2026-11-15, the owner: `@kama/audio`'s area 5 closes its design pass, and binds kyoten in four ways** (its
  `AGENTS.audio.md` § Decided, 27 to 30).
  - **The package's order is by example** (decision 28), so kyoten's needs arrive slice by slice:
    1. a sample-exact loop (AUD-29), first, for cosmic-forge's CF-24;
    2. a game's sounds (AUD-30), which kyoten's audio module (KYR-15) binds for the fps example (KYR-65);
    3. adaptive music (AUD-31);
    4. voice chat (AUD-32), for networked play (KYR-18) and captions (KYR-76);
    5. spatial sound on a headset (AUD-33), which moves earlier when kama's Android app (KY-2) and the XR package
       (KYR-31) land;
    6. a synth on MIDI (AUD-34);
    7. a multitrack session (AUD-35).

    The owner: "option 1 sounds good to me so far", so it may change.
  - **A DAW's own engine is a package of its own, on `@kama/audio`'s public API** (decision 29). It holds:
    - editing the tempo map;
    - tracks and clips, takes and comping;
    - plugin hosting (CLAP natively, WebCLAP on the web);
    - sync, and the project document and its undo.

    `@kama/audio` keeps what a game also uses: automation, latency compensation, sidechains, the bounce, metering, and
    the tempo map as a function. So kyoten's DAW tool (question 6, KYR-35) is built on that package, which is built when
    KYR-35 or another DAW asks for it.
  - **Speech is a package of its own, on `@kama/audio`'s public API** (decision 30). `@kama/audio`'s half is three
    features of its voice-chat slice:
    - frames tapped from any node;
    - a source the program feeds;
    - the output as a media stream on the web.

    So kyoten's speech to text and text to speech ([accessibility.md](accessibility.md) questions 4 and 5) come from
    that package.
  - **The feature map is the package's `FEATURES.md`** (decision 27), one row per feature, naming features only. When
    kyoten's audio module needs a feature that no slice has scheduled, it asks for it there.
- **2026-11-15, the owner: `@kama/audio`'s command protocol binds kyoten's question 3 in two ways** (its
  `AGENTS.audio.md` § Decided, 32 and 33).
  - **A call reaches the audio side only when the context's `update()` flushes it** (decision 33), and a frame's calls
    land together, in one quantum. So the phase that calls `update()` runs after every processor that makes audio calls
    in that frame. A sound triggered in the Update phase is heard from the first quantum after that frame's flush.
  - **"A little ahead" is a call's own time** (decision 32). kyoten passes it as `start(when:)` or as an automation
    event's `startTime:`, and the node keeps it. A call with no time of its own applies in the quantum it lands in. A
    time that has already passed by then takes effect at once, and the package counts it as late.
- **2026-11-18, the owner: `@kama/audio` takes the program's memory as callbacks** (its `AGENTS.audio.md` § Decided,
  36). This settles how kyoten hands audio the block its Budget record sizes (2026-11-13, above):
  - **as `AudioMemory.inArena(arena:)`,** over the std `Arena` kyoten sizes from the record. The arena outlives every
    context made from it, as it outlives its containers;
  - **every byte the package allocates is drawn through it,** the context's state included, and only on the program's
    side, at a make or a hand-back;
  - **no type names the allocator,** so kyoten's audio module writes `GainNode` and `OfflineAudioContext` as MDN does.
    A plain type parameter would have put it into every type and every make, and kama infers it at no make.
- **2026-11-19, the owner: `@kama/audio`'s render keeps a block per node** (its `AGENTS.audio.md` § Decided, 38), which
  is most of what kyoten's Budget record for audio must hold:
  - **each node row has an output block, drawn with the context at the make:** a 128-frame quantum of `float32` for each
    of the channels a node carries, `OfflineAudioContextOptions.channelCapacity` (2 by default, or the context's
    channels when more). So the record sizes it as the node rows, plus one for the destination, times the channels
    times 512 bytes: 1 MiB at 1,024 rows in stereo, 6 MiB at 12 channels;
  - **it never runs out while rendering,** so the record is the whole of it: no graph a program builds asks for more.
  - **A source's start is `start(when:)`,** as the 2026-11-15 entry above wrote it, since 2026-11-24. From 2026-11-19
    it was `start(startTime:)`, and its stop `stop(stopTime:)`, because kama reserved `when` (`@kama/audio`'s
    KAMA_GAPS.md KAUD-11); kama 0.9.1015 lets `when` name a parameter, and both took Web Audio's name on the pin.
- **2026-11-20, the owner: `@kama/audio`'s automation events live in one pool per context** (its `AGENTS.audio.md`
  § Decided, 40 to 42). This is the second thing kyoten's Budget record for audio must hold:
  - **`OfflineAudioContextOptions.eventCapacity`, 4,096 by default,** is how many events every parameter of the context
    holds at once. Each event takes 64 bytes across the package's two sides. The record sizes them as the declared
    count times 64 bytes, 256 KiB at the default. It adds 48 bytes for each node row plus one, for the parameters' own
    state: 48 KiB at 1,024 rows (measured, `@kama/audio`'s `param` cases);
  - **a full pool is `TooManyEvents` at the call, never while rendering.** An event leaves once the event after it has
    begun:
    - a game that sets a parameter every frame (`setValue(value:)`) holds one or two events for it;
    - a ramp scheduled ahead holds itself and the event before it.

    So the count kyoten declares is the events its processors schedule ahead at once, with a margin, not the events a
    session makes.
- **2026-11-21, the owner: `@kama/audio`'s buffers draw their samples from the program's memory and belong to no
  context** (its `AGENTS.audio.md` § Decided, 44 and 45). This is the third part of kyoten's Budget record for audio,
  and the largest:
  - **every buffer kyoten loads takes its samples from the `AudioMemory` it is made with,** kyoten's arena through
    `AudioMemory.inArena(arena:)`, as the context's parts are. The record sizes them from its content: the frames times
    the channels times 4 bytes of each buffer it holds at once, so 768 KB for a 2 s stereo loop at 48 kHz;
  - **a context declares only how many buffers its audio side holds at once,** not their bytes. A buffer plays in any
    context and in many sources with no copy, so one loaded sound costs its samples once;
  - **a write into a buffer that is playing copies it,** so a buffer refilled while it plays holds a second copy of
    its samples until the source lets go.
- **2026-11-24, the owner: `@kama/audio`'s buffer player reads between frames linearly until its game-sounds slice**
  (its `AGENTS.audio.md` § Decided, 46). This bounds what kyoten's sound records can choose before AUD-30:
  - **a sound played at another pitch or rate than its file's, or started between two frames, is read linearly,** the
    reader of Chromium, WebKit and FMOD's default: cheap, exact on whole frames, and aliasing when pitched;
  - **cubic and band-limited reading come with AUD-30,** and with them the choice of rung per source that a sound record
    names (2026-11-14, above, KYR-15's).
- **2026-11-24, built in `@kama/audio`: what its buffer player adds to kyoten's Budget record for audio** (its SPEC.md
  § The buffer player, measured by its `param` and `buffer source` cases; the counts in the entries of 2026-11-20 and
  2026-11-21 above stand, and these come beside them):
  - **`OfflineAudioContextOptions.bufferCapacity`, 1,024 by default,** is how many buffers a context holds for its
    audio side at once (decision 44's declared count), one each however many sources play it. Each costs 128 bytes on
    a 64-bit target and 104 on wasm32, 128 KiB at the default, besides its samples. A full table is `TooManyBuffers`
    at a source's start, never while rendering, and a buffer comes back once the last source playing it has ended;
  - **a node row costs 1,485 bytes in stereo on a 64-bit target, 1,457 on wasm32,** where it cost 1,277: a buffer
    source's second parameter (48 bytes, so the parameters' state is 96 bytes a row, 96 KiB at 1,024 rows), its
    `buffer` attribute (56 bytes, 28 on wasm32), its playback (56, the id of the buffer it plays and the audio side's
    player with its start's fraction) and its loop (48, the attributes on each side);
  - **a buffer's samples live until the last source playing them is done,** though kyoten has dropped every handle on
    it, so the record's samples are the buffers loaded plus any still playing after their sound was unloaded.
- **2026-12-03, the owner: `@kama/audio`'s real-time context is handed its device** (its `AGENTS.audio.md` § Decided,
  53), which binds kyoten's audio module (KYR-15) by kyoten's own rule that dependencies are injected:
  - **a real-time context is made with `AudioContext.make(options:, device:)`,** the device any implementation of the
    package's `AudioDevice` contract: miniaudio's natively, the Wasm Audio Worklet's on the web;
  - **so kyoten's audio module takes its device as `run` takes the `Platform`,** chosen by the platform's code, and
    kyoten's tests hand it the package's manual device, which a test drives at any period, as they hand `run` a
    headless window;
  - **a console's implementation is a package of its own,** beside the console's other private packages
    ([target-platforms.md](target-platforms.md));
  - **a game may fix its context's rate** (decision 54): natively the package converts to the device's rate with its
    own band-limited rung when they differ, as the browser does on the web, at about 1.2% of a core for stereo, so a
    game's sounds can be authored at one rate whatever the player's device runs.
- **2026-12-03, the owner: `@kama/audio`'s `disconnect()` keeps Web Audio's name, and the form naming a destination is
  `disconnectFrom(destination:)`** (its `AGENTS.audio.md` § Decided, 52). kyoten's audio module cuts a voice with
  `disconnect()` and a send with `disconnectFrom(destination:)`; a cut is heard at once, so a fade before it is the
  upper tier's.
- **2026-12-03, the owner: `@kama/audio`'s snapshot crosses from the audio thread by a triple buffer** (its
  `AGENTS.audio.md` § Decided, 55; measured natively and on wasm in its RESEARCH.md § 16). It binds kyoten's audio
  module (KYR-15) in two ways:
  - **every read between two `update()` calls sees one quantum:** the playhead, each parameter's value and, later, the
    meters. The context's `update()` takes the freshest whole snapshot, and the reads until the next one are of it.
    So every processor that reads audio state after the phase that calls `update()` (2026-11-15, above) reads the same
    quantum in that frame. Neither thread waits on the other, so the take costs a frame 8 ns natively and 29 ns on
    wasm, at the default rows;
  - **a real-time context draws three copies of its snapshot at its make,** from the `AudioMemory` kyoten hands it.
    They join kyoten's Budget record for audio beside the rows' and the buffers' costs (2026-11-24, above). At the
    default 1,024 rows, the parameters' values are 8 KiB a copy, as measured, and nearer 16 KiB with each row's id
    beside them. The exact size is recorded when the package builds its real-time audio side.
- **2026-12-04, the owner: `@kama/audio`'s real-time context holds its device boxed, one `AudioContext` type**
  ("(B) Boxed (Recommended)"; its `AGENTS.audio.md` § Decided, 56). The context calls its device's `open`, `start`,
  `stop` and `close`. Offered a context generic over its device, `AudioContext<D: AudioDevice>`, or one type holding the
  device in a box over the `AudioDevice` contract drawn from the program's memory, the owner took the box. It binds
  kyoten's audio module (KYR-15) in three ways:
  - **the module holds one `AudioContext` type and is not generic over the device,** where kyoten's `play<W, P: Platform,
    S>` is generic over its platform. The platform's device is chosen where the context is made: miniaudio's natively,
    the Wasm Audio Worklet's on the web, and in kyoten's tests a `ManualDevice` the test drives, as `run` is handed a
    headless window. The render costs the same either way, since the device calls the render through a function pointer.
    Only `start`, `stop` and `close` go through the contract's table, a few times in a program's life;
  - **the device is boxed in the `AudioMemory` kyoten hands the context,** by the package's `boxDevice(memory:, device:)`.
    kama has no generic ctors, and boxes a value into a handle over a contract only from the global heap. So the box is
    one step the module takes before `AudioContext.make(options:, device:)`;
  - **the snapshot's size is now measured:** 16 bytes a row, so 48 bytes a node row for its three copies, about 48 KiB
    at the default 1,024 rows. That is the figure for the Budget record (2026-12-03, above).
- **2026-12-04, the owner: a real-time context's `suspend()` and `resume()` answer at the call, and its state is polled**
  ("(A) State polled (Recommended)"; `@kama/audio`'s `AGENTS.audio.md` § Decided, 57). On the web, stopping and
  starting sound settle later, and `resume()` can wait for a gesture. Offered the calls answered at once with a polled
  state, or a request per call polled as `startRendering()`'s is, the owner took the polled state. It binds kyoten's
  audio module (KYR-15) in two ways:
  - **the module reads the context's `state()` once a frame, after the `update()` it calls,** and acts on it there:
    `Running`, `Suspended` or `Closed`, as the device last reported. A browser interrupting the page's audio, or a
    device lost, shows the same way as a suspend the game asked for, so the module needs no other path for them;
  - **a pause the game asks for is `suspend()`, and its effect is read a frame later,** never awaited. The phase that
    calls `update()` (2026-11-15, above) is where it shows.
- **2026-12-04, the owner: `@kama/audio`'s output timestamp is Web Audio's, polled from the device**
  ("Web Audio's form (Recommended)" and "Polled from the device (Recommended)"; its `AGENTS.audio.md` § Decided, 58 and
  59). A frame is heard 9 to 20 ms after it is rendered, and the audio clock drifts from the game's (−6.1 ppm in
  Chrome). So a sound scheduled at the context's "now" lands late, unless the context says which of its frames is heard
  when. The owner was offered two forms: Web Audio's `getOutputTimestamp()`, or a frame and an instant as integers. The
  owner took Web Audio's form. The owner was also offered two paths for where the device hands it over: polled from
  the device at `update()`, or handed to the render callback. The owner took the poll. It binds kyoten's audio module
  (KYR-15) in three ways:
  - **the module maps a frame's time to the context's through `getOutputTimestamp()`.** Its `performanceTime` is in
    milliseconds on kama's monotonic clock, the clock `Platform.now()` reads in nanoseconds: `performance.now()` on the
    web, the OS's monotonic clock natively. A sound due at frame time T is scheduled at
    `contextTime + (T − performanceTime) / 1000`, in seconds, both read after the `update()` the module calls. Since
    `Platform.now()` counts from the platform's own start, the platform hands the module that start's instant too;
  - **underruns are read the same way, from the context's `playbackStats()`,** Web Audio 1.1's, and are unknown where
    the platform cannot count them: Firefox has no `playbackStats`;
  - **kyoten's tests hand the context a `ManualDevice` and tell it when a frame is heard,** as they hand `run` a
    headless window. A test of a sound scheduled against a frame's time needs no clock and no hardware.
- **2026-12-04, the owner: natively, `@kama/audio`'s device reads the OS's own output clock** ("(B) OS clock
  (Recommended)"; its `AGENTS.audio.md` § Decided, 60 and 61). miniaudio does not say when a frame is heard, and counts
  no underruns. The owner was offered two sources. The first was the callback's entry plus a latency read at the open,
  as Godot does, which was off by up to 0.5 ms on the Mac and misses an underrun's frames. The second was the OS's own
  clock, as Chromium, cubeb, PortAudio and cpal read it, which was off by under 3 µs. The owner took the OS's clock. It
  binds kyoten's audio module (KYR-15) in two ways:
  - **On macOS, `getOutputTimestamp()` and `playbackStats()` come from CoreAudio's own clock,** so a sound scheduled
    against a frame's time lands within microseconds, and underruns are known natively. On Windows and Linux they come
    from the callback's entry, with underruns unknown, until each OS's seam is built and measured on that machine.
    Nothing in the module changes between the two: it reads the same calls.
  - **The package's gate opens the machine's real output,** writing silence, so a break in the native device's OS
    calls fails the package's own gate. kyoten's tests still hand the context a `ManualDevice` and need no output.
- **2026-12-05, the owner: `@kama/audio` builds its game-sounds slice in two parts, an fps's sounds first** (its
  `AGENTS.audio.md` § Decided, 62). This amends the order recorded on 2026-11-15, above. The owner: "Assuming nothing is
  dropped and we are only changing priority order that is probably fine with me... I do NOT want to sacrifice quality or
  features. I'm just excited to get the FPS example as soon as I can." It binds kyoten in two ways:
  - **kyoten's audio module (KYR-15) binds the first part for the fps (KYR-65):** sounds and their variations, voices
    with limits and stealing, buses, and an emitter and a listener with equal-power panning and distance attenuation.
    These play on AUD-29's WAV and buffer player. So question 3 here (which phase calls `update()`, and the stamp "a
    little ahead") comes up when that part lands, not after the whole slice.
  - **Nothing is dropped:** HRTF, the reverbs, streams, Vorbis and Opus, Doppler, occlusion and the rest follow as the
    slice's second part. Each joins as an option on the same sound, voice or emitter, so what kyoten binds grows
    rather than changes.
- **2026-12-05, the owner: on the web, `@kama/audio`'s page publishes what only it can read** ("Page publishes
  (Recommended)"; its `AGENTS.audio.md` § Decided, 63). An `AudioContext` lives only on the page's thread, and kyoten's
  `main` runs in a worker. So the package's page JS reads the context's state, output timestamp, latencies and
  `playbackStats` once each animation frame, and once a second while the page is hidden. It publishes them into the
  program's memory, and the context's `update()` takes the latest without waiting. The context's make, its suspend, its
  resume and its close go to the page's thread synchronously. Godot's web build and cpal publish the same way, and no
  peer was found reading timing through a blocking call every frame. It binds kyoten's audio module (KYR-15) in two
  ways:
  - **the phase that calls `update()` never waits on the page's thread,** and `getOutputTimestamp()` there may be a
    frame old, which is still exact: it says when a past frame was heard;
  - **kyoten's web page carries the package's page JS,** as it carries `@kama/window`'s and `@kama/gpu`'s.
- **2026-12-05, the owner: where the OS gives no moment, `@kama/audio`'s device places each callback by its frames**
  ("Smooth now, AUD-40 later (Recommended)"; its `AGENTS.audio.md` § Decided, 65). The Windows box found the package's
  real-output case failing about one run in three on kyoten's pin, 0.9.1068, and handed it to the Mac (FIRST-SLICE, the
  sixty-second session's readying).
  - **The cause:** miniaudio's read/write loop on WASAPI, ALSA and PulseAudio calls back in bursts, each callback
    entered up to a period (10 ms on WASAPI) early against its frames. Decision 60's stopgap added a fixed latency to
    the entry, so frames were heard up to a period off their rate.
  - **The fix:** a callback is now heard at its frames' place, from the earliest entry over a quarter of a second.
  - **It binds kyoten's audio module (KYR-15) in one way:** on Windows and Linux, `getOutputTimestamp()` keeps the
    device's rate to well under a millisecond (−15 to +366 µs on the Mac's null device, which runs the same loop),
    where it had missed by up to 10 ms. The absolute moment there is still unmeasured, and AUD-40 replaces it with
    each OS's own clock in its scheduled place. Nothing in the module changes: it reads the same calls.
- **2026-12-06, the owner: on the web, `@kama/audio`'s device sizes its worklet's stack at the open, stops the render
  at a close, and gives the stack back once the page's close has resolved; `latencyHint` is a member of
  `AudioContextOptions`** (its `AGENTS.audio.md` § Decided, 66 to 68, each "(Recommended)"). A close cannot wait for
  the audio thread on the web, and until the page's close resolves the browser may still call the worklet, which writes
  to the stack before the device's callback runs. miniaudio keeps its worklet stack forever, and cpal never frees its
  callback. The package's close now raises a flag the callback reads and waits for a callback already running, so no
  render follows it. It binds kyoten's audio module (KYR-15) in three ways:
  - **the module's drop is safe at once:** after the context's close returns, nothing the device's callback names is
    touched again, on the web as natively;
  - **to give the stack back, the module drops its context once `state()` reads `closed`,** as a Web Audio program
    awaits `close()`. A context dropped before then keeps its stack's block, which is never reused, so a hasty drop
    leaks one block and never corrupts;
  - **the module chooses the latency the game asks for,** through `AudioContextOptions.latencyHint`, `"interactive"` by
    default. In Chrome it moves output latency from about 17 to 33 ms; Firefox ignores it, and natively the period
    stays the one the context asks for until a mapping is built and measured.
- **2026-12-06, the owner: in a build with pthreads, `@kama/audio`'s web device keeps its worklet's stack for good**
  ("Keep + report (Recommended)", after asking "is option 1 the production answer?"; its `AGENTS.audio.md` § Decided,
  69, amending 66). A threaded program's `main` runs in a worker, as kyoten's will, and its build is threaded. There,
  emscripten's worklet start links a thread record from the low end of the stack the device hands it into the
  program's thread list, and nothing ever unlinks it, so giving the stack back after the context's close let the next
  context's worklet write into freed memory (seen in both browsers on 2026-12-06). Emscripten's own examples and
  miniaudio keep the stack forever; the issue goes to emscripten, filed by the owner. It binds kyoten's audio module
  (KYR-15) in two ways:
  - **the Budget record for audio counts one worklet stack for each context the game opens,** for the program's life:
    the frames' share and the render reserve, about 66 KiB at the defaults, and 1 KiB of emscripten's thread record. A
    game opens one context, and Web Audio's `setSinkId` moves the output to another device with no new context;
  - **the module's drop is unchanged:** it drops its context once `state()` reads `closed` (decision 66, above), and the
    device keeps or gives back its stack by the build it is in.
- **2026-12-07, the owner: on the web, `@kama/audio`'s first-gesture unlock resumes only a device the program has
  started** ("Only started ones (Rec.)"; its `AGENTS.audio.md` § Decided, 70, AUD-10).
  - **Measured in Chrome for Testing 157 and Firefox 160:** a `resume()` asked for before the page's first click stays
    pending after it. Only one called inside the click's own handler starts the sound, so the device's page JS adds a
    one-shot listener for the first `pointerdown`, `keydown` or `touchend`. That listener resumes the devices whose
    `start()` was called, and a device opened and not started stays `Stopped` and silent.
  - **It binds kyoten's audio module (KYR-15):** the module starts its device when the game wants sound, before any
    gesture, and on the web the first gesture lets it play. Until then `state()` reads `Stopped`, and the module treats
    that as waiting, not as a fault.
  - **A Firefox fault the module may meet** (its RESEARCH.md § 18.3, its AUD-41): once in a few hundred runs, Firefox
    loses a page's first output stream, and no context in that page runs. That looks the same from the module's side.
    AUD-41 measures whether the device can recover, before the module has to tell the two apart.
- **2026-12-08, the owner: on a page that cannot be isolated, `@kama/audio` runs its engine as the program's own
  second instance in the worklet, over the node's port** (the page route; "It sounds like your recommendations are the
  best bet", and "Under kama run (Rec.)" for its gate; its `AGENTS.audio.md` § Decided, 71 to 75, its RESEARCH.md
  § 18.4 and § 18.5). Without COOP and COEP a page has no shared memory, so the audio thread cannot see the program's;
  until now the package played nothing in such a build. One `AudioContext` now drives its audio side either in place
  (natively, an isolated page, offline) or by message: a flush is one transferred buffer, and the far side posts its
  events and the snapshot's changes after every quantum (about 0.3 % of the audio thread, measured); a buffer's samples
  ride in the flush and are copied in at most 1 MiB a quantum, the flush landing whole once they have. It binds
  kyoten's audio module (KYR-15) in two ways:
  - *Amended 2026-12-29 (below): the second build is a project of the tool's own, not the game built again.*
  - **a game's single-threaded web build** (web-and-native.md § Decided, item 5, the loader picking it on a page that
    is not isolated) **is the program twice:** its page build, and the template's worklet build of the same game, with
    `ENVIRONMENT` `worklet` and a flag that keeps the game's `main` and page code out, since emscripten's HTML5 library
    names `document` as it loads. The generator writes that target and flag for a game, until kama builds the second
    artifact (the package's KAUD-5); the threaded build is unchanged;
  - **the module's code is the same in both builds:** the context's link is chosen by the device at its open, by the
    build. Nothing in the module asks which route it is on.
  - **Built on 2026-12-09, the instance the package's own target** (kama-audio `72c7214`, its `AGENTS.audio.md`
    § Decided, 74, revised twice at the owner's word: "keeping settings where they belong in packages ... easy to use
    correctly and hard to use incorrectly"; then, once kyoten's pin passed kama's adopted targets, "Package's target
    (Rec.)"). `@kama/audio` declares the worklet instance's whole build as its own target, `AUDIO_WORKLET_INSTANCE`,
    and its far side is compiled for that target alone, so no other build of a game carries it. What the generator
    writes for a game's single-threaded web build, as the package's `tests/kama.json` is (its SPEC.md § The template):
    `"AUDIO_WORKLET_INSTANCE": { "from": "@kama/audio" }` under the game's `select.TARGET`; the game's `main` and every
    file that imports `std::app` gated `!AUDIO_WORKLET_INSTANCE`, beside a stub `main`; and the instance built first,
    `--target AUDIO_WORKLET_INSTANCE` alone, its URL handed to `WebAudioDevice.make(module:)`. A game tunes that build
    only through its root settings (a cap on the instance's memory is a root `MAXIMUM_MEMORY`, raised again in a target
    that needs more), since kama refuses a setting beside `from`. A worklet build made any other way has no far side,
    and says so in the browser's console, its device reading `Closed`.
- **2026-12-08, the owner: on the page route, a buffer the worklet's memory has no room for is refused, its sources
  silent, as a floor, and the package reports it per buffer next** (its `AGENTS.audio.md` § Decided, 76, and its AUD-42;
  "Floor now, report next (Rec.)", after being told that the floor alone is not the production answer, since a program
  cannot see it). The far side copies each buffer's samples into the worklet instance's own memory, which can run out;
  nothing traps and nothing else is held back. It binds kyoten's audio module (KYR-15) once AUD-42 lands: the module
  surfaces the package's per-buffer report, so a game learns which sound failed to load rather than hearing silence.
- **2026-12-12, the owner: `@kama/audio` decodes a sound as a request the program polls, from only the codecs the
  program turns on, into a buffer at the file's own rate** (its `AGENTS.audio.md` § Decided, 83 to 86, on its
  RESEARCH.md § 19). This binds kyoten in three ways, and revises two lines of 2026-11-14's entry above:
  - **A codec is a flag of the package, off by default, that the game turns on** (decision 83), where 2026-11-14 had "a
    module the game opts into": `AUDIO_WAV` in the game's own manifest (`"flags": { "AUDIO_WAV": { "default": true } }`),
    and one flag a codec as each lands. A game that does not turn a codec on compiles and links none of it, and its
    decode answers that codec's files as `Encoding`. Whether kyoten's generator writes the flags from the codecs a game's
    sound records name, or the game's manifest states them, is KYR-15's. WAV, the first codec, is read in kama (decision
    84), and is built.
  - **A decode spans frames** (decision 85): `decodeAudioData(audioData:, options:)` takes the bytes and answers a request,
    and each `poll()` decodes up to `framesPerPoll` frames on the calling thread until it answers the `AudioBuffer`. So a
    sound's load is a request kyoten's audio module polls from a phase, as question 3 places `update()`, its budget a
    frame's share; which phase, and the budget, are KYR-15's.
  - **A sound keeps its file's rate, and is converted as it plays** (decision 86), where 2026-11-14 had "converted once,
    at load": the voice's reader converts it with its pitch and Doppler, linear until the package's band-limited rungs
    land with its game-sounds slice. Converting a sound to a chosen rate is the author's choice, made at authoring:
    the content pipeline (KYR-29) converts it with the package's whole-buffer converter and writes it at that rate, so
    the game plays it with no conversion (the owner: "the editor probably should have the ability to convert audio to
    a specific rate as well so it doesn't need to happen at runtime if the author so chooses").
- **2026-12-16, the owner: `@kama/audio`'s upper tier takes its shape for the fps's sounds** (its `AGENTS.audio.md` §
  Decided, 103 and 104, on its RESEARCH.md § 23, what FMOD, Unreal, Unity, Godot and miniaudio give a game, read at
  source). The owner held the package to the general answer for any engine: "We always want to lean on the general
  purpose library being general enough for other engiens and kyoten can be specific for it's purpose." It binds
  kyoten's audio module (KYR-15) for the fps (KYR-65) in four ways:
  - **One call a frame:** a `Mixer` owns its context, and its `update()` runs the context's, then steals, places and
    stamps the frame's plays. So question 3's phase calls the mixer's `update()` in place of the context's, after every
    processor that plays a sound in that frame.
  - **What the module holds:** `play` answers a `Voice`, a slot and a generation, plain data that answers "gone" once
    its voice ended or was stolen, so a component may keep it as it keeps a number. An `Emitter`, a `Bus` and a `Sound`
    are counted resources, freed at their last drop. Whether kyoten's components hold an emitter themselves (a
    `type resource` chunk, components.md) or kyoten keeps its own table keyed by entity is KYR-15's.
  - **The mix's defaults, each a setting a sound may change:** a context holds 64 voices, a sound unlimited unless it
    says; a limit steals the lowest priority (0 to 256, 128 by default), then the quietest as heard; a voice stopped or
    stolen fades over 10 ms; a sound picks its variation by weighted random, never the last twice; and levels are
    linear gains, dB converted beside them.
  - **The first part's rows** (its ROADMAP_DETAIL.md § AUD-30): the listener, emitters, equal-power panning, the three
    distance models, playback rate and detune at the linear rung, variations, voices, stealing, priority and buses.
    HRTF, the reverbs, streams and the rest follow as the slice's second part, each an option on the same sound, voice
    or emitter.
- **2026-12-28, the owner: how a game's sounds reach the engine, three questions, each the recommendation** (KYR-15's
  kyoten half; asked in full in the chat, the peers read at source). What the package's upper tier plays (2026-12-16,
  above) is bound to kyoten's world this way:
  - **A one-off sound is asked for where it happens** ("Ask where it happens (Recommended)"). A processor takes
    `ref PlaySound sounds` and adds a request, `sounds.add(sound: w.shot, at: t.world())`, or on an entity, or with no
    place. The engine keeps the requests outside the world, so none is hashed or saved, and plays them once the step has
    settled, in Output. So a frame that ran several steps plays each step's sounds once, and one that ran none plays
    none.
    - **It amends 2026-11-04's rule** ([frame-phases.md](frame-phases.md) § Decided: cues are "decided by the settled
      tick, after Constraints"). A sound asked for in Update plays though Constraints then undoes what made it, so a
      sound Constraints can cancel, a hit's, is asked for in a Constraints processor. The owner was told so when asked.
    - **It adds a row to what a processor takes** ([components.md](components.md) question 8), beside `Create<P>` and
      `SendValue<C>`: a queue, so two processors that ask for sounds may still run at once.
    - **Built, its queue** (`kyoten::frame`'s `SoundId`, `PlaySound` and `SoundQueue`): a transform's `world()` is the
      place, its zone and its position, a root's and a child's alike; a phase's sounds come by the sender's handle, then
      by its adds, whatever order the rows ran in; and the queue holds a declared count between two of Output's taking
      them, one past it dropped and counted, since a headless server runs no Output to take any.
    - **The peers:** Unreal's `PlaySoundAtLocation` and Unity's `PlayOneShot` and `PlayClipAtPoint` are called from any
      gameplay code.
    - **Considered:** a count in the component that an Output processor compares, as FFD derives its cues, which keeps
      the rule at a counter and a processor for every sound; and an entity a sound, as Bevy's `PlaybackSettings::DESPAWN`
      is, which puts sounds in the saved world, where the simulation cannot know when one has ended.
  - **The camera hears, unless a `Listener` is placed** ("The camera, by default (Recommended)"). Player 1's camera is
    the listener, so a first game has placed sound with nothing to write; a third-person game puts a `Listener` on its
    character. Godot does so (the current camera, `AudioListener3D` overriding it), and Unreal's default is overridden by
    Set Audio Listener Override. **Considered:** a `Listener` every game places, as Unity's and Bevy's are, which leaves
    a game that forgets one silent. Several listeners, for a split screen, wait for the package's (its AUD-30, step 7).
  - **A sound is described by name, in a `sounds` section of the records** ("By name, in the records (Recommended)"), in
    the shape of the package's `SoundRecord`: its variations, each a file's path, its level, random pitch, voice limit,
    bus and the rest. A component's field holds its generated id, `SoundId`, written in records as the name, as a
    prefab's is, so the build checks every name, one sound serves many entities, and a content layer changes one number.
    **Considered:** a file a sound, named by its path, as Unreal's cues, Unity's Audio Random Container and Godot's
    `AudioStreamRandomizer` are, a second kind of data file beside the records; and the settings on the component, as a
    simple Unity source has them, where two weapons repeat them and a limit across both has nowhere to live.
  - **What follows from earlier decisions, told to the owner and not asked:**
    - a sound an entity keeps making, an engine's hum, is a component, `SoundSource`, which follows its entity;
    - a sound's files load with what names them, as a model's do (content-delivery-tool.md § Decided, 2026-12-19): with
      one zone, before the first step. A decode is an `AssetReader`'s work, on the loader's thread natively. Streams
      come with the package's;
    - the tool turns on the package's codec flag from the files the records name (`AUDIO_WAV` for a `.wav`), as it hands
      kama `--webgpu`, and leaves the audio module out of a game whose records name no sound, so it carries no audio
      code (2026-12-12, above, left whose job it is to KYR-15);
    - the audio Budget record's figures (2026-11-18 to 2026-12-04, above) are added up by the tool from the records.
- **2026-12-28, the owner: a game's buses are records beside its sounds, and a machine with no output plays on in
  silence** (the two questions the engine's audio module waited on, asked before any of it was written; the peers read at
  source, each the recommendation).
  - **Buses are named in a `buses` section beside `sounds`** ("Beside the sounds (Recommended)"): each bus's name, its
    level and the bus it goes into. So the build refuses a sound that names a bus nobody made, two buses that go into
    each other, and a parent that is not there; and a content layer changes one level, as it changes one of a sound's
    numbers. Godot takes any name and plays an unknown one on its master, saying nothing (`thread_find_bus_index` in its
    `audio_server.cpp`), so a misspelt bus there is a sound no volume setting reaches.
    - **`master` is every game's,** the bus that all the others end in: a record of that name sets the overall level,
      and names no parent. (Settled in building it, told to the owner.)
    - **Considered:** the root records alone, as Godot keeps its buses in one layout file, where a content layer could not
      turn one down; and a bus made by the first sound that names it, a stopgap, where a misspelling makes a bus.
  - **With no sound output the game runs in silence, mixes nothing, and says so once** ("Play on, say so once
    (Recommended)"): one printed line. Bevy warns "No audio device found." and plays nothing; Godot warns and mixes into
    its dummy driver, which costs what a mix does and is heard by nobody. So `@kama/audio` must say that a machine has
    no output apart from saying that it cannot play what was asked (its AUD-56).
    - **A stopgap:** speakers plugged in later are heard from the next start. What replaces it is the package's own
      choosing and following of an output (its FEATURES.md, "Choosing the device, and following it").
- **2026-12-28, built: `@kama/audio` in the engine's dependencies, under the local name `audiolib`,** its 0.2.0, the
  first with what the engine's module asks of it: `NoOutput`, `decodeSamples` and `BusRecord`.
  - **The module stays `kyoten::audio`,** as every document names it. kama refuses an `importsOnly` that names `audio`
    where a module of the package and a dependency are both called so, and offers two ways out, renaming either. A local
    name is one line of the manifest and the engine's own files' imports, where a renamed module is what every game's
    records and code would spell.
  - **A game with no sound carries none of it,** measured on the hello cube at `--release`: on the web 387,824 B of wasm
    and 22,319 B of JS after brotli, to the byte what they were; natively 1,941,120 B before and after, with no symbol of
    miniaudio's or of the package's and no audio framework linked. So nothing has to be left out by hand for a silent
    game as long as its code names nothing of `kyoten::audio`.
- **2026-12-28, built: the engine's half** (KYR-15). What a game's world asks for is played, tested through an output a
  test drives by hand, with no sound on the machine. The tool does not fill it in yet: a game's `run` passes the silent
  player.
  - **`SoundFrame`, in `kyoten::frame`,** is plain data between the world and the player, as `RenderFrame` is between the
    world and the screen, and names no audio library. Each display frame the loop empties it, the player lists the
    entities its sounds are on, `World.sounds` says where each is, where the listener is and what was asked for since the
    last frame, and the player plays it. A sound file is handed over in it once, its samples moved.
  - **`SoundPlayer` is the contract the loop is handed,** as it is handed its platform. `SilentPlayer` is a silent game's,
    and `kyoten::audio`'s `MixerPlayer` plays through the package's `Mixer`, on the output `soundOutput()` gives, so only
    a game that names `kyoten::audio` carries it. The module is marked a platform's, since that one function differs by
    platform.
  - **When it plays:** it begins with the window, and never under `--no-window`. It is silent while the game is out of
    sight, and from the run's end on, since a web page outlives its run.
  - **Settled in building it, told to the owner and not asked:**
    - **A one-off sound is heard when it happens or not at all.** None is played while the output is suspended, as a web
      page's is until its first gesture; Web Audio alone would play every one of them at once at that gesture.
    - **An entity that leaves the world leaves its sound playing** where it last was, so an explosion is heard out though
      what exploded is gone. A sound asked for on an entity already gone is not played.
    - **A sound asked for before its files are in is not played,** and is said once, as is one the package refuses.
    - **A looping sound asked for through `PlaySound` is not played,** and is said once, since nothing would end it. It
      belongs to a `SoundSource`.
    - **Places are measured from a zone near the listener's,** which moves to the listener's own in a frame that asks for
      no sound. The listener and every playing sound then glide by the same amount, so a crossing is not heard; moved in
      a frame that begins a sound, it would start that one 64 m out of place for 10 ms (measured, silent). Past 8 zones
      it moves whatever is asked, as after a teleport.
    - **The listener's first place is a jump,** where each later one glides over 10 ms, so a game's first sound is not
      heard sweeping in from the origin (measured: gliding, it was up to 0.479 off its level of 0.5).
    - **With no listener in the world** the last one is kept, else the origin.
- **2026-12-28, built: the tool's half** (KYR-15). A game whose content records describe a sound plays it with nothing to
  write but the records and a processor's `ref PlaySound`. The `sounding` fixture holds it, each frame's level worked out
  by hand and heard on an output the test drives, and `misheard` what the build refuses.
  - **One reader for the build and the load.** Both lay the records through `kyoten::content`'s `NamedRecords` and
    `kyoten::audio`'s `GameSounds`, so a misspelt sound, bus, setting or file is refused in the same words by either.
  - **What a game that sounds gains:** `openSounds`, which reads its sounds; a store its files wait in until the frame
    that hands them to the player; the queue its processors ask through; and `World.sounds`, which says where each sound's
    entity is as that frame draws it and how fast it moves, from where it is as its step begins and as the next does.
    The tool hands kama `--define AUDIO_WAV` where a sound names a `.wav`. A game whose records describe none gains none
    of it.
  - **Settled in building it, told to the owner and not asked:**
    - **A sound is heard from its place unless its record says `"placed": false`,** the other way round from the package's
      own default, since most of a game's sounds are in its world and a menu's are few.
    - **The listener is player 1's camera of the lowest view,** so a second view, as a mirror's or a map's, does not take
      the ears with it. Their `Listener`, where the world holds one, comes before every camera (below).
    - **A processor asks from any phase, Output's too,** as a menu's click is asked for as it draws, and one that runs
      several times a step asks each time. A hook does not: no phase's end follows it to take what it asked for.
    - **A sound no component names is checked at build, its files listed, and never loaded.** A `SoundId` a processor makes
      from a number loads nothing either, so a sound is named by a component.
    - **A sound's file is no asset a game's code holds:** an `Asset<SoundSamples>` field and an `Assets<SoundSamples>`
      parameter are refused, naming `SoundId`, since its samples are moved to the player as they come in.
    - **A game built with no sound refuses content that describes one since,** as a content layer added after the build may,
      rather than playing nothing: it carries nothing to play one with.
    - **Not built yet, and refused by name:** a `SoundId` in a world component, and a curve by a game parameter.
- **2026-12-28, built: `SoundSource` and `Listener`,** two components of `kyoten::frame` (KYR-15).
  - **`SoundSource { sound, playing }` is what the world is, not an order given.** Each display frame `World.sounds`
    lists the entities whose source is playing, each with its sound and its place, and the player begins, moves and
    stops its sounds to match. So a source written off and on again within one frame goes on, a loaded or replayed world
    sounds right with nothing kept beside it, and a headless server runs the same with nothing listening.
  - **`Listener { player }` hears for a player in place of their camera,** a third-person game's on its character.
  - **Settled in building it, told to the owner and not asked:**
    - **A source stops as its sound fades** (the record's `fade`, 10 ms unless it says otherwise) once it is off, names
      another sound, which begins as the last fades, or its entity leaves the world. A one-off sound is heard out when
      its entity leaves, and a source is not, since a hum has no end of its own.
    - **One that cannot begin is asked for again each frame:** its files not in yet, the output not running, as a web
      page's is before its first gesture, or its sound's `voiceLimit` full. So a level's hum is heard from the first
      gesture, where a one-off sound of before it is not.
    - **A sound that does not loop is heard once through,** and again once its source has been off for a frame.
    - **A second `Listener` for one player is refused at load,** as a second camera of one view is, and `player` 0 is no
      one's, so a game hands the ears back to the camera by writing it. Where a processor's write leaves two, the lowest
      handle's hears.
    - **No level or pitch of its own yet:** an engine's hum rising with its speed is the package's curve by a game
      parameter, which kyoten does not hand over yet.
- **2026-12-29, the owner: the tool builds the audio thread's program, and a game states nothing for it; the
  single-threaded build is the one that sounds on every page until the threaded build** (KYR-15's web, two questions
  asked in full in the chat; the owner to each: "what is the production answer?", then the plan that takes both,
  approved whole).
  - **The problem.** A browser plays sound on a thread of its own, whatever the program does. `@kama/audio` mixes on that
    thread, so a long frame never breaks the sound. A single-threaded page's memory is its own, so the mixer there is a
    second, small program (2026-12-08, above). kama takes a package's target only from a package the project itself lists,
    and refuses a package that adopts one in turn, so the engine cannot adopt it for its games.
  - **The tool writes and builds it** ("the production answer"): a project of one empty `main` under the game's
    `out/kyoten/`, depending on the `@kama/audio` the game's own install resolved, so the two are always one version. The
    package's mixer is all it holds, the same for every game. **Considered:** each game listing `@kama/audio`, adopting
    the target and gating its `main` (2026-12-08's shape), the same lines in every game that sounds, the engine's page
    code gated out of that build too, and the whole game compiled twice.
    - **Proven first** (2026-12-29, kama 0.9.1232, emcc 7.0.4, the Mac): under the hello cube, which names
      `@kama/audio` only through the engine, it installs with no network, builds in 8 s in debug and 6 s in release, and
      is 209,028 B, 62,631 B after brotli. Put in place of the package's own, all 18 of its page cases pass on it in
      Firefox and Chrome for Testing. Its `main`'s file imports one of the package's names, unused: adopting a target
      brings a package's C into a build and not its kama, and with no import the build holds no far side and says nothing.
    - **Its limit:** a game's own audio processor (the package's decision 13) has to be in both programs. kyoten offers
      none yet. When it does, the tool's project takes the module that holds them, or kama builds the second artifact
      itself (the package's KAUD-5).
  - **One build sounds on every page, and shared memory comes with the threaded build** (KYR-8; "the production answer").
    A page served with COOP and COEP could share its memory with the audio thread, which saves the second program's
    62,631 B, a second copy of each loaded sound, and about 0.3 % of the audio thread. A threaded build shares its memory
    anyway, and ships beside the single-threaded one, the page picking (web-and-native.md § Decided, item 5). **Considered:**
    a shared-memory build of a single-threaded game, whose settings kama reads from a manifest alone, so each game would
    state them, and ship two whole builds to save what is above.
  - **The peer the owner asked about:** friendly-fire-department sounds on a single-threaded page with no second program,
    since its frame loop mixes on the page's own thread, at most 40 ms ahead (its `audio/src/ffd_audio_web.js`). A frame
    longer than that leaves a gap, which it counts as an underrun. Godot found the same of its own mixing there, and
    plays through the browser's nodes without threads, with no effects (`@kama/audio`'s RESEARCH.md § 3).
- **2026-12-29, built: a game's web page sounds** (KYR-15), on a page served with no special headers, the game saying
  nothing for it. `kyoten build` and `kyoten run` for the web build the page's audio program first
  (`tools/kyoten/src/audio_worklet.kama`), and `soundOutput()` hands it to the package
  (`engine/src/audio/output_web.kama`, `engine/js/audio.js`).
  - **Heard in a browser, not only run in one.** The `sounding` fixture's page listens to its own output, and the gate
    holds the level it hears to the one its records give, 0 left and 50 thousandths right, in both pinned browsers, debug
    and release. Each browser renders its sound with no device below it, so nothing is played aloud, and keeps its
    own rule that a page is silent until its first click, so the sound is held to waiting for the click and following it.
  - **What it adds to a download:** 237,267 B after brotli for the hello cube with one looping sound: 174,636 more in the
    page's wasm and JS, which carry `@kama/audio` and the engine's audio, and the audio program's 62,631. The page links
    the mixer too, which only its audio program runs, and the package's AUD-59 is to leave it out. A game with no sound
    builds no audio program and gains no byte: the hello cube stays at its record, 439,054 B.
  - **Settled in building it, told to the owner and not asked:**
    - **The audio program is packed with the page and never served beside it,** in the folder a game that names files packs
      already, so the two are always of one build and a game's manifest gains no line. The engine makes a URL of it on the
      page, since the package takes it by one.
    - **It is built again only when what it is made of changes:** the package's files, the project, kama or emcc.
      Unchanged, building it still takes 5 to 7 s, each time the game is built.
    - **Every web target of a game gets it:** kama's `WASM`, a `wasm32-` triple, and a target of the game's own whose
      triple is one, its default target too. Such a target runs with its files served as `WASM` does.
    - **A page built without it says so,** once: a game built for the web by kama alone plays in silence, and is told to
      build with `kyoten build`. The package names the case for it, `NoWorkletInstance` (its AUD-58), where it said a
      wrong option before.
    - **An output that closes after it opened is said once too.** It went unsaid, and the game played on in silence.
  - **Its limits:**
    - a page's sound takes its memory twice, once for the game and once for the audio program, until the threaded build
      (KYR-8);
    - a sound the audio program has no memory left for is silent and unsaid until the package reports it (its AUD-42);
    - a game's `web-size.json` counted the page's wasm and JS and not the audio program, until the FPS demo, the first
      game with both a record and a sound: since 2026-12-29 it is a third part of an entry (`tools/web-size.mjs`).
- **2026-12-29, the owner: how a test hears a game's run: a run option, `--write-sound <file>`** (KYR-15's last part, found
  while giving the FPS demo its footsteps; asked in full in the chat: "I like your suggestion about write-sound just
  figured we should check", with what their two games do, which is below).
  - **The problem.** A game's sounds could be asked for at the right moments and still sound wrong, and nothing a test
    could hold said so. The FPS demo's own footsteps did: each was placed where the foot fell, and a player who sidesteps
    is at once beside it, with the camera above, so every footstep swung hard to one side. The steps asked for were right,
    and only what was heard was wrong.
  - **What it does.** With `--fixed-fps F` and `--quit-after N`, no output is opened, on any machine. The run mixes each
    display frame's 1/F second itself, keeps it from the run's first frame on, and writes it all as a WAV of 48 kHz
    stereo 16-bit samples as the run ends. `--write-frame` is its pair: what a run drew, and what it sounded like.
  - **Two runs write the same bytes:** the mixer's random picks and pitches draw from one fixed seed, where a player's run
    seeds its own, and nothing is played or mixed while the run's files load. The first version mixed those frames and
    dropped them, and the FPS demo's own test found two runs a few samples apart: the mixer begins a sound at a block of 128
    samples, so frames mixed before the run, more or fewer by how long the files took, moved each sound within its block.
  - **The owner's games do the same by hand.** friendly-fire-department's and the-mallow-man's `--capture-audio <file>`
    open no device, render one tick's samples a tick, and are byte-identical per seed. The first gives trailers their
    sound (its `tools/capture-video`), and the second is how a round's sound is reviewed. Neither's tests read it: they
    hold the code piece by piece. kyoten's do.
  - **The peers:** Godot's `--write-movie` writes a WAV beside its frames, mixed at the movie's own pace.
  - **Built the same day.** `SoundPlayer` gains `beginWriting`, `mix` and `written`: the loop calls the first in place of
    `begin`, the second after each frame it plays, and hands what the third returns to the platform's `writeFile` as the
    run ends. `kyoten::audio` mixes on `@kama/audio`'s device driven by hand, the one its own tests use, and touches no
    file, which its fence forbids it. A frame rate that does not divide 48,000 still writes a file as long as the run.
    A run that cannot write its sound says why and ends with 1. The tool's tests listen to `sounding`, each step held to
    the level it was already held to by hand, and to the FPS demo: when it lands, steps and jumps, how loud, that it is in
    the middle, and silent against a wall (`tools/kyoten/tests/src/sound_check.kama`).
  - **It costs a page 527 B** after brotli, the option read and refused (the hello cube, 439,355 B); what mixes and writes
    is in no web build.
  - **Its limits:** natively alone. A page cannot write a file, and what it plays is held by `browser:sounding`, so there
    the option is refused. A game whose records describe no sound refuses it too, since a silent file would read as one
    that was heard. The whole run is held in memory until it ends, 11.5 MB a minute.
  - **Set aside:** a printed line for each sound asked for, as the-mallow-man's `--audio-log` is, which would have passed
    the footsteps above.
- **2026-12-30, the owner: a placed sound near the listener, or above or below, is heard in both ears, by default; and a
  page to judge such settings by ear** (`@kama/audio`'s AUD-60 and AUD-61, its decision 134; asked in the chat, "Both, on by
  default (Recommended)" and "Right after near sounds (Recommended)").
  - **The problem.** A sound's left and right came from its bearing alone. A footstep 20 cm to the side and 1.6 m below the
    camera has the bearing of one across the street, so it played in one ear, and a sound passing close by jumped from one
    ear to the other. The FPS demo met it with the player's own footsteps.
  - **The rule.** A sound's pan is narrowed toward the middle as it nears the listener, from two of its `refDistance`s in,
    and as it rises above or drops below the ears. That footstep is 0.17 dB louder on its side, where it was in that ear
    alone. How loud a sound is by distance does not change.
  - **What a game writes:** nothing, for the default. A sound's record takes `nearSpread` (2 then, 0.5 since the owner heard
    it, below) and `heightSpread` (1), and 0 for both is the pan as it was. The record is the package's own, so the engine
    changed no line for them.
  - **What changes for a game:** a placed sound within 2 m, or well above or below, is wider than it was. The FPS demo's
    three sounds are not placed, so it sounds the same. They stay so: the player's own footsteps are the player's, and
    have no place to be heard from.
  - **The listening bench** is the package's `examples/bench`: four sounds dragged around a listener seen from above, with
    these settings and how loud each is in each ear. Each later part of the package's spatial sound adds its own control,
    so a default is heard before kyoten's games are built on it.
- **2026-12-30, the owner: a far sound loses its highs as air takes them, a setting a program opts into in the package, on
  in kyoten at real air's strength, and each game can adjust it** (`@kama/audio`'s AUD-30, step 7e, its decision 135; asked
  in the chat: "it sounds like we want to support it and it would be a setting? opt-in? kyoten supporting it for sure is
  good if it is realistic... but each game can adjust").
  - **The problem.** A gunshot 100 m off is quieter than one beside the listener and just as crisp. Real air, at 20 °C and
    50 % humidity, takes 10 dB more off it at 8 kHz over that way, 3 dB over 30 m, and nothing one would notice over 10 m
    (ISO 9613-1).
  - **Why the two differ.** The rule needs to know how long a unit is. The package cannot: a program that measures in
    centimetres would be muffled a few steps away. kyoten's unit is the metre, so it can say so for every game.
  - **What a game writes:** nothing, for real air. Its `app` record says how strong air is for all its sounds, 0 for none,
    and a sound's own record says it for that sound.
  - **Heard the same night, and it stands:** a shot 100 m off with the air at 1 "does sound further away" (below).
  - **Built in kyoten the same day.** The field is `app.airAbsorption`, 1 in the engine's own content, laid over by a game's
    as `assetRetry` is, and refused below 0 or past any number, naming the file. `GameSounds` gives it to each sound it lays,
    so a sound's own `airAbsorption` stands over it, 0 included.
  - **What it does to a sound,** as built: a low-pass of two equal poles whose cutoff is where air takes 3 dB. A tone of
    8 kHz loses 3.2 dB at 30 m, as in air, and 9.2 at 100 m, where air takes 10.5. The figures the owner was shown in the
    plan (3.3 and 12.2) were an ideal filter's of another shape; that one, built, lost 19.7 dB of 16 kHz at 30 m where air
    takes 10.9, so the package took this one, within 3.1 dB of air wherever air takes 12 dB or less.
  - **What a wall does** (occlusion) is in the package too, a level and a cutoff a program sets on an emitter. kyoten sets
    none yet: finding the wall is a ray cast against the physics world, which KYR-101 holds.
- **2026-12-30, decided at the step, for the owner to object to: a sound faces the way its entity does, along its −Z**
  (`@kama/audio`'s cones, its step 7d, decision 135).
  - **The problem.** A guard facing away was as loud as one facing the listener. A cone fixes that, and it needs to know which
    way a sound faces.
  - **The rule.** −Z is forward for a camera and a `Listener` already, and glTF's cameras and lights look along it, so an
    entity has one forward. glTF asks that a model's front face +Z, so one made to that is turned half round under its
    entity to face the way it is heard. A sound asked for at a place faces the way that place is turned, its scale left out.
  - **What a game writes:** on a sound's record, Web Audio's `coneInnerAngle` and `coneOuterAngle` (360, no cone) and
    `coneOuterGain` (0). A sound with none is heard as it was.
- **2026-12-30, the owner, after hearing it on a headset: a placed sound at a side is never in one ear alone, and it
  narrows only within half a metre** (`@kama/audio`'s decision 136; "yes, make both changes and play me the circling
  hum").
  - **The problem.** The owner heard the package's bench that night, one test at a time. Two things were wrong. A
    footstep a metre to the right was "hard to tell" from one in the middle, since a sound narrowed from two metres in.
    And a hum circling them put "a discomforting pressure in my left ear when the sound is at my right": a pan at a side
    leaves the far ear silent, which over headphones no real sound does.
  - **The rule.** A sound at a side leaves its far ear 22 dB under its near one, and narrows further only within half
    its `refDistance`, half a metre by default. Played again, the pressure was gone and the footstep was easier to tell.
    The player's own footsteps, 1.6 m below the ears, are still heard in both, as the owner wanted them.
  - **What a game writes:** nothing, for the default. A sound's record takes `sideSpread` (0.1) beside `nearSpread`
    (0.5) and `heightSpread` (1), and 0 for all three is a plain pan.
  - **A stopgap.** A real head leaves a low sound almost whole in the far ear, and later, and tells ahead from behind,
    which no pan does. HRTF does both (the package's AUD-15), and these settings are judged again on it.
  - **Heard and left as it is:** the hum past the face, a guard turning away, a shot 100 m off with the air on, and a
    wall.
- **2026-12-31, the owner: a sound's pitch bends as it passes, a setting a sound opts into in the package, on in kyoten at real
  air's strength, and each game can adjust it** (`@kama/audio`'s AUD-30, step 7f, its decision 137; asked in the chat:
  "Package off, kyoten on").
  - **The problem.** A car passing at 30 m/s sounded the same coming and going. In air it is 1.6 semitones higher as it comes
    and 1.5 lower as it goes, which is most of how an ear knows that something passed.
  - **Why the two differ.** The package's program must set how fast each thing goes, and in what unit. kyoten does both for
    every game, from its steps, and a teleport is no speed, so nothing shrieks as it is moved.
  - **What a game writes:** nothing, for real air. `app.dopplerFactor` says how much every sound bends, 0 for none, and a
    sound's own record says it for that sound. Below 0 or no number is refused, naming the file.
  - **What does not bend:** a sound that goes as the listener goes, as the player's own do, and one that is not placed.
  - **A bent sound's length changes with its pitch,** as in air: one going away at 60 m/s lasts 17 % longer, and one coming is
    over sooner.
  - **It is smooth at any frame rate.** Each frame aims the pitch at where the two will be over the next two, so it moves
    along the bend rather than in a step a frame, and it is aimed by when the sound device will take it, which is not even.
- **2027-01-01, the owner: two players on one pair of speakers hear a blend, FMOD Studio's rule, and a headset for each player is a
  second feature on top** (`@kama/audio`'s AUD-30, step 7g, its decision 138; asked in the chat: "It sounds like option 1 is the
  production answer?", and "is it possible for each player to have headphones as well and thus multiple listeners?").
  - **The problem.** Two players share a screen and its speakers, and a footstep 4 m to the left of one is 5 m to the right of the
    other. By the nearer alone it is hard left, and as the enemy runs between them it jumps from one speaker to the other.
  - **What is heard.** It is as loud as for the nearest player, and in both speakers, more on that player's side. Distance, air, the
    pitch's bend and which sound gives way are the nearest's too. Nothing jumps as anyone moves, and one too far to hear it
    changes nothing.
  - **Each listener has a weight,** 0 to 1, so a game fades from one camera to another, and each emitter says which listeners hear
    it, so a sound can be one player's alone.
  - **A sound may be fixed to the head:** a radio in a helmet, or the player's own gun at the lower right, stays there as the player
    turns. It is the emitter's setting, so one gunshot plays in the world and in the player's hands.
  - **One listener costs what it did,** its sound the same to the bit. Each more takes 14 KB, and at most eight are heard at once.
  - **A headset for each player** needs a mix for each listener sent to a device of its own, as Wwise does it. It waits for the
    package's choice of an output device (its AUD-65, after AUD-30's step 12). On the web only Chrome and Edge can send a page's
    sound to a chosen device. Players each on their own machine need neither: each machine has one listener.
  - **kyoten's half is open:** how a game says which `Listener` is which player's, and that a `SoundSource` is fixed to the
    head. It waits for split screen's own row and for kyoten's pin, which cannot read the package on kama 0.9.1523 yet.
