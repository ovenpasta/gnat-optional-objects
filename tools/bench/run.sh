#!/bin/bash
# Benchmark of the interference check (pins), see bench.adb and
# bench_tasks.adb.
#
# Builds the benchmarks at -O2 in these variants:
#   head    the compiler and run time of HEAD before the interference check
#           (gcc/head/install, a copy of gcc/install taken at commit 8fc3790c5)
#   before  (only if BEFORE is set to the bin directory of an installed
#           compiler) the compiler and run time to compare with, for example
#           those of the commit before a batch of changes
#   on      the current compiler, check on (default)
#   off     the current compiler, check suppressed by the configuration pragma
#           Suppress (Interference_Check) (suppress.adc), the other checks on
# (the list can be given in VARIANTS, e.g. VARIANTS="before on off"), and
# runs each workload R times, printing the median time of each phase and the
# peak resident memory (getrusage of the child).
#
# Sequential workloads (bench.adb, no tasking run time) run on one CPU
# (taskset). With TASKS="1 4" (the default), bench_tasks.adb runs the same
# workloads in tasks (the shared mode of the pin table): with 1, a single
# task while tasking is initialised (on one CPU); with N > 1, N tasks each
# on its own structures, on N CPUs (the times are those of task 1, plus the
# wall time of the run).
#
# The list workload uses tail-recursive procedures (depth N): with the
# check on, the pin taken for the actual L.Next prevents the tail call, so
# the recursion uses the stack. It is run with the stack limit given by
# STACK (default: unlimited) and once more with an 8 MB stack to show
# which variants survive a depth of N. (The tasks of bench_tasks.adb have
# a stack of 1 GB.)
#
# Usage: tools/bench/run.sh [TREE_N] [LIST_N] [R]   (defaults 1000000 1000000 5)

set -u
ROOT=${GNAT_OPT_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}
B=$ROOT/tools/bench
OUT=${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/bench.XXXXXX")}
TREE_N=${1:-1000000}
LIST_N=${2:-1000000}
R=${3:-5}
STACK=${STACK:-unlimited}
TASKS=${TASKS:-1 4}
if [ -z "${VARIANTS:-}" ]; then
  VARIANTS="head on off"
  [ -n "${BEFORE:-}" ] && VARIANTS="head before on off"
fi

bin_of () {  # bin_of VARIANT -> bin directory
  case $1 in
    head)   echo $ROOT/gcc/head/install/bin ;;
    before) echo ${BEFORE:?BEFORE must be set for the variant before} ;;
    *)      echo $ROOT/gcc/install/bin ;;
  esac
}

build () {   # build VARIANT MAIN
  local extra=""
  [ "$1" = off ] && extra="-gnatec=suppress.adc"
  mkdir -p $OUT/$1
  cp $B/bench.adb $B/bench_tasks.adb $B/suppress.adc $OUT/$1/
  (cd $OUT/$1 && PATH=$(bin_of $1):$PATH gnatmake -q -f -O2 -gnatX0 $extra \
     $2 > build.$2.log 2>&1) \
    || { echo "build $1 $2 failed"; cat $OUT/$1/build.$2.log; exit 1; }
}

for v in $VARIANTS; do
  build $v bench.adb
  [ -n "$TASKS" ] && build $v bench_tasks.adb
done

# run VARIANT TAG STACK CPUS PROGRAM ARGS... -> median per phase, max RSS
run () {
  local v=$1 t=$2 s=$3 cpus=$4
  shift 4
  for i in $(seq $R); do
    (ulimit -s $s; cd $OUT/$v && python3 -c '
import resource, subprocess, sys
r = subprocess.run(sys.argv[1:])
print("rss", resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss)' \
       taskset -c $cpus "$@") > $OUT/$v.$t.$i.txt 2>&1
  done
  python3 - "$v" "$t" $OUT/$v.$t.*.txt <<'EOF'
import sys, re, statistics
v, k, files = sys.argv[1], sys.argv[2], sys.argv[3:]
ph = {}; rss = []; chk = set(); err = []
for f in files:
    for l in open(f):
        m = re.match(r'(\w[\w ]*\w|\w+):\s*([0-9.]+)$', l.strip())
        if m:
            ph.setdefault(m.group(1), []).append(float(m.group(2)))
        elif l.startswith('rss'):
            rss.append(int(l.split()[1]))
        elif l.startswith('checksum'):
            chk.add(l.split()[1])
        elif 'raised' in l or 'Command' in l or 'Traceback' in l:
            err.append(l.strip())
cols = ' '.join('%s %.3f' % (p, statistics.median(t)) for p, t in ph.items())
print('%-6s %-12s %s | peak %.1f MB | checksum %s %s' % (
    v, k, cols, max(rss) / 1024 if rss else 0, ','.join(chk),
    ('ERROR ' + err[0]) if err else ''))
EOF
}

echo "tree, N=$TREE_N, median of $R, sequential"
for v in $VARIANTS; do run $v tree $STACK 3 ./bench tree $TREE_N; done
echo "list, N=$LIST_N, median of $R, sequential, stack $STACK"
for v in $VARIANTS; do run $v list $STACK 3 ./bench list $LIST_N; done
for n in $TASKS; do
  cpus=3
  [ $n -gt 1 ] && cpus=2-$((1 + n))
  echo "tree, N=$TREE_N per task, median of $R, $n task(s) (CPUs $cpus)"
  for v in $VARIANTS; do
    run $v tree.t$n $STACK $cpus ./bench_tasks tree $TREE_N $n
  done
  echo "list, N=$LIST_N per task, median of $R, $n task(s) (CPUs $cpus)"
  for v in $VARIANTS; do
    run $v list.t$n $STACK $cpus ./bench_tasks list $LIST_N $n
  done
done
echo "list, N=$LIST_N, 8 MB stack (deep recursion), sequential"
R=1
for v in $VARIANTS; do run $v list.8m 8192 3 ./bench list $LIST_N; done
echo "results in $OUT"
