// kyoten_audio.h: the page's audio program, on the web (engine/js/audio.js), which the engine's sound output hands its
// package to load on the browser's audio thread (audio.md § Decided, 2026-12-29; engine/src/audio/output_web.kama).
// Declares and never defines: kama emits each extern header into one shared header, and the web build links the
// definition from the engine's `jsLibraries`.
#ifndef KYOTEN_AUDIO_H
#define KYOTEN_AUDIO_H

#include <stdint.h>

// A URL of the script packed at `path`, made at the first call for it: its length in UTF-8 bytes, 0 when nothing is
// packed there; and those bytes, then a NUL, written at `into` when they fit in `room`.
int32_t kyoten_audio_program_url(const char *path, uint8_t *into, int32_t room);

#endif
