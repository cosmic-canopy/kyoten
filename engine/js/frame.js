// engine/js/frame.js: a frame `--write-frame` asked for, on the web (rendering.md § Decided, 2026-12-03, the drawing
// part's web half; engine/src/platform/frame_png.kama). A page writes no file, so the run prints the frame as one line,
// `kyoten: frame <path> <base64 PNG>`, which a check outside the page writes to the file. The browser's own encoder
// makes the PNG, a canvas's toDataURL, as the lean-on-the-web rule has it (web-and-native § Decided), so a game's web
// build carries no PNG encoder of its own.
//
// A game ships a release build, whose JS kama runs through Closure (kama 0.9.966, KR-289): every name here the browser
// reads is a DOM name Closure keeps, which tools/closure-names.mjs holds in the gate.
mergeInto(LibraryManager.library, {
  kyoten_frame_print__deps: ['$UTF8ToString'],
  kyoten_frame_print: function (pixels, width, height, path) {
    if (typeof document === 'undefined') return 0;
    var canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    var g = canvas.getContext('2d');
    var frame = g.createImageData(width, height);
    frame.data.set(HEAPU8.subarray(pixels, pixels + width * height * 4));
    g.putImageData(frame, 0, 0);
    var url = canvas.toDataURL('image/png');
    out('kyoten: frame ' + UTF8ToString(path) + ' ' + url.slice(url.indexOf(',') + 1));
    return 1;
  },
});
