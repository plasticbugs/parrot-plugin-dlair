# Dragon's Lair

This plugin plays the 1983 Dragon's Lair laserdisc arcade game on the ColecoVision. It needs your own copy of the game's ROMs and its disc, as MAME's `dlair` set and `dlair.chd`.

## Setup

1. Copy `DLAIR.CVP` into the `/PLUGINS` folder on the card.
2. Run the converter on your computer with the card in it: `dlair-convert dlair.chd /Volumes/CARD`. It writes `/DLAIR/DLAIR.DAT`, about 240 MB, in a few minutes. If you stop it, run it again and it carries on.
3. Put `dlair.zip` from MAME's `dlair` set in the `/DLAIR` folder. The four ROMs can go there loose too.
4. Start Dragon's Lair from the Plugins page in the menu.

The converter checks that the CHD is the disc MAME lists for `dlair` before it starts. Only that set works.

The game's settings are kept in `dlair.dip` in `/DLAIR`, made the first time you change one.

## Controls

On the ColecoVision controller:

- The joystick moves Dirk.
- Either fire button swings the sword.
- Keypad * or # adds a coin. As the game comes, it takes two coins for a credit.
- Keypad 1 starts a one-player game, and keypad 2 a two-player game.
- Keypad 3 (or a USB pad's Home button): the game's settings, its DIP switches. The stick picks one and changes it, fire or 3 goes back, and 0 puts back the factory's settings. A change starts the game again, and the disc's first picture comes about 35 seconds later, as when the game starts.
- Press RESET on the console to go back to the menu, or hold both fire buttons and \* for 2 seconds (Select and Start on a USB pad).

On a USB pad, through a powered hub:

- The D-pad or the left stick moves Dirk.
- Any face button, L, R, ZL or ZR swings the sword.
- Minus adds a coin, and plus starts the game.

## The picture

The console can't show every picture from the disc. It draws each one in full before starting the next, about eight or nine a second during play. The screen goes black while the player looks for a scene, as the arcade machine does.

## Credits

The arcade board and the laserdisc player are ports of MAME's code, which is under the BSD-3-Clause license. Its authors are:

- Aaron Giles, for the Dragon's Lair driver and the laserdisc player.
- Ryan Holtz, for the LD-V1000 player.
- Juergen Buchmueller and Andrei Holub, for the Z80 CPU.

The Z80 and AY-3-8910 code comes from pico-dragonslair (https://github.com/PicoPlus-devel/pico-dragonslair), under the GPL-3.0. The converter reads CHD files with libchdr, under the BSD-3-Clause license, and decodes the disc's sound with dr_flac by David Reid. The zip reader follows Mark Adler's puff, from zlib. USB support comes from TinyUSB by Ha Thach, under the MIT license. The Xbox pad support is ported from OGX-Mini by wiredOpposite, OpenStickCommunity, Jason Skuby and Ryan Wendland, under the MIT license. You can find MAME at https://www.mamedev.org.

The plugin itself is by Parrot Cart. It's free, and it's under the GPL-3.0. Its source is in this repository, https://github.com/plasticbugs/parrot-plugin-dlair.

Dragon's Lair is a trademark of its owner. This plugin isn't made or approved by them. It doesn't include any game ROMs.

## Getting the converter

Each release has `dlair-convert` ready built:

- `dlair-convert-macos-arm64.zip` for a Mac with Apple silicon
- `dlair-convert-linux-x64.zip` for Linux on x86-64
- `dlair-convert-windows-x64.zip` for Windows on x86-64

They aren't signed, so macOS and Windows ask before they run it the first
time. On other computers, build it yourself as shown below.

## Build it yourself

You need the Raspberry Pi Pico SDK 2.1.1, an Arm GNU toolchain, CMake,
Ninja, Python 3, sjasmplus and picotool. Releases are built with the Arm
GNU Toolchain 9-2019-q4 (GCC 9.2.1) and picotool 2.3.1. With those you get
the same file, byte for byte.

```sh
cmake -B build -G Ninja -DPICO_SDK_PATH=$HOME/pico-sdk
ninja -C build
```

This makes `build/DLAIR.CVP`. Copy it into the `/PLUGINS` folder on the card.

On Ubuntu, `tools/ci/setup.sh` installs the same tools that GitHub uses to
build each release.

### The disc converter

`dlair-convert` is in `src/dlair/converter/`. It's plain C11 with no other
libraries, and builds on macOS, Linux and Windows:

```sh
cmake -S src/dlair/converter -B build-converter -DCMAKE_BUILD_TYPE=Release
cmake --build build-converter --config Release
```

This makes `build-converter/dlair-convert` (`dlair-convert.exe` on
Windows).

`CART-README.md` is the text the cart shows on the plugin's page. This
README starts with the same text.

### Tests

`test/run.sh` runs the plugin on a Mac against the starter kit's models
of the console and the card: the messages, and the settings page with
your `dlair.zip` and `DLAIR.DAT` (set kept on the card, the game started
again with it, the picture back after the page). The script's first lines
say what it needs.

## License

The plugin is under the GNU GPL, version 3 (`LICENSE`). `THIRD-PARTY.md`
lists the parts that came from elsewhere, and their licenses.
