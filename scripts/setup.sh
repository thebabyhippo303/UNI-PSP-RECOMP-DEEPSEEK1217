#!/usr/bin/env bash
# Fetch and build the external tooling this port links against. Nothing game-derived is stored here.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS="${TOOLS_DIR:-$ROOT/tools}"
JOBS="${JOBS:-$(nproc)}"
mkdir -p "$TOOLS"

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing required command: $1" >&2; exit 1; }; }
for c in git cmake make gcc curl 7z Xvfb python3; do need "$c"; done
if ! command -v clang-20 >/dev/null 2>&1 && ! command -v clang >/dev/null 2>&1; then
  echo "missing clang (clang-20 recommended)" >&2; exit 1
fi

# 1. hashi-lib (PSP I/O: ISO/CSO disc reader and host file system) - https://github.com/thebabyhippo303/hashi-lib
HASHI="${HASHI_LIB:-$TOOLS/hashi-lib}"
if [ ! -d "$HASHI/.git" ]; then
  echo "== cloning hashi-lib"
  git clone --depth 1 https://github.com/thebabyhippo303/hashi-lib.git "$HASHI"
fi
if [ ! -f "$HASHI/build/components/psp-io/libhashi_psp_io.a" ] || [ ! -f "$HASHI/build/components/psp-cso/libhashi_psp_cso.a" ]; then
  echo "== building hashi-lib"
  cmake -S "$HASHI" -B "$HASHI/build" -DHASHI_BUILD_TESTS=OFF -DCMAKE_BUILD_TYPE=Release >/dev/null
  cmake --build "$HASHI/build" -j"$JOBS" >/dev/null
fi

# 2. PPSSPP AppImage (black-box dev tool, used only to dump the decrypted EBOOT of the user's own ISO)
if [ -z "${PPSSPP:-}" ]; then
  if [ -x "$TOOLS/ppsspp/squashfs-root/AppRun" ]; then
    PPSSPP="$TOOLS/ppsspp/squashfs-root/AppRun"
  elif [ -x "$TOOLS/ppsspp/AppRun" ]; then
    PPSSPP="$TOOLS/ppsspp/AppRun"
  else
    echo "== fetching PPSSPP v2.0.1 AppImage (for the EBOOT dump step)"
    mkdir -p "$TOOLS/ppsspp"
    curl -fL -o "$TOOLS/ppsspp/PPSSPP.AppImage" \
      https://github.com/hrydgard/ppsspp/releases/download/v2.0.1/PPSSPP-v2.0.1-anylinux-x86_64.AppImage
    chmod +x "$TOOLS/ppsspp/PPSSPP.AppImage"
    (cd "$TOOLS/ppsspp" && ./PPSSPP.AppImage --appimage-extract >/dev/null)
    rm -f "$TOOLS/ppsspp/PPSSPP.AppImage"
    PPSSPP="$TOOLS/ppsspp/squashfs-root/AppRun"
  fi
fi
[ -x "$PPSSPP" ] || { echo "PPSSPP executable not found: $PPSSPP" >&2; exit 1; }
echo "$PPSSPP" > "$TOOLS/ppsspp.path"

# 3. libkirk from PPSSPP (GPLv2 dev-only source, fetched at build time, used only by tools/pgddec to decrypt INSDIR PGD inputs)
KIRK="$TOOLS/libkirk"
if [ ! -f "$KIRK/kirk_engine.c" ]; then
  echo "== fetching PPSSPP libkirk sources (dev-only PGD decrypt helper)"
  mkdir -p "$KIRK"
  for f in AES.c AES.h SHA1.c SHA1.h amctrl.c amctrl.h bn.c ec.c kirk_common.h kirk_engine.c kirk_engine.h; do
    curl -fsSL -o "$KIRK/$f" "https://raw.githubusercontent.com/hrydgard/ppsspp/master/ext/libkirk/$f"
  done
fi
if [ ! -x "$TOOLS/pgddec" ] || [ "$ROOT/input-tools/pgddec.c" -nt "$TOOLS/pgddec" ]; then
  echo "== building tools/pgddec"
  gcc -O1 -w -I"$KIRK" -o "$TOOLS/pgddec" "$ROOT/input-tools/pgddec.c" \
    "$KIRK/AES.c" "$KIRK/SHA1.c" "$KIRK/amctrl.c" "$KIRK/bn.c" "$KIRK/ec.c" "$KIRK/kirk_engine.c"
fi

# 4. Nimbus Lifter Kit 07 (official tooling, not bundled) - point NIMBUS_LIFTER at your kit checkout
LIFTER="${NIMBUS_LIFTER:-}"
if [ -z "$LIFTER" ]; then
  for cand in "$TOOLS/nimbus-lifter-07" "$HOME/nimbus-lifter-07"; do
    if [ -x "$cand/nimbus-lift" ]; then LIFTER="$cand"; break; fi
  done
fi
[ -n "$LIFTER" ] && [ -x "$LIFTER/nimbus-lift" ] || {
  echo "Nimbus Lifter Kit 07 not found. Set NIMBUS_LIFTER=/path/to/nimbus-lifter-07" >&2; exit 1; }
echo "$LIFTER" > "$TOOLS/lifter.path"
echo "== lifter: $LIFTER"

# 5. Eye of Providence v0.1 release (renderer, official tooling, not bundled)
EOP="${EOP_DIR:-$HOME/eye-of-providence-release}"
[ -f "$EOP/linux/lib/libsagas_live_graphics.so" ] || { echo "Eye of Providence not found at $EOP (set EOP_DIR)" >&2; exit 1; }
[ -f "$EOP/source/runtime/nimbus-psp-hle/src/ge/ge_decoder.c" ] || { echo "Eye of Providence source tree incomplete at $EOP" >&2; exit 1; }
echo "$EOP" > "$TOOLS/eop.path"
echo "== eye of providence: $EOP"
echo "setup ok"
