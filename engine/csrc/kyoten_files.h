// kyoten_files.h: the page's fetch, on the web (engine/js/files.js), which the engine's fetch loader reads each file
// through (content-delivery-tool.md § Decided, 2026-12-20, questions 24 to 26; engine/src/platform/page_fetches.kama).
// Declares and never defines: kama emits each extern header into one shared header, and the web build links the
// definition from the engine's `jsLibraries`.
#ifndef KYOTEN_FILES_H
#define KYOTEN_FILES_H

#include <stdint.h>

// `url` fetched, its body read as it streams; its id, never 0.
int32_t kyoten_fetch_start(const char *url);
// Where the fetch `id` stands: 0 while its body arrives or holds bytes not taken, 1 once its body has ended and every
// byte was taken, 2 once it was refused.
int32_t kyoten_fetch_state(int32_t id);
// Up to `room` bytes of `id`'s body that arrived and were not taken yet, written at `into`; how many.
int32_t kyoten_fetch_take(int32_t id, uint8_t *into, int32_t room);
// Why `id` was refused: its length in UTF-8 bytes; and those bytes, then a NUL, written at `into` within `room`.
int32_t kyoten_fetch_why_length(int32_t id);
void kyoten_fetch_why(int32_t id, uint8_t *into, int32_t room);
// The HTTP status `id` was refused with when the host answered one that is not a success, else 0: the host or the
// network refused it, or its transfer was cut short.
int32_t kyoten_fetch_status(int32_t id);
// `id` done with: its fetch abandoned if its body has not ended, and what it holds let go.
void kyoten_fetch_forget(int32_t id);

#endif
