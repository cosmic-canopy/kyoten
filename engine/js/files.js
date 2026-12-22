// engine/js/files.js: the page's fetch, which the engine's fetch loader reads each file through on the web
// (content-delivery-tool.md § Decided, 2026-12-20, questions 24 to 26; engine/src/platform/page_fetches.kama). Each file
// asked for is fetched from its URL on the asset host, its body read as it streams and its pieces queued here; each tick
// the loader takes what arrived, up to its limit, into wasm memory, where kama's own SHA-256 hashes each piece as it is
// taken. A fetch refused says why, in the words the native loader thread uses for a read: the host's status, the host
// or the network refusing it, a transfer cut short.
//
// A page may hand its own fetch as `Module['kyotenFetch']`, a function of a URL and fetch's options answering a
// Response's promise, as `fetch` does: a page whose asset host needs its URLs signed, or a test's fake host.
//
// A game ships a release build, whose JS kama runs through Closure (kama 0.9.966, KR-289): every name here the browser
// reads is a DOM name Closure keeps, or quoted, which tools/closure-names.mjs holds in the gate, and the names nothing
// outside the program reads are listed as the library's own.
// closure-own: next live state pieces why status controller
mergeInto(LibraryManager.library, {
  $kyotenFetches: { next: 1, live: {} },

  kyoten_fetch_start__deps: ['$UTF8ToString', '$kyotenFetches'],
  kyoten_fetch_start: function (urlPtr) {
    var id = kyotenFetches.next++;
    var controller = new AbortController();
    var f = { state: 0, pieces: [], why: '', status: 0, controller: controller };
    kyotenFetches.live[id] = f;
    var url = UTF8ToString(urlPtr);
    var get = Module['kyotenFetch'] || fetch;
    function refuse(why, status) { if (f.state === 0) { f.state = 2; f.why = why; f.status = status; } }
    function failed(e) { return e && e.message ? e.message : String(e); }
    get(url, { 'signal': controller.signal }).then(function (r) {
      if (!r.ok) { refuse('the asset host answered ' + r.status + (r.statusText ? ' ' + r.statusText : ''), r.status); return; }
      if (!r.body) { if (f.state === 0) f.state = 1; return; }
      var reader = r.body.getReader();
      function next() {
        return reader.read().then(function (step) {
          if (step.done) { if (f.state === 0) f.state = 1; return; }
          if (f.state === 0) f.pieces.push(step.value);
          return next();
        }, function (e) { refuse('its transfer was cut short: ' + failed(e), 0); });
      }
      return next();
    }, function (e) {
      refuse('the asset host or the network refused it: ' + failed(e), 0);
    });
    return id;
  },

  // 0 while its body arrives or holds bytes not taken, 1 once its body has ended and every byte was taken, 2 once
  // refused.
  kyoten_fetch_state__deps: ['$kyotenFetches'],
  kyoten_fetch_state: function (id) {
    var f = kyotenFetches.live[id];
    if (f.state === 2) return 2;
    return f.pieces.length ? 0 : f.state;
  },

  // Up to `room` bytes of the body that arrived and were not taken yet, written at `into`; how many.
  kyoten_fetch_take__deps: ['$kyotenFetches'],
  kyoten_fetch_take: function (id, into, room) {
    var f = kyotenFetches.live[id], n = 0;
    while (f.pieces.length && n < room) {
      var p = f.pieces[0], k = Math.min(p.length, room - n);
      HEAPU8.set(k === p.length ? p : p.subarray(0, k), into + n);
      n += k;
      if (k === p.length) f.pieces.shift(); else f.pieces[0] = p.subarray(k);
    }
    return n;
  },

  // Why `id` was refused: its length in UTF-8 bytes, and its bytes and a NUL written at `into` within `room`.
  kyoten_fetch_why_length__deps: ['$kyotenFetches', '$lengthBytesUTF8'],
  kyoten_fetch_why_length: function (id) { return lengthBytesUTF8(kyotenFetches.live[id].why); },
  kyoten_fetch_why__deps: ['$kyotenFetches', '$stringToUTF8'],
  kyoten_fetch_why: function (id, into, room) { stringToUTF8(kyotenFetches.live[id].why, into, room); },

  // The HTTP status `id` was refused with when the host answered one that is not a success, else 0: the host or the
  // network refused it, or its transfer was cut short.
  kyoten_fetch_status__deps: ['$kyotenFetches'],
  kyoten_fetch_status: function (id) { return kyotenFetches.live[id].status; },

  // `id` done with: its fetch abandoned if its body has not ended, and its pieces let go.
  kyoten_fetch_forget__deps: ['$kyotenFetches'],
  kyoten_fetch_forget: function (id) {
    var f = kyotenFetches.live[id];
    if (f.state === 0) { f.state = 2; f.controller.abort(); }
    delete kyotenFetches.live[id];
  },
});
