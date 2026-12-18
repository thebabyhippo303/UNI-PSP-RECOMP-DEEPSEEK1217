# UNI-PSP-RECOMP-DEEPSEEK1217

A Linux native static-recomp test port of **Naruto Shippuden: Ultimate Ninja Impact** (PSP, ULUS10582), built during a timed Nimbus bring-up task (DeepSeek 1217, 2026-12-17) with:

- **Nimbus Lifter Kit 07** — translates the game's PSP Allegrex executable to C (`lifted.o`)
- **hashi-lib** — PSP disc (ISO/CSO) and memory-stick I/O
- **Eye of Providence v0.1** — shared renderer (PSP GE display-list decoder + EOP graphics backend)
- A small original host runtime (`host/`) that supplies PSP memory, threads, synchronization, HLE services and a presentation window

License: **GPL-3.0** for our contributions. Official tooling lives in its own repositories. See [PROVENANCE.md](PROVENANCE.md).

[Quick start](#quick-start) · [Launcher](#launcher) · [Controls](#controls) · [Current status](#current-status)

## Ultimate Road gameplay

<p align="center">
  <a href="docs/screenshots/ultimate-road.png"><img src="docs/screenshots/ultimate-road.png" width="49%" alt="Naruto opens a treasure chest on the Ultimate Road map and reveals the next mission"></a>
  <a href="docs/screenshots/mission-start.png"><img src="docs/screenshots/mission-start.png" width="49%" alt="The Mission Start banner appears over Naruto in the training field"></a>
  <br>
  <a href="docs/screenshots/jump.png"><img src="docs/screenshots/jump.png" width="49%" alt="Naruto jumps above the path during the first movement exercise"></a>
  <a href="docs/screenshots/ninja-dash.png"><img src="docs/screenshots/ninja-dash.png" width="49%" alt="White speed trails surround Naruto as he completes the Ninja Dash exercise"></a>
</p>

Captured directly from the Linux port at **2× resolution (960 × 544)**. The route follows the Ultimate Road map into the jump and Ninja Dash lessons in **A Test of Strength**. Select a screenshot to open it at full size.

## Bring your own disc

This repository includes source, scripts and screenshots. It ships no ISO, no decrypted executable, no lifted core, no decrypted install data and no third-party binaries. The build scripts derive everything locally from **your own copy of the game disc** and the official tooling installed on your machine.

## Requirements

- Linux x86_64 with an X11 desktop (Xvfb is used during input preparation).
  On a Wayland-only desktop, run Xwayland as a window and point the game at
  it: `Xwayland :12 -geometry 960x544 -noreset -shm &` then
  `DISPLAY=:12 scripts/run.sh ISO`. With no window manager there, give the
  game window keyboard focus once (`DISPLAY=:12 xdotool search --name Naruto
  windowfocus`).
- `clang-20` (or `clang`), `gcc`, `cmake`, `make`, `git`, `7z` (p7zip-full), `curl`, `python3`, `Xvfb`
- Development packages: X11 (`libx11-dev`), libpng (`libpng-dev`), pthread, dl
- [Nimbus Lifter Kit 07](https://github.com/thebabyhippo303/Nimbus-Lifter) (`nimbus-lifter-07` checkout; set `NIMBUS_LIFTER`; first use of the lifter is this repo)
- [Eye of Providence v0.1](https://github.com/thebabyhippo303/eye-of-providence) (set `EOP_DIR`, or let `scripts/build_eop.sh` clone tag `v0.1.0`, bootstrap Dawn/dav1d and build `libsagas_live_graphics.so`; ~25 min first build)
- About 4 GB free disk for the lifted core and decrypted install data

## Quick start

```sh
export NIMBUS_LIFTER=/path/to/nimbus-lifter-07
export EOP_DIR=/path/to/eye-of-providence-release

# 1. fetch/build dependencies (hashi-lib, PPSSPP AppImage for the EBOOT dump, dev-only PGD helper)
# 2. dump + lift your own ISO and compile the lifted core
# 3. decrypt the two INSDIR archives with the vkeys the game itself supplies
# 4. build the host binary
scripts/build_all.sh /path/to/Naruto\ Shippuden\ -\ Ultimate\ Ninja\ Impact\ \(USA\).iso

scripts/run.sh /path/to/Naruto\ Shippuden\ -\ Ultimate\ Ninja\ Impact\ \(USA\).iso

# or open the graphical launcher (PLAY, ISO picker, resolution/window/HUD/fullscreen settings)
scripts/launcher.sh
```

Individual steps:

| Script | What it does |
|---|---|
| `scripts/setup.sh` | Clones/builds `hashi-lib` into `tools/`, downloads PPSSPP v2.0.1 AppImage (black-box, only to dump the decrypted EBOOT of your own disc), fetches PPSSPP `libkirk` sources at build time and builds `tools/pgddec`, locates the Lifter Kit and Eye of Providence |
| `scripts/build_eop.sh` | Clones the public Eye of Providence `v0.1.0` repo if needed, bootstraps its Dawn/dav1d dependencies and builds `libsagas_live_graphics.so` |
| `scripts/make_core.sh ISO [--force]` | Runs PPSSPP briefly with `DumpFileTypes=1` to obtain `work/ULUS10582.elf`; runs `nimbus-lift --target psp --input ... --out lift --units 64`; verifies `SOURCE-SHA256SUMS` and compiles `lift/source/lifted.o`; decrypts `PSP_GAME/INSDIR/0007.BIN` and `0012.BIN` into `work/decrypted/` |
| `scripts/build_host.sh` | Compiles `host/*.c` and links against `lift/source/lifted.o`, hashi-lib and Eye of Providence |
| `scripts/run.sh ISO [opts]` | Launches `build/nimbus_impact_host` with the lifted core, your ISO, the memory-stick folder and decrypted inputs |
| `scripts/launcher.sh` | Opens the GTK3 graphical launcher (`launcher/launcher.py`): PLAY, Choose ISO, Build core, internal resolution, window size, fullscreen, HUD, Controls and About dialogs |

All generated data stays under `work/`, `lift/`, `build/` and `tools/`, which are git-ignored.

## Launcher

![The Ultimate Ninja Impact GTK launcher showing the core, install data and renderer ready with 2× resolution selected](docs/screenshots/launcher.png)

## Controls

Game pad (PSP):

| PSP | Key |
|---|---|
| D-pad | Arrow keys |
| Analog stick | `I` / `J` / `K` / `L` (north, west, south, east) |
| Cross (confirm) | `Z` or `Space` |
| Circle | `X` |
| Square | `A` |
| Triangle | `S` |
| Start | `Enter` |
| Select | `BackSpace` |
| L / R | `Q` / `E` |
| Quit | `Escape` |

Host features:

| Key | Action |
|---|---|
| `F1` | Toggle the performance HUD (FPS, frame time, emulation time, internal resolution, window size) |
| `F2` | Cycle internal resolution: 1x (480x272) → 2x (960x544) → 3x (1440x816) → 4x (1920x1088) → 6x (2880x1632) → 8x / 4K (3840x2176) |
| `F11` or `Alt+Enter` | Toggle fullscreen |
| — | Window is resizable; the picture keeps its aspect ratio with black bars |

The HUD is rendered in software straight into the presented frame (single `XPutImage`, no flicker), not by the game, and is on by default. Extra host flags: `--scale N`, `--window WxH`, `--fullscreen`, `--no-hud`.

## Source layout

```
host/host.h        shared structures and host/ABI declarations
host/main.c        argument parsing, ELF/program loading, boot thread, shutdown
host/machine.c     fast guest memory, fiber threads with PSP priority scheduling,
                   virtual clock/vblanks, sync-object wake logic, watchdog, lifted-core hooks
host/hle.c         HLE services (ThreadMan, semaphores, event flags, callbacks, lwmutex,
                   SysMem, IO, savedata/OSK utility, audio pacing, sceAtrac3plus streaming,
                   sceGe/sceDisplay/sceCtrl/sceUmd, misc stubs)
host/hle_table.h   import NID/stub table generated for ULUS10582
host/ge.c          GE display-list decoder driving, Eye of Providence submission,
                   X11 presentation, HUD, resolution selector, fullscreen, audio timing
tools/pgddec.c     dev-only PGD input decryptor source (built against fetched libkirk)
scripts/           setup / core / host build / run scripts
```

## Timeline (timed bring-up, Owner's clock)

- Task start: 2026-12-17 01:16:10 CST.
- Initial repository push (`798d625`, host runtime + scripts + provenance + HUD/resolution/fullscreen): **~2.5 hours elapsed** (2 h 36 m 49 s).
- Input tap fix (`3d09a22`, two-frame tap hold so X X registers as Ninja Dash): ~2 h 38 m elapsed.
- README timeline record: **2 h 40 m elapsed** (Owner's clock).
- Flicker-free software HUD, graphical launcher, Nimbus-Lifter repo link: **2 h 55 m elapsed**.
- 4K internal resolution (8x, 3840×2176) + switched build to the public Eye of Providence `v0.1.0` repo (API v3, commit `cc20849`): **3 h 20 m elapsed**.
- At **200 minutes**, the estimated DeepSeek V4.1 Flash API cost was **$5.36 USD**. We prorated the $6.73 combined total across the 251 timed minutes for UNI and [Ben 10](https://github.com/thebabyhippo303/Ben10-UA-DSF1217).
- Later commits record the elapsed time the Owner gives before each push.

## Current status

Work in progress, built to reach a first playable fight:

- Boots the game through the splash, title, menus and tutorial into the 3D overworld with working GE rendering and input.
- Known gaps: audio is silent (ATRAC streams are parsed and paced, PCM is zeroed); several PSP services are stubs; save data is minimal; some mission/battle transitions are still being fixed.
- Host features implemented: flicker-free software performance HUD (FPS, frame/emu ms, internal resolution, window size), internal resolution selector 1x–4K (up to 8x, 3840×2176), fullscreen, resizable aspect-fit window, 2-frame minimum tap hold so X X dashes work, priority-aware thread scheduler, proper lightweight mutexes, 5-second thread-state watchdog in the log.
- Graphical launcher implemented: banner, PLAY, Choose ISO, Build core (streams `scripts/build_all.sh` log), resolution/window/fullscreen/HUD settings, Controls and About & provenance dialogs, GitHub link.

## License and provenance

Our host runtime, scripts and helper are licensed **GPL-3.0-or-later** (see `LICENSE`). They are original work for this task; the external tools (Nimbus Lifter, hashi-lib, Eye of Providence) are not bundled and remain under their own terms. See [PROVENANCE.md](PROVENANCE.md) for exactly what came from where.
