// The Mac's stand-in for the pico-sdk's hardware/watchdog.h: the model has
// no watchdog (its runs end at PC_END and PC_WALL).
#pragma once
#include <stdbool.h>
#include <stdint.h>
static inline void watchdog_enable(uint32_t ms, bool pause_on_debug) { (void)ms; (void)pause_on_debug; }
static inline void watchdog_update(void) {}
