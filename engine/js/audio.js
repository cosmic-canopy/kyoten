// engine/js/audio.js: the page's audio program made a URL its audio thread can load (audio.md § Decided, 2026-12-29;
// engine/src/audio/output_web.kama). `kyoten build` packs the program with a game that sounds, so the two are always of
// one build, and nothing is fetched for it. @kama/audio takes the program by its URL, and a packed file has none, so this
// makes a Blob URL of it. The URL is kept for the page's life, one a path, since the package reads it when the output
// opens and says nothing once it has.
//
// A game ships a release build, whose JS kama runs through Closure (kama 0.9.966, KR-289): every name here the browser
// reads is quoted, which tools/closure-names.mjs holds in the gate. What nothing outside the program reads, emscripten's own
// file system here, may be renamed, and is listed for it:
// closure-own: readFile
mergeInto(LibraryManager.library, {
  $kyotenAudioPrograms: {},

  kyoten_audio_program_url__deps: ['$kyotenAudioPrograms', '$UTF8ToString', '$lengthBytesUTF8', '$stringToUTF8', '$FS'],
  kyoten_audio_program_url: function (pathPtr, into, room) {
    var path = UTF8ToString(pathPtr);
    var url = kyotenAudioPrograms[path];
    if (!url) {
      var bytes;
      try { bytes = FS.readFile(path); } catch (e) { return 0; }
      url = URL['createObjectURL'](new Blob([bytes]));
      kyotenAudioPrograms[path] = url;
    }
    var length = lengthBytesUTF8(url);
    if (length < room) stringToUTF8(url, into, room);
    return length;
  },
});
