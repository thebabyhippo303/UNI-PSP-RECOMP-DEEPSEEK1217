#!/usr/bin/env bash
# Build the host runtime and link it against the lifted core, hashi-lib and Eye of Providence.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS="${TOOLS_DIR:-$ROOT/tools}"
WORK="${WORK:-$ROOT/work}"
CC="${CC:-clang-20}"
command -v "$CC" >/dev/null 2>&1 || CC=clang

HASHI="${HASHI_LIB:-$TOOLS/hashi-lib}"
EOP="${EOP_DIR:-$(cat "$TOOLS/eop.path" 2>/dev/null || echo "$HOME/eye-of-providence-release")}"
LIFT="$ROOT/lift"
GE="$EOP/source/runtime/nimbus-psp-hle/src/ge"

[ -f "$LIFT/source/lifted.o" ] || { echo "missing $LIFT/source/lifted.o; run scripts/make_core.sh first" >&2; exit 1; }
[ -f "$HASHI/build/components/psp-io/libhashi_psp_io.a" ] || { echo "missing hashi-lib build; run scripts/setup.sh" >&2; exit 1; }
[ -f "$EOP/linux/lib/libsagas_live_graphics.so" ] || { echo "missing Eye of Providence at $EOP" >&2; exit 1; }

mkdir -p "$ROOT/build"
echo "== building host"
"$CC" -O2 -g \
  -I"$ROOT/host" \
  -I"$LIFT/source/cpu/include" -I"$LIFT/source/cpu/src" -I"$LIFT/source/split" \
  -I"$EOP/source/runtime/nimbus-psp-hle/include" \
  -I"$EOP/linux/include" -I"$EOP/linux/include/providence" \
  -I"$HASHI/components/psp-io/include" \
  "$ROOT/host/main.c" "$ROOT/host/machine.c" "$ROOT/host/hle.c" "$ROOT/host/ge.c" \
  "$LIFT/source/lifted.o" \
  "$GE/ge_decoder.c" "$GE/ge_ops.c" "$GE/ge_validate.c" "$GE/ge_vtx.c" "$GE/tex_decode.c" "$GE/tex_key.c" \
  "$HASHI/build/components/psp-io/libhashi_psp_io.a" "$HASHI/build/components/psp-cso/libhashi_psp_cso.a" \
  -L"$EOP/linux/lib" -lsagas_live_graphics -Wl,-rpath,"$EOP/linux/lib" \
  -lX11 -lpng16 -lm -lpthread -ldl \
  -o "$ROOT/build/nimbus_impact_host"
echo "built: $ROOT/build/nimbus_impact_host"
