// The Mac's stand-in for the build's dlkernel.h (kernel/dlkernel.asm,
// assembled): the kit's model of the console doesn't run the kernel, so
// cvf_start() needs none.
#pragma once
#include <stdint.h>
#define DLKERNEL_BIN_LEN 1
static const uint8_t dlkernel_bin[DLKERNEL_BIN_LEN] = {0};
