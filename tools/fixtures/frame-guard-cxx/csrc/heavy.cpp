// A C++ function whose frame is 40,000 bytes, over the engine's 32 KiB guard, as Jolt's deepest queries are
// (components § Decided, question 6, choice 5, and its entry of 2026-12-07: vendored C++ is held by its own suites, not
// by the guard). tools/test.sh builds it and expects it to build on every target. The array is volatile, so no
// optimizer can drop it.

#include "frameguard_cxx.h"

int64_t frameguard_cxx_heavy(int32_t seed) {
    volatile int32_t big[10000];
    for (int32_t i = 0; i < 10000; i++) {
        big[i] = seed + i % 7;
    }
    int64_t sum = 0;
    for (int32_t i = 0; i < 10000; i++) {
        sum += big[i];
    }
    return sum;
}
