#!/bin/sh
# test/run.sh -- the plugin on a Mac: its own src/dlair/dlair.c run against
# the starter kit's models of the console, the card and the pads, with a
# script of inputs (test/console/dlair_mac.c says how), and what it showed,
# noted and wrote on the card checked.
#
#   PARROTCART_KIT=path/to/parrot-plugin-template DLAIR_ZIP=path/to/dlair.zip \
#       DLAIR_DAT=path/to/DLAIR.DAT test/run.sh [test ...]
#
#   dlair       no card, no ROMs, no DLAIR.DAT (the last with DLAIR_ZIP): the messages
#   dlair-dips  the settings page (keypad 3, lib/dips), with DLAIR_ZIP and DLAIR_DAT:
#               (c) a card whose page is never opened: no dlair.dip, MAME's 5 lives,
#                   a game played with them
#               (a) the page opened while the board starts, lives set to 3, closed:
#                   dlair.dip made in /DLAIR with them, the board started again
#                   (black till the disc's first picture, as at the start), a game
#                   with 3 lives, then the page opened in the game and closed with
#                   nothing changed: the player's picture back, whole
#               (b) the same card again, the page left shut: 3 lives from the start
#               (d) a dlair.dip of 16 zeros (as the cart's menu makes one, firmware
#                   1.14): MAME's switches, and the page's change written into it
#                   (the page's keys from a USB pad this time, and keypad 0)
#               and (a)'s change again on an exFAT card
#
# PARROTCART_KIT is the starter kit (https://github.com/plasticbugs/parrot-plugin-template):
# its test/host builds the plugin for the Mac and models the console, and its
# tools/mkcard.sh makes the card images. DLAIR_ZIP is MAME's dlair set,
# DLAIR_DAT the file dlair-convert makes from dlair.chd: neither goes in this
# repository. The cards are FAT32 images (macOS's hdiutil); the ones with
# DLAIR.DAT on them take 600 MB each, made as clones of one another where
# the disk allows (APFS), and are deleted after their checks unless KEEP_CARDS=1.
# Pictures and logs in $TMPDIR/parrotcart-test/<test>: each run's snaps
# (*.png), log.txt (the model's), board.txt (the board's switches and
# scoreboard, the page, the picture after it).
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
out=${TMPDIR:-/tmp}/parrotcart-test
mkdir -p "$out"
names=$(sed -n 's/^if wanted \([A-Za-z0-9_-]*\);.*/\1/p' "$0" | sort -u)
for want in "$@"; do
    printf '%s\n' "$names" | grep -qx -- "$want" || { echo "test/run.sh: no test called \"$want\". The tests:" $names >&2; exit 2; }
done
wanted() { [ -z "$ONLY" ] && return 0; case " $ONLY " in *" $1 "*) return 0 ;; esac; return 1; }
ONLY="$*"
[ -n "$PARROTCART_KIT" ] && [ -x "$PARROTCART_KIT/test/host/build.sh" ] || {
    echo "test/run.sh: PARROTCART_KIT must be the starter kit's folder (with test/host/build.sh)" >&2; exit 2; }
kit=$(cd "$PARROTCART_KIT" && pwd)
command -v hdiutil >/dev/null 2>&1 || { echo "test/run.sh: the cards need macOS's hdiutil" >&2; exit 2; }
status=0

# ---- the plugin for the Mac, once --------------------------------------------------------
bin=$out/dlair-mac/run
mkdir -p "$out/dlair-mac/gen"
python3 -I "$here/src/dlair/tools/mkpsgtab.py" "$here/src/dlair/ladder.json" "$out/dlair-mac/gen/dlpsg.h"
echo "the plugin for the Mac (the kit's test/host/build.sh)"
if ! "$kit/test/host/build.sh" "$here/test/console" "$bin" \
        --src ../../src/dlair/dlplay.c --src ../../src/dlair/dlmachine.c --src ../../src/dlair/dlcardio.c \
        --src ../../src/starwars/swzip.c --src ../../lib/dips/dips.c --src ../../lib/dips/dipscard.c \
        --vendor ../../src/dlair/core/z80.c --vendor ../../src/dlair/core/ay8910.c \
        --include ../../src/dlair --include ../../src/dlair/core --include ../../lib --include "$out/dlair-mac/gen" \
        >"$out/dlair-mac/build.log" 2>&1; then
    echo "  FAIL: the build:"; sed 's/^/    /' "$out/dlair-mac/build.log" | head -20; exit 1
fi
if grep -v '^ld: warning' "$out/dlair-mac/build.log" | grep -q 'warning:'; then
    echo "  FAIL: warnings:"; grep 'warning:' "$out/dlair-mac/build.log" | sed 's/^/    /' | head; status=1
fi

# play NAME [PATTERN ...]: a run with the PC_* settings given before it, into
# $out/NAME; then log.txt and board.txt together must match each pattern
# (grep -E). It fails on the model's FAILs, a sanitizer's report, a list the
# plugin's kernel couldn't run, or the console's VRAM not what the plugin
# thinks it is.
play() {
    name=$1; shift
    o=$out/$name
    rm -rf "$o"; mkdir -p "$o"
    echo "$name"
    PC_OUT=$o "$bin" >"$o/stdout.txt" 2>&1 || { echo "  FAIL: the model:"; grep FAIL "$o/log.txt" | head -5 | sed 's/^/    /'; status=1; }
    unset PC_SCRIPT PC_END PC_CARD
    tail -1 "$o/stdout.txt" | sed 's/^ */  /'
    if grep -Eq 'runtime error|Sanitizer' "$o/stdout.txt"; then
        echo "  FAIL: a sanitizer:"; grep -E 'runtime error|Sanitizer' "$o/stdout.txt" | head -3 | sed 's/^/    /'; status=1
    fi
    if grep -Eq 'BAD LIST|VRAM ISN' "$o/board.txt" 2>/dev/null; then
        echo "  FAIL:"; grep -E 'BAD LIST|VRAM ISN' "$o/board.txt" | head -3 | sed 's/^/    /'; status=1
    fi
    for want in "$@"; do
        cat "$o/log.txt" "$o/board.txt" 2>/dev/null | grep -Eq -- "$want" || { echo "  FAIL: nothing in $o/log.txt or board.txt matches: $want"; status=1; }
    done
}

# a card image from a tree (card TREE NAME [MB [exfat]]): $out/card-NAME.cdr
card() { "$kit/tools/mkcard.sh" "$1" "$out/card-$2.cdr" "${4:-fat32}" mbr "${3:-64}" >/dev/null; }
detach() { hdiutil detach -quiet "$1" 2>/dev/null || { sleep 1; hdiutil detach -quiet -force "$1"; }; }
# /DLAIR/dlair.dip on card NAME as hex, or "none"
dip_of() (
    mnt=$out/mnt-dlair; mkdir -p "$mnt"
    hdiutil attach -quiet -readonly -nobrowse -mountpoint "$mnt" "$out/card-$1.cdr"
    if [ -e "$mnt/DLAIR/dlair.dip" ]; then echo "$(wc -c < "$mnt/DLAIR/dlair.dip" | tr -d ' ') $(od -An -tx1 "$mnt/DLAIR/dlair.dip" | tr -d ' \n')"
    else echo none; fi
    detach "$mnt"
)
# macOS's fsck of card NAME (card_fsck NAME [exfat])
card_fsck() {
    dev=$(hdiutil attach -nomount -readonly "$out/card-$1.cdr" | awk '$1 ~ /s[0-9]+$/ {d = $1} END {print d}')
    f=fsck_msdos; [ "$2" = exfat ] && f=fsck_exfat
    if $f -n "$dev" >"$out/fsck-$1.log" 2>&1; then echo "  $f: clean"
    else echo "  FAIL: $f:"; sed 's/^/    /' "$out/fsck-$1.log" | head -5; status=1; fi
    detach "${dev%s*}"
}
# a copy of card FROM as TO: an APFS clone (no room taken till written), else a copy
card_copy() { rm -f "$out/card-$2.cdr"; cp -c "$out/card-$1.cdr" "$out/card-$2.cdr" 2>/dev/null || cp "$out/card-$1.cdr" "$out/card-$2.cdr"; }

if wanted dlair; then
    PC_END=1500 play dlair-nocard 'note "Dragon.s Lair: no card"'
    tree=$out/tree-dlair
    rm -rf "$tree"; mkdir -p "$tree/DLAIR" "$tree/PLUGINS"
    card "$tree" dlair-noroms
    PC_CARD=$out/card-dlair-noroms.cdr PC_END=2500 play dlair-noroms 'note "Dragon.s Lair: 4 ROMs missing"'
    if [ -n "$DLAIR_ZIP" ]; then
        cp "$DLAIR_ZIP" "$tree/DLAIR/dlair.zip"
        card "$tree" dlair-nodat
        PC_CARD=$out/card-dlair-nodat.cdr PC_END=2500 play dlair-nodat 'note "DL3 ROMs"' 'note "Dragon.s Lair: no DLAIR.DAT"'
    else
        echo "dlair-nodat"; echo "  (left out: DLAIR_ZIP isn't set)"
    fi
fi

# With DLAIR_ZIP and DLAIR_DAT: the settings page. The board starts its disc
# about 35 seconds in (the first picture at field 2149, 37 s here), and
# takes a coin and a start only after: two coins (MAME's 2 coins a credit)
# and keypad 1. The page's keys: 3 opens it, the stick down to LIVES and
# right (5 to 3), 3 closes it. MAME's switches are 20 79, lives 3 is 00 79:
# dlair.dip is "DIPS", 1, 2 ports, 00 79, zeros, a check byte (36).
want_dip='16 444950530102007900000000000000'
coins_start() { echo "$(($1)):key=* $(($1 + 150)):key= $(($1 + 500)):key=* $(($1 + 650)):key= $(($1 + 2000)):key=1 $(($1 + 2150)):key="; }
if wanted dlair-dips; then
    if [ -z "$DLAIR_ZIP" ] || [ -z "$DLAIR_DAT" ]; then
        echo "dlair-dips"; echo "  (left out: DLAIR_ZIP and DLAIR_DAT aren't set)"
    else
        tree=$out/tree-dlair-dips
        rm -rf "$tree"; mkdir -p "$tree/DLAIR" "$tree/PLUGINS"
        cp "$DLAIR_ZIP" "$tree/DLAIR/dlair.zip"
        cp -c "$DLAIR_DAT" "$tree/DLAIR/DLAIR.DAT" 2>/dev/null || cp "$DLAIR_DAT" "$tree/DLAIR/DLAIR.DAT"
        xattr -cr "$tree" 2>/dev/null || true       # (no ._ files on the card)
        card "$tree" dlair-base 600
        rm -rf "$tree"

        # (c) the page never opened
        card_copy dlair-base dlair-none
        PC_CARD=$out/card-dlair-none.cdr PC_END=48000 PC_SCRIPT="3000:snap=start 20000:snap=start20 $(coins_start 40000) 46000:snap=game" \
            play dlair-dips-none 'board starts dsw1 20 dsw2 79' 'first picture [0-9]+, whole' 'scoreboard 0000005.* lives 5' 'note "DL6 '
        d=$(dip_of dlair-none)
        if [ "$d" = none ]; then echo "  macOS: no dlair.dip where the page was never opened"
        else echo "  FAIL: a card whose page was never opened has dlair.dip: $d"; status=1; fi

        # (a) the page while the board starts: lives 3, kept; the board again;
        # a game; the page in the game, closed with fire, nothing changed
        card_copy dlair-base dlair-dips
        PC_CARD=$out/card-dlair-dips.cdr PC_END=56000 PC_SCRIPT="3000:key=3 3100:key= 3600:snap=page
            3700:joy=down 3800:joy= 3900:joy=right 4000:joy= 4400:snap=changed 4500:key=3 4600:key=
            6000:snap=restart 23000:snap=restart20 $(coins_start 43000) 49000:snap=game
            50000:key=3 50100:key= 50600:snap=again 50700:joy=fire 50800:joy= 55000:snap=back" \
            play dlair-dips 'board starts dsw1 20 dsw2 79' 'page opens' 'board starts dsw1 00 dsw2 79' \
                'scoreboard 0000003.* lives 3' 'picture [0-9]+ back, whole'
        o=$out/dlair-dips
        # the board started again as at the start: the screen as the start's,
        # black (the display off) till the disc's first picture
        if cmp -s "$o/restart.png" "$out/dlair-dips-none/start.png" && cmp -s "$o/restart20.png" "$out/dlair-dips-none/start20.png"; then
            echo "  model: after the restart the screen is the start's (restart.png, restart20.png: dlair-dips-none/start*.png)"
        else echo "  FAIL: after the restart the screen isn't the start's (restart*.png against dlair-dips-none/start*.png)"; status=1; fi
        again=$(awk '/page closes/ {n++} n == 1 && /first picture/ {sub(/^field /, ""); print $1; exit}' "$o/board.txt")
        # the page's close came after the restart's first list, and the game's
        # picture came back whole after the second page
        if awk '/page closes/ {n++} /picture [0-9]+ back, whole/ {if (n == 2) ok = 1} END {exit !ok}' "$o/board.txt"; then
            echo "  model: the player's picture back, whole, after the page closed with nothing changed ($(grep 'back, whole' "$o/board.txt" | tail -1))"
        else echo "  FAIL: no picture back after the second page"; status=1; fi
        d=$(dip_of dlair-dips)
        case $d in "$want_dip"*) echo "  macOS: /DLAIR/dlair.dip is $d (lives 3)" ;;
        *) echo "  FAIL: /DLAIR/dlair.dip is $d"; status=1 ;; esac
        card_fsck dlair-dips

        # (b) the same card, the page shut: 3 lives from the start
        PC_CARD=$out/card-dlair-dips.cdr PC_END=48000 PC_SCRIPT="$(coins_start 40000) 46000:snap=game" \
            play dlair-dips-kept 'board starts dsw1 00 dsw2 79' 'first picture [0-9]+, whole' 'scoreboard 0000003.* lives 3'
        if grep -q 'page opens' "$out/dlair-dips-kept/board.txt"; then echo "  FAIL: the page opened"; status=1; fi
        # (a)'s restart against this start with the same switches: the disc's
        # first picture at the same field
        first=$(sed -n 's/^field \([0-9]*\) first picture.*/\1/p' "$out/dlair-dips-kept/board.txt" | head -1)
        if [ -n "$again" ] && [ "$again" = "$first" ]; then
            echo "  model: the disc's first picture whole at field $first after this start, and after (a)'s restart"
        else echo "  FAIL: the first picture at field $first after this start, $again after (a)'s restart"; status=1; fi

        # (d) the file as the menu (1.14) makes it: 16 zeros
        card_copy dlair-base dlair-menu
        mnt=$out/mnt-dlair; mkdir -p "$mnt"
        hdiutil attach -quiet -nobrowse -mountpoint "$mnt" "$out/card-dlair-menu.cdr"
        head -c 16 /dev/zero >"$mnt/DLAIR/dlair.dip"
        detach "$mnt"
        # (with a USB pad: Home opens the page, its d-pad changes, keypad 0 the
        # factory's settings, a face button closes it)
        PC_CARD=$out/card-dlair-menu.cdr PC_END=8000 PC_SCRIPT="2000:pad= 3000:pad=home 3100:pad= 3600:pad=down 3700:pad=
            3800:pad=right 3900:pad= 4100:snap=changed 4200:key=0 4300:key= 4600:snap=factory 4700:pad=right 4800:pad=
            5000:pad=south 5100:pad= 7900:snap=after" \
            play dlair-dips-menu 'board starts dsw1 20 dsw2 79' 'page opens' 'board starts dsw1 00 dsw2 79'
        d=$(dip_of dlair-menu)
        case $d in "$want_dip"*) echo "  macOS: the menu's dlair.dip now has lives 3: $d" ;;
        *) echo "  FAIL: the menu's dlair.dip is $d"; status=1 ;; esac
        card_fsck dlair-menu

        if [ -z "$KEEP_CARDS" ]; then
            rm -f "$out/card-dlair-base.cdr" "$out/card-dlair-none.cdr" "$out/card-dlair-dips.cdr" "$out/card-dlair-menu.cdr"
        fi

        # the same on exFAT (a card over 32 GB): lives 3 set, kept, the board again
        tree=$out/tree-dlair-dips
        rm -rf "$tree"; mkdir -p "$tree/DLAIR" "$tree/PLUGINS"
        cp "$DLAIR_ZIP" "$tree/DLAIR/dlair.zip"
        cp -c "$DLAIR_DAT" "$tree/DLAIR/DLAIR.DAT" 2>/dev/null || cp "$DLAIR_DAT" "$tree/DLAIR/DLAIR.DAT"
        xattr -cr "$tree" 2>/dev/null || true
        card "$tree" dlair-exfat 600 exfat
        rm -rf "$tree"
        PC_CARD=$out/card-dlair-exfat.cdr PC_END=8000 PC_SCRIPT="3000:key=3 3100:key= 3600:joy=down 3700:joy=
            3800:joy=right 3900:joy= 4200:key=3 4300:key= 7900:snap=after" \
            play dlair-dips-exfat 'board starts dsw1 20 dsw2 79' 'board starts dsw1 00 dsw2 79'
        d=$(dip_of dlair-exfat)
        case $d in "$want_dip"*) echo "  macOS: /DLAIR/dlair.dip on exFAT is $d (lives 3)" ;;
        *) echo "  FAIL: /DLAIR/dlair.dip on exFAT is $d"; status=1 ;; esac
        card_fsck dlair-exfat exfat
        [ -n "$KEEP_CARDS" ] || rm -f "$out/card-dlair-exfat.cdr"
    fi
fi
[ $status = 0 ] && echo "all passed" || echo "FAILED"
exit $status
