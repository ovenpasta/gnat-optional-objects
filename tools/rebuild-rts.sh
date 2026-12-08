#!/bin/bash
# Rebuild the GNAT run-time library (libgnat, libgnarl, static and shared)
# from gcc/build and install it into gcc/install, after a change under
# gcc/src/gcc/ada/libgnat or libgnarl (for example a new unit, which also
# needs an entry in the object lists of gcc/ada/Makefile.rtl, e.g.
# GNATRTL_NONTASKING_OBJS, and entries in rtsfind.ads if the compiler
# references it).
#
# Steps:
#   1. make all-gcc, so that gnat1 and the driver used to compile the run
#      time are up to date (the run time is compiled by build/gcc/gnat1);
#   2. remove the stamps of libada and of the gnatlib build, which makes
#      "make all-target-libada" set up build/gcc/ada/rts again (the source
#      links are recreated from the wildcards of ADA_INCLUDE_SRCS, so a new
#      file is picked up) and recompile every unit;
#   3. make install-target-libada, which replaces adalib and adainclude in
#      gcc/install (and the shared libraries);
#   4. sanity check: build and run a tasking program with gnatmake, which
#      also links the new unit System.Optional_Pins if it is present.
#
# gnat1 and gnatbind are installed by tools/rebuild.sh, not by this script:
# run tools/rebuild.sh first when the front end has changed too.
#
# Usage: tools/rebuild-rts.sh [-j N]
# Exits non-zero if the build, the installation or the check fails.

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../gcc" && pwd)
TC=${HOST_GNAT_DIR:-$(ls -d "$HOME"/.local/share/alire/toolchains/gnat_native_16* 2>/dev/null | head -1)}
JOBS=16

if [ "${1:-}" = "-j" ] && [ -n "${2:-}" ]; then
  JOBS=$2
fi

# The host GNAT must come first on PATH (see gcc/build.sh)
export PATH=$TC/bin:$PATH

TARGET=$("$ROOT/install/bin/gcc" -dumpmachine)

start=$(date +%s)

make -C "$ROOT/build" -j"$JOBS" all-gcc

rm -f "$ROOT/build/$TARGET/libada/stamp-libada" \
      "$ROOT/build/gcc/stamp-gnatlib-rts" \
      "$ROOT/build/gcc/stamp-gnatlib1-rts" \
      "$ROOT/build/gcc/stamp-gnatlib2-rts"

make -C "$ROOT/build" -j"$JOBS" all-target-libada
make -C "$ROOT/build" install-target-libada

# Sanity check with the installed tools
CHECK=$(mktemp -d "${TMPDIR:-/tmp}/rebuild-rts-check.XXXXXX")
trap 'rm -rf "$CHECK"' EXIT
cat >"$CHECK/rts_check.adb" <<'EOF'
with Ada.Text_IO;
procedure RTS_Check is
   task T is
      entry E (X : out Integer);
   end T;
   task body T is
   begin
      accept E (X : out Integer) do
         X := 42;
      end E;
   end T;
   V : Integer;
begin
   T.E (V);
   Ada.Text_IO.Put_Line ("rts ok" & V'Image);
end RTS_Check;
EOF
(cd "$CHECK" && PATH="$ROOT/install/bin:$PATH" gnatmake -q rts_check.adb \
   && ./rts_check | grep -q "rts ok 42")

end=$(date +%s)
echo "rebuild-rts.sh: run time rebuilt and installed in $((end - start))s"
