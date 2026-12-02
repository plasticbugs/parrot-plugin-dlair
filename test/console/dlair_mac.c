// test/console/dlair_mac.c -- the plugin's own src/dlair/dlair.c, built for
// the Mac against the starter kit's models of the console, the card and the
// pads (its test/host/host.c, built by its test/host/build.sh; test/run.sh
// says how). Not for the cart.
//
// The kit's model of the frame kernel takes gbkernel.asm's lists. This
// plugin's kernel (src/dlair/kernel/dlkernel.asm) takes its own: 97
// packets, each two PSG samples and a cell or a register. So here each of
// the plugin's lists is run by dlp_run_list() (src/dlair/dlplay.c's model of
// that kernel) on a VRAM of this file's, and what it changed goes to the
// kit's model as a gbkernel list (the registers in its blank part, the
// changed cells as runs). The model's pictures (snap=, screen.png) are then
// the plugin's; its sound isn't played. The first list the kit's model gets
// is the kernel's own start: the names 0-255 three times, the display on.
//
// What the board does goes to $PC_OUT/board.txt, a line each:
//   field F board starts dsw1 XX dsw2 YY   (power on, and each restart; F the
//                                         field the plugin was at)
//   field F scoreboard DDDDDDDDDDDDDDDD lives N   (its digits when they change;
//                                         the lives are digit 6, f blank)
//   field F page opens | page closes      (the settings page)
//   field F first picture P, whole        (the console has the disc's first
//                                         picture since the board started)
//   field F picture P back, whole         (after the page closed: the console
//                                         has the player's picture again)
//   BAD LIST ... | VRAM ISN'T WHAT THE PLUGIN THINKS ...   (test/run.sh fails on these)
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "cvframes.h"

static bool mac_publish(const uint8_t *list, size_t n);
#define cvf_publish mac_publish
#include "../../src/dlair/dlair.c"
#undef cvf_publish

// ---- the plugin's kernel, on a VRAM of its own -------------------------------------------
static uint8_t mac_vram[0x4000], mac_regs[8] = {0x02, 0xC0, 0x06, 0xFF, 0x03, 0x36, 0x07, 0x01};
// what the kit's model has: its VRAM cleared with the sprites off, its registers
static uint8_t mac_sent[0x4000], mac_sent_regs[8] = {0x02, 0xE0, 0x06, 0xFF, 0x03, 0x36, 0x07, 0x01};
static uint8_t mac_gb[CVF_LIST_MAX];
static bool mac_started;

// a gbkernel list of what changed since the last: registers, then VRAM by 8-byte cells
static size_t mac_gb_list(void) {
    size_t n = 0;
    for (int r = 0; r < 8; r++)
        if (mac_regs[r] != mac_sent_regs[r]) {
            mac_gb[n++] = 3;
            mac_gb[n++] = mac_regs[r];
            mac_gb[n++] = (uint8_t)(0x80 | r);
            mac_sent_regs[r] = mac_regs[r];
        }
    mac_gb[n++] = 0;
    for (unsigned a = 0; a < sizeof mac_vram;) {
        if (!memcmp(mac_vram + a, mac_sent + a, 8)) {
            a += 8;
            continue;
        }
        unsigned e = a + 8;
        while (e < sizeof mac_vram && e - a < 248 && memcmp(mac_vram + e, mac_sent + e, 8)) e += 8;
        mac_gb[n++] = 1;
        mac_gb[n++] = (uint8_t)(a & 0xFF);
        mac_gb[n++] = (uint8_t)(a >> 8 | 0x40);
        mac_gb[n++] = (uint8_t)(e - a);
        memcpy(mac_gb + n, mac_vram + a, e - a);
        memcpy(mac_sent + a, mac_vram + a, e - a);
        n += e - a;
        a = e;
    }
    mac_gb[n++] = 0;
    return n;
}

// ---- what the board does -----------------------------------------------------------------
static FILE *mac_board;
static uint8_t mac_leds[16];
static uint64_t mac_fields = UINT64_MAX;    // the board's fields at the last list
static bool mac_open, mac_after_page, mac_first;

// the console has the player's picture, all of it
static bool mac_picture(void) {
    return play.target_pic && play.target_done && !play.blank && !memcmp(mac_vram, play.target[0], DLC_PATTERN) &&
           !memcmp(mac_vram + 0x2000, play.target[1], DLC_PATTERN);
}

static void mac_log(void) {
    if (!mac_board) {
        char path[1024];
        const char *o = getenv("PC_OUT");
        snprintf(path, sizeof path, "%s/board.txt", o ? o : ".");
        if (!(mac_board = fopen(path, "w"))) return;
        setvbuf(mac_board, NULL, _IOLBF, 0);
    }
    const unsigned at = (unsigned)play.fields;
    if (play.m.rom && (mac_fields == UINT64_MAX || play.m.fields < mac_fields)) {
        fprintf(mac_board, "field %u board starts dsw1 %02x dsw2 %02x\n", at, play.m.dsw1, play.m.dsw2);
        memset(mac_leds, 0xFF, sizeof mac_leds);
        mac_first = true;
    }
    if (play.m.rom) mac_fields = play.m.fields;
    if (play.m.rom && memcmp(mac_leds, play.m.leds, sizeof mac_leds)) {
        memcpy(mac_leds, play.m.leds, sizeof mac_leds);
        char d[17];
        for (int i = 0; i < 16; i++) d[i] = "0123456789abcdef"[play.m.leds[i] & 15];
        d[16] = 0;
        fprintf(mac_board, "field %u scoreboard %s lives %c\n", at, d, d[6]);
    }
    if (dips.open != mac_open) {
        mac_open = dips.open;
        fprintf(mac_board, "field %u page %s\n", at, mac_open ? "opens" : "closes");
        if (!mac_open) mac_after_page = true;
    }
    // the console has what the plugin thinks it has
    const int bad = memcmp(mac_vram, play.shadow[0], DLC_PATTERN) || memcmp(mac_vram + 0x2000, play.shadow[1], DLC_PATTERN);
    if (bad) fprintf(mac_board, "field %u VRAM ISN'T WHAT THE PLUGIN THINKS IT IS\n", at);
    if (mac_first && !mac_open && mac_picture()) {
        fprintf(mac_board, "field %u first picture %u, whole\n", at, (unsigned)play.target_pic);
        mac_first = false;
    }
    if (mac_after_page && !mac_open && mac_picture()) {
        fprintf(mac_board, "field %u picture %u back, whole\n", at, (unsigned)play.target_pic);
        mac_after_page = false;
    }
}

// cvf_publish() for the plugin: its list run, and the change to the kit's model
static bool mac_publish(const uint8_t *list, size_t n) {
    if (cvf_waiting()) return false;
    if (!mac_started) {                 // the kernel's start (kernel/dlkernel.asm)
        for (unsigned i = 0; i < 768; i++) mac_vram[0x1800 + i] = (uint8_t)i;
        mac_vram[0x1B00] = 0xD0;
        mac_sent[0x1B00] = 0xD0;
        mac_started = true;
        cvf_publish(mac_gb, mac_gb_list());
        return false;                   // (the plugin's list in the next frame)
    }
    uint8_t levels[2 * DLP_PACKETS];
    if (!dlp_run_list(list, (int)n, mac_vram, mac_regs, levels, NULL)) {
        if (mac_board) fprintf(mac_board, "field %u BAD LIST of %zu bytes\n", (unsigned)play.fields, n);
        fprintf(stderr, "dlair_mac: BAD LIST of %zu bytes\n", n);
    }
    mac_log();
    return cvf_publish(mac_gb, mac_gb_list());
}
