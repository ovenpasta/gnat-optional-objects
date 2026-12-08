#!/bin/bash
# Run the fuzzer on N programs and print the statistics.
#
# Usage: tools/fuzz/run.sh [--quick] N [FIRST_SEED] [JOBS]
#   --quick     quick profile (a0 + p0 for no-nuke programs; after every
#               compiler change); default: the full profile (acceptance
#               gate: a0, rotation of ga/va/a2/na, s0/p0, c0 + valgrind
#               sample, task reruns); see README "Profiles"
#   N           number of programs (seeds FIRST_SEED .. FIRST_SEED + N - 1)
#   FIRST_SEED  default 1
#   JOBS        parallel programs (default 12: the machine is shared, never
#               use more)
# Environment:
#   FUZZ_WORK   work directory (default /var/tmp/gnat-optional/fuzz); the
#               results go to $FUZZ_WORK/run-<FIRST>-<LAST> (quick:
#               run-quick-<FIRST>-<LAST>): results.jsonl, kept failing
#               programs under keep/
# Rerunning the same command continues a killed run (seeds already in
# results.jsonl are skipped).
# Uses the installed compiler (gcc/install). TMPDIR is set under FUZZ_WORK.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
profile=full
tag=
if [ "${1:-}" = "--quick" ]; then
    profile=quick
    tag=quick-
    shift
fi
n=${1:?usage: run.sh [--quick] N [FIRST_SEED] [JOBS]}
first=${2:-1}
jobs=${3:-12}
if [ "$jobs" -gt 12 ]; then
    echo "run.sh: at most 12 jobs on this shared machine" >&2
    jobs=12
fi
last=$((first + n - 1))
work=${FUZZ_WORK:-/var/tmp/gnat-optional/fuzz}
out=$work/run-$tag$first-$last
mkdir -p "$out" "$work/tmp"
export TMPDIR=$work/tmp FUZZ_WORK=$work
export PATH=$(cd "$here/../../gcc/install/bin" && pwd):$PATH
python3 "$here/run.py" --profile "$profile" --from "$first" --to "$last" \
    --jobs "$jobs" --out "$out"
python3 "$here/stats.py" "$out/results.jsonl"
