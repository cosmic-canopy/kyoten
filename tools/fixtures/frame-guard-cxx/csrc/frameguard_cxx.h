// frameguard_cxx.h: the fixture's C++ function, declared for kama's C (heavy.cpp defines it).
#ifndef FRAMEGUARD_CXX_H
#define FRAMEGUARD_CXX_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// The sum of a 40,000-byte array filled from `seed`, built in a frame over the engine's 32 KiB guard.
int64_t frameguard_cxx_heavy(int32_t seed);

#ifdef __cplusplus
}
#endif

#endif
