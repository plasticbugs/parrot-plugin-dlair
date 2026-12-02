0.1.13-dips (a test build, not a release):

- Keypad 3, or a USB pad's Home button, opens the game's settings: lives, difficulty, demo sounds, free play and the price of a game, as the arcade's DIP switches. They're kept in `dlair.dip` in `/DLAIR`, and a change starts the game again. The disc's first picture then comes about 35 seconds later, as when the game starts.
- lib/dips from the kit's 8e28ceb.

Changes since 0.1.10:

- Fixes the full-screen flashes and most of the stray lines on consoles without the Super Game Module.
- A wrong border colour or a stray piece of the picture now goes away by itself. The cart sends the screen's settings and picture again all the time, so anything the console read wrong is put right within a second or so.
- More USB pads work: Xbox 360, Xbox One and Series pads, and the Logitech F310 in either mode. Pads that showed up but never sent their buttons work now too. The Xbox pad support is ported from OGX-Mini (MIT).

It's made with MAME's Dragon's Lair driver and laserdisc players (BSD-3-Clause), the Z80 and AY-3-8910 code from pico-dragonslair (GPL-3.0), TinyUSB (MIT) and OGX-Mini's Xbox pad drivers (MIT). The plugin is under the GPL-3.0. The README and THIRD-PARTY.md have the full credits.

Source: https://github.com/plasticbugs/parrot-plugin-dlair/tree/v0.1.12
