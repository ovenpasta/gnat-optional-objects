#!/bin/bash
# Companion of compare-gnatdg.sh with full code generation: compile every
# gcc/testsuite/gnat.dg/*.adb with "gcc -c" (dg-options added) using the
# pristine gnat1 (gcc/pristine, via -B) and the new one (gcc/install), and
# report every file whose exit status, compiler messages or object files
# (compared after objcopy --strip-debug, since debug info records the
# compilation directory) differ. compare-gnatdg.sh uses -gnatc, so it does
# not exercise the expander; this script does.
#
# Canary: before the comparison, a unit using "null or" is compiled (with
# -gnatX0 and code generation) by both compilers; the baseline must reject
# it and the new compiler must accept it and produce an object file,
# otherwise the script stops with status 2.
#
# Usage: tools/compare-gnatdg-codegen.sh OUT_DIR ["EXTRA OPTIONS"]
# (OUT_DIR may be relative to the current directory; it is made absolute)
# Prints one line per difference (STATUS, OUTPUT or OBJECT), then the
# number of source files, of files compiled successfully by both compilers
# and of object files compared. Exits 1 if there is any difference, 2 on a
# canary failure, 0 otherwise.
ROOT=${GNAT_OPT_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
DG=$ROOT/gcc/src/gcc/testsuite/gnat.dg
OUT=${1:-}; EXTRA=${2:-}
if [ -z "$OUT" ]; then
  echo "usage: $0 OUT_DIR [\"EXTRA OPTIONS\"]" >&2; exit 2
fi
# OUT_DIR is used from other directories below (the compilations run in
# $DG): make it absolute, relative to the caller's directory, and refuse a
# directory inside the GCC source tree (a relative OUT_DIR once wrote the
# results into gnat.dg and compared nothing)
OUT=$(realpath -m -- "$OUT")
case $OUT/ in
  $ROOT/gcc/src/*)
    echo "$0: OUT_DIR must not be inside $ROOT/gcc/src: $OUT" >&2; exit 2 ;;
esac
mkdir -p $OUT
: > $OUT/objects.txt
: > $OUT/differences.txt

# Canary: must be rejected by the baseline and compiled by the new compiler

mkdir -p $OUT/canary
cat > $OUT/canary/canary.ads <<'CANARY'
package Canary is
   type T is record
      A : Integer;
      Next : null or T;
   end record;
   X : null or T;
end Canary;
CANARY
(cd $OUT/canary && $ROOT/gcc/install/bin/gcc -B$ROOT/gcc/pristine/ -c -gnatX0 \
   canary.ads) > $OUT/canary/base.out 2>&1
canary_base=$?
rm -f $OUT/canary/canary.o
(cd $OUT/canary && $ROOT/gcc/install/bin/gcc -c -gnatX0 canary.ads) \
  > $OUT/canary/new.out 2>&1
canary_new=$?
if [ $canary_base -eq 0 ] || [ $canary_new -ne 0 ] \
   || [ ! -s $OUT/canary/canary.o ]; then
  echo "CANARY FAILED: baseline status $canary_base (must reject 'null or')," \
       "new status $canary_new (must accept it and generate code)" >&2
  exit 2
fi
one () {
  f=$1; n=${f%.adb}
  opts=$(grep -o -E '\{ *dg-(additional-)?options +"[^"]*"' "$DG/$f" | sed -E 's/.*options +"([^"]*)"/\1/' | tr '\n' ' ' | sed -E 's/(^| )-(cargs|margs|largs)( |$)/ /g')
  for w in base new; do
    d=$OUT/$n.$w; mkdir -p $d
    if [ $w = base ]; then B="-B$ROOT/gcc/pristine/"; else B=""; fi
    (cd $d && timeout 120 $ROOT/gcc/install/bin/gcc $B -c $EXTRA $opts -I$DG $DG/$f) > $d/out 2>&1
    echo $? > $d/rc
  done
  if ! cmp -s $OUT/$n.base/rc $OUT/$n.new/rc; then echo "STATUS $f"
  elif ! cmp -s $OUT/$n.base/out $OUT/$n.new/out; then echo "OUTPUT $f"
  else
    [ "$(cat $OUT/$n.base/rc)" = 0 ] && echo "$f" >> $OUT/both_ok.txt
    for o in $OUT/$n.base/*.o; do [ -e "$o" ] || continue
      echo "$f $(basename $o)" >> $OUT/objects.txt
      b=$(basename $o); objcopy --strip-debug $o $o.s; objcopy --strip-debug $OUT/$n.new/$b $OUT/$n.new/$b.s; cmp -s $o.s $OUT/$n.new/$b.s || echo "OBJECT $f $b"; done
  fi
  rm -rf $OUT/$n.base $OUT/$n.new
}
export -f one; export ROOT DG OUT EXTRA
: > $OUT/both_ok.txt
cd $DG && ls *.adb | xargs -P 16 -I{} bash -c 'one {}' | tee $OUT/differences.txt
echo "source files:              $(ls $DG/*.adb | wc -l)"
echo "compiled by both (status 0): $(wc -l < $OUT/both_ok.txt)"
echo "object files compared:     $(wc -l < $OUT/objects.txt)"
echo "differences:               $(wc -l < $OUT/differences.txt)"
[ -s $OUT/differences.txt ] && exit 1
exit 0
