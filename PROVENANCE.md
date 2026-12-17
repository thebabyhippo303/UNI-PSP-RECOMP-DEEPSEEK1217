# Provenance

This repository is a pre-release interpretation of a Nimbus bring-up task: handed the Nimbus Lifter Kit 07, hashi-lib, Eye of Providence v0.1 and Nimbus reference material, produce a Linux static recomp of *Naruto Shippuden: Ultimate Ninja Impact* (PSP, ULUS10582) that reaches a fight.

## What is ours (GPL-3.0-or-later)

Written from scratch for this task on 2026-12-17 (DeepSeek 1217):

- `host/host.h` — host structures and ABI declarations.
- `host/main.c` — CLI, ELF/program loading, boot thread setup, teardown.
- `host/machine.c` — guest fast memory, cooperative fiber threads with PSP-priority scheduling, virtual time/vblank pacing, synchronization wake logic, watchdog, lifted-core hook functions (`nimbus_psp_budget_expired`, `nimbus_psp_trap`, `nimbus_psp_hle_call`, …).
- `host/hle.c` — HLE implementations of the imported PSP user-mode services: ThreadMan threads/semaphores/event flags/mailboxes/callbacks/lightweight mutexes, SysMem allocation, module/stdio/IO/savedata/OSK utility, audio channel pacing, an ATRAC3plus RIFF/stream parser with silent PCM decode, GE/display/controller/UMD services, misc stubs.
- `host/hle_table.h` — import stub/NID table for ULUS10582 (addresses and NIDs derived from the user's own executable at lift time).
- `host/ge.c` — GE display-list decode driver over Eye of Providence's decoder, frame presentation through Eye of Providence + X11, PNG snapshots, flicker-free software performance HUD blended into the frame, internal resolution selector, fullscreen toggle, aspect-preserving scaling, audio timing hooks.
- `host/hud_font.h` — 5x7 bitmap font generated for the HUD.
- `launcher/launcher.py` — GTK3 graphical launcher (PIL-rendered banner, settings, PLAY, Build core, Controls/About dialogs).
- `input-tools/pgddec.c` — dev-only input-preparation helper that decrypts PGD data using the libkirk API.
- `scripts/*.sh` — dependency setup, EBOOT dump, lifting, PGD decryption, host build and launch scripts.

## External components (not bundled here)

| Component | Source | How it is used |
|---|---|---|
| Nimbus Lifter Kit 07 | https://github.com/thebabyhippo303/Nimbus-Lifter (user-supplied checkout, `NIMBUS_LIFTER`) | Translates the user's decrypted EBOOT ELF into C (`lift/source/`, `lift/media/relocated.elf`). Generated output stays local and is git-ignored. First use of the lifter was this port. |
| hashi-lib | https://github.com/thebabyhippo303/hashi-lib | Linked into the host for PSP disc (ISO/CSO) and memory-stick file I/O (`libhashi_psp_io.a`, `libhashi_psp_cso.a`). Fetched and built by `scripts/setup.sh`. |
| Eye of Providence v0.1 | https://github.com/thebabyhippo303/eye-of-providence (tag `v0.1.0`, commit `cc20849`, API v3) | Renderer shared library (`libsagas_live_graphics.so`), public headers (`include/providence/eop.h`), and the PSP GE decoder sources (`runtime/nimbus-psp-hle/src/ge/*.c`) compiled into the host by `scripts/build_host.sh`. The timed bring-up first built against the earlier private RC3 v0.1.0 snapshot (API v2) and then switched to the public repo (`scripts/build_eop.sh` builds it from source). |
| PPSSPP v2.0.1 AppImage | https://github.com/hrydgard/ppsspp/releases | Dev-only black-box input-preparation tool. `scripts/make_core.sh` runs it briefly with `DumpFileTypes=1` on the user's own ISO to obtain the decrypted EBOOT dump; no PPSSPP code is in the port. |
| PPSSPP libkirk | https://github.com/hrydgard/ppsspp (`ext/libkirk`, GPLv2) | Dev-only source fetched at build time by `scripts/setup.sh` to compile `tools/pgddec`, which decrypts the two `PSP_GAME/INSDIR` PGD archives using the vkeys the game itself passes to `sceIoIoctlAsync(0x04100001)`. Not linked into the host and not committed. |

## Reference material (read, not copied)

- Nimbus PSP HLE/runtime sources (`~/nimbus/runtime/nimbus-psp-hle`, host/PSP graphics) were consulted for behavior of thread scheduling, audio pacing, lightweight mutexes, savedata/OSK utility status flows and the GE callback contract. The host code here is an independent implementation against the Nimbus Lifter's documented C ABI; no Nimbus source file was copied line by line.
- `TNRP-Declassified-Recomp-Survival-Guide.md` (nimbusrecomp.org/textbook) for the general recomp workflow.
- TriBA sources were referenced for launcher ideas only; no TriBA code or launcher is included in this pre-release.

## Game data

No game code, executable, lifted translation, texture, audio, movie, ISO or save file is included. Every game-derived file is produced locally from the user's own ISO by the scripts and is excluded from git by `.gitignore`. The PGD vkeys used by `scripts/make_core.sh` are constants the game itself supplies at runtime to the PGD ioctl, not extracted secrets.

## License

Our contributions in this repository are licensed under the GNU General Public License v3.0 or later (see `LICENSE`). Third-party tooling fetched by the scripts keeps its own license.
