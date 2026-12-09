#!/bin/bash
# Regression check without DejaGnu: run a semantic check (gcc -c -gnatc) on
# every gcc/testsuite/gnat.dg/*.adb with a baseline compiler and with the
# new compiler in gcc/install, and report every file whose exit status or
# compiler output differs.
#
# The options from the test's "dg-options" and "dg-additional-options"
# lines are added (gnatmake-only words -cargs/-margs/-largs are dropped),
# unless --no-dg-options is given. Both compilers get identical options.
#
# Baselines:
#   pristine  (default) the driver from gcc/install with the pristine gnat1
#             in $PRISTINE_GNAT1_DIR (default gcc/pristine), passed with -B.
#             gcc/pristine/gnat1 is "strip -o" of the gnat1 that gcc/build.sh
#             built and installed from GCC 16.1.0 (upstream tag releases/gcc-16.1.0, 6afcc4f6d; "GCC 16.1.0
#             pristine"), taken before any source change; its SHA-256 is in
#             gcc/pristine/gnat1.sha256.
#   host      the Alire GNAT 16.1.0 used to build the compiler. Expect
#             differences on -flto tests: gcc/build was configured with
#             --disable-lto.
#
# Canary: before the comparison, a unit using "null or" is checked with
# -gnats -gnatX0 by both compilers. The baseline must reject it and the new
# compiler must accept it; otherwise the script stops with status 2, so a
# run that compares a compiler with itself cannot pass silently.
#
# Usage: tools/compare-gnatdg.sh [--baseline host|pristine] [--no-dg-options]
#          [--extra "OPTIONS"] [--specs] [--out DIR] [-j N]
#   --extra   add OPTIONS to every compilation (e.g. "-gnatX0")
#   --specs   also check gnat.dg/specs/*.ads
#   --out     keep per-file results in DIR (default: a temporary directory)
# Exits 1 if there is any difference, 2 on a usage or canary failure, 0
# otherwise.

set -u

ROOT=${GNAT_OPT_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
DG=$ROOT/gcc/src/gcc/testsuite/gnat.dg
HOST_BIN=${HOST_GNAT_DIR:-$(ls -d "$HOME"/.local/share/alire/toolchains/gnat_native_16* 2>/dev/null | head -1)}/bin
NEW_BIN=$ROOT/gcc/install/bin

BASELINE=pristine
PRISTINE_GNAT1_DIR=${PRISTINE_GNAT1_DIR:-$ROOT/gcc/pristine}
USE_DG_OPTIONS=1
SPECS=0
EXTRA=""
OUT=""
JOBS=16

while [ $# -gt 0 ]; do
  case $1 in
    --baseline) BASELINE=$2; shift 2 ;;
    --no-dg-options) USE_DG_OPTIONS=0; shift ;;
    --extra) EXTRA=$2; shift 2 ;;
    --specs) SPECS=1; shift ;;
    --out) OUT=$2; shift 2 ;;
    -j) JOBS=$2; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

case $BASELINE in
  host)
    BASE_CMD="$HOST_BIN/gcc" ;;
  pristine)
    if [ ! -x "${PRISTINE_GNAT1_DIR:-}/gnat1" ]; then
      echo "set PRISTINE_GNAT1_DIR to a directory holding the pristine gnat1" >&2
      exit 2
    fi
    BASE_CMD="$NEW_BIN/gcc -B$PRISTINE_GNAT1_DIR/" ;;
  *)
    echo "unknown baseline: $BASELINE" >&2; exit 2 ;;
esac
NEW_CMD="$NEW_BIN/gcc"

if [ -z "$OUT" ]; then
  OUT=$(mktemp -d "${TMPDIR:-/tmp}/compare-gnatdg.XXXXXX")
fi
# The results are written from other directories: make DIR absolute, and
# refuse a directory inside the GCC source tree
OUT=$(realpath -m -- "$OUT")
case $OUT/ in
  $ROOT/gcc/src/*)
    echo "$0: --out DIR must not be inside $ROOT/gcc/src: $OUT" >&2; exit 2 ;;
esac
mkdir -p "$OUT/base" "$OUT/new" "$OUT/work"

# Canary: must be rejected by the baseline and accepted by the new compiler

mkdir -p "$OUT/canary"
cat >"$OUT/canary/canary.ads" <<'CANARY'
package Canary is
   type T is record
      A : Integer;
   end record;
   X : null or T;
end Canary;
CANARY
(cd "$OUT/canary" && $BASE_CMD -c -gnats -gnatX0 canary.ads) \
  >"$OUT/canary/base.out" 2>&1
canary_base=$?
(cd "$OUT/canary" && $NEW_CMD -c -gnats -gnatX0 canary.ads) \
  >"$OUT/canary/new.out" 2>&1
canary_new=$?
if [ $canary_base -eq 0 ] || [ $canary_new -ne 0 ] \
  || ! grep -q "error:" "$OUT/canary/base.out"
then
  echo "CANARY FAILED: baseline status $canary_base (must reject 'null or')," \
       "new status $canary_new (must accept it)" >&2
  echo "Is the baseline really a pristine compiler, and the new one built?" >&2
  exit 2
fi

FILES=$(cd "$DG" && ls *.adb)
if [ $SPECS -eq 1 ]; then
  FILES="$FILES $(cd "$DG" && ls specs/*.ads)"
fi

# check_one FILE: compile FILE (relative to gnat.dg) with both compilers.
# Writes <name>.rc and <name>.out in $OUT/base and $OUT/new.
check_one () {
  local rel=$1 name opts dir src
  name=${rel//\//_}
  src=$DG/$rel
  opts=$EXTRA
  if [ "$USE_DG_OPTIONS" -eq 1 ]; then
    opts=$(grep -o -E '\{ *dg-(additional-)?options +"[^"]*"' "$src" \
             | sed -E 's/.*options +"([^"]*)"/\1/' | tr '\n' ' ' \
             | sed -E 's/(^| )-(cargs|margs|largs)( |$)/ /g')
    opts="$EXTRA $opts"
  fi
  for which in base new; do
    if [ $which = base ]; then cmd=$BASE_CMD; else cmd=$NEW_CMD; fi
    dir=$OUT/work/$name.$which
    mkdir -p "$dir"
    (cd "$dir" && timeout 120 $cmd -c -gnatc $opts -I"$(dirname "$src")" \
       "$src") >"$OUT/$which/$name.out" 2>&1
    echo $? >"$OUT/$which/$name.rc"
    rm -rf "$dir"
  done
}
export -f check_one
export DG OUT BASE_CMD NEW_CMD USE_DG_OPTIONS EXTRA

printf '%s\n' $FILES | xargs -P "$JOBS" -I{} bash -c 'check_one "$1"' _ {}

total=0; both_ok=0; both_fail=0; status_diff=0; output_diff=0
: >"$OUT/differences.txt"
for rel in $FILES; do
  name=${rel//\//_}
  total=$((total + 1))
  rb=$(cat "$OUT/base/$name.rc"); rn=$(cat "$OUT/new/$name.rc")
  if [ "$rb" != "$rn" ]; then
    status_diff=$((status_diff + 1))
    echo "STATUS $rel: baseline=$rb new=$rn" >>"$OUT/differences.txt"
  elif ! cmp -s "$OUT/base/$name.out" "$OUT/new/$name.out"; then
    output_diff=$((output_diff + 1))
    echo "OUTPUT $rel (status $rb)" >>"$OUT/differences.txt"
  elif [ "$rb" = 0 ]; then
    both_ok=$((both_ok + 1))
  else
    both_fail=$((both_fail + 1))
  fi
done

echo "Baseline: $BASELINE ($BASE_CMD); dg-options: $USE_DG_OPTIONS;" \
     "extra options: ${EXTRA:-none}"
echo "Files checked:            $total"
echo "Same result, both pass:   $both_ok"
echo "Same result, both fail:   $both_fail"
echo "Exit status differs:      $status_diff"
echo "Same status, output diff: $output_diff"
echo "Results in $OUT"
if [ $((status_diff + output_diff)) -ne 0 ]; then
  cat "$OUT/differences.txt"
  exit 1
fi
exit 0
