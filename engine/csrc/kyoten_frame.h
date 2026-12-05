// kyoten_frame.h: the browser's own PNG encoder, on the web (engine/js/frame.js), which `--write-frame` prints a frame
// through (rendering.md § Decided, 2026-12-03, the drawing part's web half). Declares and never defines: kama emits each
// extern header into one shared header, and the web build links the definition from the engine's `jsLibraries`.
#ifndef KYOTEN_FRAME_H
#define KYOTEN_FRAME_H

#include <stdint.h>

// The `width` x `height` frame at `pixels`, 8-bit RGBA, top row first, put on a canvas of the page's, encoded as a PNG
// by the canvas's own `toDataURL`, and printed as one line, `kyoten: frame <path> <base64 PNG>`, `path` the file it was
// asked for. 1 when printed, 0 where there is no page to encode it on (a run under node).
int32_t kyoten_frame_print(const uint8_t *pixels, int32_t width, int32_t height, const char *path);

#endif
