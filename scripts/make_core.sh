#!/usr/bin/env bash
# Turn the user's own ISO into the lifted core and decrypted install data.
#   usage: scripts/make_core.sh /path/to/ULUS10582.iso [--force]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS="${TOOLS_DIR:-$ROOT/tools}"
WORK="${WORK:-$ROOT/work}"
JOBS="${JOBS:-$(nproc)}"
CC="${CC:-clang-20}"

ISO="${ISO:-${1:-}}"
FORCE="${2:-}"
[ -n "$ISO" ] && [ -f "$ISO" ] || { echo "usage: $0 /path/to/game.iso [--force]" >&2; exit 1; }
ISO="$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")"
mkdir -p "$WORK"

# Paths discovered by setup.sh (or overridden by env)
PPSSPP="${PPSSPP:-$(cat "$TOOLS/ppsspp.path" 2>/dev/null || true)}"
LIFTER="${NIMBUS_LIFTER:-$(cat "$TOOLS/lifter.path" 2>/dev/null || true)}"
[ -x "$PPSSPP" ] || { echo "PPSSPP not configured; run scripts/setup.sh" >&2; exit 1; }
[ -x "$LIFTER/nimbus-lift" ] || { echo "Nimbus Lifter not configured; run scripts/setup.sh" >&2; exit 1; }
[ -x "$TOOLS/pgddec" ] || { echo "pgddec not built; run scripts/setup.sh" >&2; exit 1; }

# 1. Decrypted EBOOT ELF (input preparation via PPSSPP's own DumpFileTypes=1 dump of the user's disc)
if [ ! -f "$WORK/ULUS10582.elf" ] || [ "$FORCE" = "--force" ]; then
  echo "== dumping decrypted EBOOT from $ISO"
  BOOT="$WORK/ppsspp-boot"
  rm -rf "$BOOT"
  mkdir -p "$BOOT"/{config,data,cache,state,tmp}
  cat > "$BOOT/reference.ini" <<'EOF'
[General]
DumpFileTypes = 1
CheckForNewVersion = False
FirstRun = False

[Sound]
Enable = False
EOF
  Xvfb -displayfd 3 -screen 0 640x480x24 -nolisten tcp -ac 3>"$BOOT/display" >/dev/null 2>&1 &
  XVFB_PID=$!
  for i in $(seq 1 40); do [ -s "$BOOT/display" ] && break; sleep 0.1; done
  DISP=":$(cat "$BOOT/display")"
  env DISPLAY="$DISP" \
      XDG_CONFIG_HOME="$BOOT/config" XDG_DATA_HOME="$BOOT/data" XDG_CACHE_HOME="$BOOT/cache" \
      XDG_STATE_HOME="$BOOT/state" TMPDIR="$BOOT/tmp" \
      SDL_VIDEODRIVER=x11 SDL_AUDIODRIVER=dummy LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=4 \
      DISABLE_AUTO_UPDATES=1 APPIMAGE_DEBUG=0 APPRUN_DEBUG=0 \
      "$PPSSPP" --windowed --graphics=software --xres 480 --yres 272 \
      --appendconfig="$BOOT/reference.ini" "$ISO" >/dev/null 2>&1 &
  APP_PID=$!
  DUMP=""
  for i in $(seq 1 80); do
    sleep 0.5
    DUMP="$(find "$BOOT/config" -type f -name '*_EBOOT.BIN' -size +1M 2>/dev/null | head -1 || true)"
    [ -n "$DUMP" ] && break
  done
  kill "$APP_PID" 2>/dev/null || true
  wait "$APP_PID" 2>/dev/null || true
  kill "$XVFB_PID" 2>/dev/null || true
  wait "$XVFB_PID" 2>/dev/null || true
  [ -n "$DUMP" ] && [ -f "$DUMP" ] || { echo "EBOOT dump did not appear under $BOOT/config" >&2; exit 1; }
  cp "$DUMP" "$WORK/ULUS10582.elf"
  head -c 4 "$WORK/ULUS10582.elf" | od -An -tx1 | grep -q '7f 45 4c 46' || { echo "dumped EBOOT is not an ELF" >&2; exit 1; }
  rm -rf "$BOOT"
  echo "   ELF: $WORK/ULUS10582.elf ($(stat -c%s "$WORK/ULUS10582.elf") bytes)"
fi

# 2. Lift the executable with Nimbus Lifter Kit 07 and compile lifted.o
if [ ! -f "$ROOT/lift/source/lifted.o" ] || [ "$FORCE" = "--force" ]; then
  echo "== lifting with $LIFTER/nimbus-lift"
  rm -rf "$ROOT/lift"
  "$LIFTER/nimbus-lift" --target psp --input "$WORK/ULUS10582.elf" --out "$ROOT/lift" --units 64
  echo "== compiling lifted source"
  ( cd "$ROOT/lift/source" && sha256sum --check --strict --quiet SOURCE-SHA256SUMS && make -j"$JOBS" CC="$CC" )
fi
[ -f "$ROOT/lift/source/lifted.o" ] || { echo "lift failed: $ROOT/lift/source/lifted.o missing" >&2; exit 1; }
[ -f "$ROOT/lift/media/relocated.elf" ] || { echo "lift failed: $ROOT/lift/media/relocated.elf missing" >&2; exit 1; }

# 3. Decrypt the two INSDIR PGD archives with the vkeys the game itself supplies to ioctl 0x04100001
if [ ! -f "$WORK/decrypted/0007.dec" ] || [ ! -f "$WORK/decrypted/0012.dec" ] || [ "$FORCE" = "--force" ]; then
  echo "== decrypting INSDIR PGD data"
  mkdir -p "$WORK/decrypted" "$WORK/insdir"
  rm -rf "$WORK/insdir"/*
  7z x -y -o"$WORK/insdir" "$ISO" "PSP_GAME/INSDIR/0007.BIN" "PSP_GAME/INSDIR/0012.BIN" >/dev/null
  "$TOOLS/pgddec" "$WORK/insdir/PSP_GAME/INSDIR/0007.BIN" "$WORK/decrypted/0007.dec" 789abcdef0123456789abcdef0123456
  "$TOOLS/pgddec" "$WORK/insdir/PSP_GAME/INSDIR/0012.BIN" "$WORK/decrypted/0012.dec" 0123456789abcdef0123456789abcdef
  rm -rf "$WORK/insdir"
fi
echo "core inputs ready:"
ls -la "$WORK/ULUS10582.elf" "$ROOT/lift/source/lifted.o" "$ROOT/lift/media/relocated.elf" "$WORK/decrypted/0007.dec" "$WORK/decrypted/0012.dec"
