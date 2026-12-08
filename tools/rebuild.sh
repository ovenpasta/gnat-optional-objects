#!/bin/bash
# Incremental rebuild of the GNAT front end after source edits in
# gcc/src/gcc/ada, and installation of the result into gcc/install.
#
# Runs "make all-gcc" from the top of the existing build tree, so that the
# same flags as in the original build (-g -O2 etc.) are used (running make
# directly in build/gcc would compile with -g only).  This rebuilds gnat1
# and gnatbind and anything else in build/gcc that is out of date.  The make
# rules take care of regenerating the gen_il outputs (sinfo-nodes.ad[sb],
# nmake.ad[sb], seinfo*.ad[sb], einfo-entities.ad[sb], sinfo.h, einfo.h)
# when any gen_il* source changes, and of recompiling every unit that
# depends on a changed spec (via the generated .Po dependency files).
#
# Only gnat1 and gnatbind are installed.  The run-time library and the
# gnattools (gnatmake, gnatlink, ...) are not rebuilt: front-end edits do not
# affect them.  Run the full build (gcc/build.sh) if the run time is edited.
#
# Usage: tools/rebuild.sh [-j N]
# Exits non-zero if the build or the installation fails.

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../gcc" && pwd)
TC=${HOST_GNAT_DIR:-$(ls -d "$HOME"/.local/share/alire/toolchains/gnat_native_16* 2>/dev/null | head -1)}
JOBS=16

if [ "${1:-}" = "-j" ] && [ -n "${2:-}" ]; then
  JOBS=$2
fi

# The host GNAT must come first on PATH (see gcc/build.sh)
export PATH=$TC/bin:$PATH

BUILD=$ROOT/build/gcc
TARGET=$("$ROOT/install/bin/gcc" -dumpmachine)
VERSION=$("$ROOT/install/bin/gcc" -dumpversion)
LIBEXEC=$ROOT/install/libexec/gcc/$TARGET/$VERSION
BINDIR=$ROOT/install/bin

start=$(date +%s)

make -C "$ROOT/build" -j"$JOBS" all-gcc

# Install atomically, so an interrupted copy never leaves a broken compiler
install -m 755 "$BUILD/gnat1" "$LIBEXEC/gnat1.new"
mv -f "$LIBEXEC/gnat1.new" "$LIBEXEC/gnat1"
install -m 755 "$BUILD/gnatbind" "$BINDIR/gnatbind.new"
mv -f "$BINDIR/gnatbind.new" "$BINDIR/gnatbind"

# Sanity check: the installed driver and gnat1 compile a trivial unit to
# an object file
CHECK=$(mktemp -d "${TMPDIR:-/tmp}/rebuild-check.XXXXXX")
trap 'rm -rf "$CHECK"' EXIT
printf 'procedure Rebuild_Check is\nbegin\n   null;\nend Rebuild_Check;\n' \
  >"$CHECK/rebuild_check.adb"
(cd "$CHECK" && "$ROOT/install/bin/gcc" -c rebuild_check.adb)
test -s "$CHECK/rebuild_check.o"

end=$(date +%s)
echo "rebuild.sh: gnat1 and gnatbind rebuilt and installed in $((end - start))s"
