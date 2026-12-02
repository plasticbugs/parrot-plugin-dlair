// dlair_dips.h -- made by tools/mkdips.py from MAME 0.288's dlair (Dragon's Lair (US Rev. F2)); don't edit.
// Its ports: 0 DSW1, 1 DSW2.
// Command: tools/mkdips.py dlair --title 'DRAGON'\''S LAIR' --hide 'LD Player' --hide 'Pay as you go' --hide 'Pay as you go options' -o src/dlair/dlair_dips.h
#pragma once
#include "dips/dips.h"

static const dips_switch_t dlair_dips_sw[] = {
    {"DIFF MODE", 0, 0x04, 0, 2},   // DSW1 Difficulty Mode
    {"LIVES", 0, 0x20, 2, 2},   // DSW1 Lives
    {"ATTRACT SND", 1, 0x01, 4, 2},   // DSW2 Sound Every 8 Attracts
    {"DEMO SOUNDS", 1, 0x02, 6, 2},   // DSW2 Demo Sounds
    {"DIFFICULTY", 1, 0x90, 8, 8},   // DSW2 Difficulty
    {"FREE PLAY", 0, 0x10, 16, 2},   // DSW1 2 Credits/Free play
    {"COINAGE", 0, 0x01, 18, 2},   // DSW1 Coinage
};

static const dips_option_t dlair_dips_opt[] = {
    {0x04, DIPS_ALWAYS, 0, 0, "MODE 1"},
    {0x00, DIPS_ALWAYS, 0, 0, "MODE 2"},
    {0x00, DIPS_ALWAYS, 0, 0, "3"},
    {0x20, DIPS_ALWAYS, 0, 0, "5"},
    {0x00, DIPS_ALWAYS, 0, 0, "OFF"},
    {0x01, DIPS_ALWAYS, 0, 0, "ON"},
    {0x02, DIPS_ALWAYS, 0, 0, "OFF"},
    {0x00, DIPS_ALWAYS, 0, 0, "ON"},
    {0x00, 0, 0x04, 0x00, "INCREASE AFTER 5"},
    {0x10, 0, 0x04, 0x00, "INCREASE AFTER 9"},
    {0x80, 0, 0x04, 0x00, "EASY"},
    {0x90, 0, 0x04, 0x00, "EASY"},
    {0x00, 0, 0x04, 0x04, "HARD"},
    {0x10, 0, 0x04, 0x04, "EASY"},
    {0x80, 0, 0x04, 0x04, "EASY"},
    {0x90, 0, 0x04, 0x04, "EASY"},
    {0x00, DIPS_ALWAYS, 0, 0, "OFF"},
    {0x10, DIPS_ALWAYS, 0, 0, "ON"},
    {0x01, DIPS_ALWAYS, 0, 0, "3 COINS/1 CREDIT"},
    {0x00, DIPS_ALWAYS, 0, 0, "2 COINS/1 CREDIT"},
};

static const dips_game_t dlair_dips = {
    "DRAGON'S LAIR", "dlair", 2, 7, 0,
    {0x20, 0x79},
    {0x35, 0x93},
    dlair_dips_sw, dlair_dips_opt,
};
