#!/bin/bash
# Stress test of the run time of the interference check (System.Optional_
# Pins, s-optpin.adb): the run-time tests of tests/optional (opt_rt_*.adb,
# among them the programs ported from tools/review8/b: probe cache and stack
# probes, Tasking_Init and the switch to the shared mode, lazy tables, abort
# and ATC, Unpin under exhaustion, concurrent readers, task churn, group
# pins). Every "--  TEST: run" case of each file is used (not only the
# first one), with its switches, WITH files and OUTPUT lines.
#
#   1. native: each case is built once and run N times (default 50); every
#      run must exit with status 0 within NATIVE_TIMEOUT seconds and print
#      exactly the OUTPUT lines (stdout and stderr together).
#   2. helgrind and drd (valgrind), once each per case, with
#      tools/san/helgrind-optpin.supp (one entry per access site of
#      s-optpin.adb that these tools cannot judge, each with its
#      justification; see that file): the run must complete within
#      VG_TIMEOUT seconds, exit with status 0, report "ERROR SUMMARY: 0
#      errors", and print the OUTPUT lines. Before the runs, the line
#      numbers of the suppression file are checked against the installed
#      s-optpin.adb. A few (case, tool) pairs cannot run meaningfully and
#      are reported as SKIP with the reason (VG_SKIP below).
#   3. ThreadSanitizer, through tools/run-tests-fast.sh --mem=tsan (TSan
#      build with s-optpin.adb itself compiled with -fsanitize=thread,
#      tools/san/tsan.supp): run-tests-fast.sh applies TSan to the cases
#      with a VALGRIND-TASKING directive only, so this script gives it
#      copies of the test files in which every run case has that directive
#      (except the cases of TSAN_SKIP below): every case, tasking or
#      foreign threads, is run once under TSan. A deliberately racy probe
#      program is run first in the same invocation: TSan must report it,
#      and its executable must contain an instrumented System.Optional_Pins
#      (otherwise stage 3 fails: a TSan setup that detects nothing is not a
#      pass).
#
# Usage: tools/stress-rt.sh [N] [test-file ...]
#        (default: N = 50, tests/optional/opt_rt_*.adb)
# Environment:
#   TMPDIR          where the work directory is created (default /var/tmp;
#                   /tmp is a small tmpfs on this machine)
#   JOBS            processes run in parallel (default 4)
#   NOVG=1          skip stage 2, NOTSAN=1 skip stage 3 (reported as SKIP)
#   NATIVE_TIMEOUT  seconds per native run (default 120)
#   VG_TIMEOUT      seconds per helgrind/drd run (default 300; the longest
#                   case, opt_rt_lazy_tables, takes 15-45 s)
#   TSAN_TIMEOUT    seconds per TSan build (run-tests-fast.sh --timeout; the
#                   TSan run gets twice as much; default 120, cases take < 5 s)
#   KEEP=1          keep the work directory even if everything passes
# Output: one line per check, "PASS label: ...", "FAIL label: ..." or
# "SKIP label: ... (reason)", then a summary line
#   "stress-rt: P passed, F failed, S skipped"
# and the list of the failed and skipped checks. A tool that cannot be run,
# a timeout, a build failure, a missing or non-working TSan setup are
# failures. Skips (NOVG/NOTSAN, VG_SKIP, TSAN_SKIP, a file without a run
# case) are printed as SKIP lines and counted in the summary.
# Exit status: 1 if any check failed (or on a usage/setup error), 0
# otherwise.

set -u
ROOT=${GNAT_OPT_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
T=$ROOT/tests/optional
SUPP=$ROOT/tools/san/helgrind-optpin.supp
RUNNER=$ROOT/tools/run-tests-fast.sh
export PATH=$ROOT/gcc/install/bin:$PATH

JOBS=${JOBS:-4}
NATIVE_TIMEOUT=${NATIVE_TIMEOUT:-120}
VG_TIMEOUT=${VG_TIMEOUT:-300}
TSAN_TIMEOUT=${TSAN_TIMEOUT:-120}

# (case label, tool) pairs not run under helgrind/drd: "label-regex tool
# reason" (label = file name without .adb, #, case number). Measured on
# 6 December 2026 (see tools/san/helgrind-optpin.supp for the tools' setup).
VG_SKIP=(
  "opt_rt_b_t06#[0-9]+ helgrind 3000 short tasks: helgrind did not finish in 540 s (its cost grows with the number of threads ever created); covered by stages 1 and 3"
  "opt_rt_b_t06#[0-9]+ drd 3000 short tasks: drd did not finish in 540 s; covered by stages 1 and 3"
  "opt_rt_probe_guard#[0-9]+ helgrind measures the stack of a task to the byte and checks canary pages below its guard page: under valgrind the thread stacks are laid out by valgrind and the output differs (changed below the guard: 6)"
  "opt_rt_probe_guard#[0-9]+ drd same as helgrind: stack layout of valgrind threads (changed below the guard: 6)"
  "opt_rt_overflow_unpin#[0-9]+ helgrind under helgrind the Storage_Error raised by the stack probe of Pin (Probe_Down, at the guard page of a task) cannot be unwound: the program stops with an unhandled exception (s-intman.adb:136); passes natively, under drd and under TSan"
)

# cases not run under TSan: "label-regex reason"
TSAN_SKIP=(
  "opt_rt_b_t10#1 its OUTPUT contains the recursion depth reached at the stack overflow (1462), which depends on the frame size: TSan frames are bigger (1393)"
  "opt_rt_probe_guard#[0-9]+ under TSan the 64 KiB below the guard page of the task are often mapped by something else (the test then compares snapshots), whose owner changes them: 48960 bytes changed already for R = 24000, out of reach of the 3 KiB probe of Pin (seen in 1 of 2 runs of case 1); passes natively"
  "opt_rt_b_t03#1 asynchronous transfer of control under TSan (the abort signal of the run time, an exception raised from the signal handler) hangs part (c), the ATC storm, in 1 of 100 standalone runs and in 1 of 1 full run under load, together with TSan lock-order-inversion reports on the upstream tasking locks (Create_Task, Make_Passive vs Vulnerable_Complete_Master in the timer server): not usable as a pass/fail check; covered by stages 1 and 2"
)

usage () { sed -n '/^# Usage:/,/^# Exit status/p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

case ${1:-} in -h|--help) usage ;; esac
N=${1:-50}
if ! [[ $N =~ ^[1-9][0-9]*$ ]]; then echo "N must be a positive number (not '$N')" >&2; usage; fi
[ $# -gt 0 ] && shift
if [ $# -gt 0 ]; then files=("$@"); else files=("$T"/opt_rt_*.adb); fi
for v in JOBS NATIVE_TIMEOUT VG_TIMEOUT TSAN_TIMEOUT; do
  if ! [[ ${!v} =~ ^[1-9][0-9]*$ ]]; then echo "$v must be a positive number" >&2; exit 1; fi
done

W=$(mktemp -d "${TMPDIR:-/var/tmp}/stress-rt.XXXXXX") || {
  echo "FAIL setup: cannot create a work directory in ${TMPDIR:-/var/tmp}"; exit 1; }
R=$W/results
mkdir -p "$R" "$W/c"
SEQ=0
# result STATUS LABEL TEXT: record (and print) one check
result () {
  SEQ=$((SEQ + 1))
  printf '%s %s: %s\n' "$1" "$2" "$3" | tee "$R/$(printf '%05d' $SEQ)"
}
load () { cut -d' ' -f1-3 /proc/loadavg; }
T0=$EPOCHREALTIME
elapsed () { awk -v a="$1" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f", b - a }'; }
echo "stress-rt: N=$N, JOBS=$JOBS, work directory $W, load average $(load)"

# ---------------------------------------------------------------- cases

# One directory per run case: $W/c/<name>.<k> with the sources, the
# switches (sw), the expected output (expected) and the label (label)
# run_cases FILE: "index<TAB>switches" for each run case of FILE
run_cases () {
  awk '/^--  TEST: /{ c++; if ($3 == "run") { s = $0; sub(/^--  TEST: run ?/, "", s); print c "\t" s } }' "$1"
}
cases=()
for f in "${files[@]}"; do
  if [ ! -f "$f" ]; then result FAIL "$f" "no such test file"; continue; fi
  n=$(basename "$f" .adb)
  found=0
  # k: index of the case among the TEST lines of the file (as the labels of
  # run-tests-fast.sh), sw: its switches
  while IFS=$'\t' read -r k sw; do
    found=1
    d=$W/c/$n.$k
    mkdir -p "$d/src"
    cp "$f" "$d/src/"
    printf '%s\n' "$sw" > "$d/sw"
    printf '%s\n' "$n#$k" > "$d/label"
    awk -v k=$k '/^--  TEST: /{c++} c==k && /^--  WITH: /{sub(/^--  WITH: /,""); print}' "$f" \
      | tr ' ' '\n' | while read -r w; do
          [ -n "$w" ] || continue
          cp "$T/$w" "$d/src/" 2>/dev/null || echo "missing WITH file $w" >> "$d/setup-error"
        done
    awk -v k=$k '/^--  TEST: /{c++} c==k && /^--  OUTPUT:/{sub(/^--  OUTPUT: ?/,""); print}' \
      "$f" > "$d/expected"
    cases+=("$n.$k")
  done < <(run_cases "$f")
  [ $found -eq 0 ] && result SKIP "$n" "no '--  TEST: run' case in the file"
done
[ ${#cases[@]} -eq 0 ] && { result FAIL setup "no run case to test"; }

# --------------------------------------------------------------- worker

# The jobs run in parallel (xargs -P) in a generated script, which gets its
# variables and functions from here (not from the environment, which the
# programs would see: the environment moves the stack of the environment
# task)

# build CASE: gnatmake in CASE/b
w_build () {
  local d=$W/c/$1 n
  n=${1%.*}
  if [ -f "$d/setup-error" ]; then cat "$d/setup-error" > "$d/build.err"; return; fi
  mkdir -p "$d/b"; cp "$d"/src/* "$d/b/"
  if ! (cd "$d/b" && timeout -k 10 600 gnatmake -q -f -gnatwn $(cat "$d/sw") "$n.adb") \
       > "$d/build.log" 2>&1; then
    echo "build failed (see $d/build.log)" > "$d/build.err"
  fi
}

# native CASE: N runs; writes CASE/native.res ("PASS ..." or "FAIL ...")
w_native () {
  local d=$W/c/$1 n i st bad=0 why=""
  n=${1%.*}
  [ -f "$d/build.err" ] && return
  for i in $(seq "$N"); do
    (cd "$d/b" && timeout -k 5 "$NATIVE_TIMEOUT" "./$n" > "$d/run.out" 2>&1)
    st=$?
    if [ $st -ne 0 ] || ! cmp -s "$d/run.out" "$d/expected"; then
      bad=$((bad + 1))
      if [ $st -eq 124 ] || [ $st -eq 137 ]; then why+=" run $i: timeout ${NATIVE_TIMEOUT}s;"
      elif [ $st -ne 0 ]; then why+=" run $i: exit status $st;"
      else why+=" run $i: output differs;"; fi
      [ $bad -le 5 ] && cp "$d/run.out" "$d/bad.$i"
    fi
  done
  if [ $bad -eq 0 ]; then
    echo "PASS native: $N runs" > "$d/native.res"
  else
    echo "FAIL native: $bad of $N runs wrong:$(echo "$why" | cut -c1-300) (outputs: $d/bad.*)" \
      > "$d/native.res"
  fi
}

# vg CASE TOOL: one valgrind run; writes CASE/TOOL.res
w_vg () {
  local d=$W/c/$1 tool=$2 n st sum where
  n=${1%.*}
  [ -f "$d/build.err" ] && return
  (cd "$d/b" && timeout -k 10 "$VG_TIMEOUT" valgrind --tool="$tool" \
     --suppressions="$SUPP" --error-exitcode=99 --num-callers=30 \
     --vex-iropt-register-updates=allregs-at-mem-access --vex-guest-chase=no \
     --log-file="$d/$tool.log" "./$n" > "$d/$tool.out" 2>&1)
  st=$?
  sum=$(grep -m1 'ERROR SUMMARY' "$d/$tool.log" 2>/dev/null | sed 's/^==[0-9]*== //')
  if [ $st -eq 124 ] || [ $st -eq 137 ]; then
    echo "FAIL $tool: timeout after ${VG_TIMEOUT}s ($d/$tool.log)" > "$d/$tool.res"
  elif [ -z "$sum" ]; then
    echo "FAIL $tool: valgrind did not complete (status $st; $d/$tool.log)" > "$d/$tool.res"
  elif ! printf '%s\n' "$sum" | grep -q '^ERROR SUMMARY: 0 errors'; then
    where=$(grep -m1 -A3 -E 'Possible data race|Conflicting (load|store)|Lock order|Thread #[0-9]+: ' \
              "$d/$tool.log" | grep -m1 -E '(at|by) 0x' | sed 's/^==[0-9]*== *//')
    echo "FAIL $tool: $sum; first: $where ($d/$tool.log)" > "$d/$tool.res"
  elif [ $st -ne 0 ]; then
    echo "FAIL $tool: program exit status $st ($d/$tool.out)" > "$d/$tool.res"
  elif ! cmp -s "$d/$tool.out" "$d/expected"; then
    echo "FAIL $tool: output differs ($d/$tool.out)" > "$d/$tool.res"
  else
    echo "PASS $tool: 0 errors, output ok" > "$d/$tool.res"
  fi
}

{
  echo "set -u"
  declare -p W N SUPP NATIVE_TIMEOUT VG_TIMEOUT PATH
  declare -f w_build w_native w_vg
  echo 'what=$1; shift; "w_$what" "$@"'
} > "$W/worker.sh"
run_jobs () { xargs -r -P "$JOBS" -L 1 bash "$W/worker.sh"; }

# report STAGE-FILE: print and record the result of each case
report () {
  local c d label line
  for c in "${cases[@]}"; do
    d=$W/c/$c; label=$(cat "$d/label")
    [ -f "$d/$1.res" ] || continue
    line=$(cat "$d/$1.res")
    result "${line%% *}" "$label" "${line#* }"
  done
}

# --------------------------------------------------------- 1. native

S=$EPOCHREALTIME
for c in "${cases[@]}"; do echo "build $c"; done | run_jobs
for c in "${cases[@]}"; do
  d=$W/c/$c
  if [ -f "$d/build.err" ]; then result FAIL "$(cat "$d/label")" "$(cat "$d/build.err")"; fi
done
for c in "${cases[@]}"; do echo "native $c"; done | run_jobs
report native
echo "stress-rt: stage 1 (native) took $(elapsed "$S") s, load average $(load)"

# ------------------------------------------------------ 2. helgrind, drd

S=$EPOCHREALTIME
if [ -n "${NOVG:-}" ]; then
  result SKIP "stage 2" "helgrind and drd not run (NOVG=1)"
else
  vg_ok=1
  for tool in helgrind drd; do
    if ! valgrind --tool=$tool -q --error-exitcode=99 true > "$W/vg-check.$tool" 2>&1; then
      result FAIL "stage 2" "valgrind --tool=$tool cannot run: $(head -c 300 "$W/vg-check.$tool")"
      vg_ok=0
    fi
  done
  # the line numbers of the suppression file must still designate the
  # accesses it was written for (see the "#@" lines there)
  ADAINC=$(dirname "$(gcc -print-libgcc-file-name)")/adainclude
  if [ ! -f "$SUPP" ] || [ ! -f "$ADAINC/s-optpin.adb" ]; then
    result FAIL "stage 2" "missing $SUPP or $ADAINC/s-optpin.adb"
    vg_ok=0
  else
    stale=$(grep '^#@ ' "$SUPP" | while read -r _ l txt; do
              sed -n "${l}p" "$ADAINC/s-optpin.adb" | grep -qF -- "$txt" \
                || printf ' s-optpin.adb:%s is not "%s";' "$l" "$txt"
            done)
    if [ -n "$stale" ]; then
      result FAIL "stage 2" "$SUPP is out of date with $ADAINC/s-optpin.adb:$stale review the sites"
    fi
  fi
  if [ $vg_ok -eq 1 ]; then
    for c in "${cases[@]}"; do
      label=$(cat "$W/c/$c/label")
      [ -f "$W/c/$c/build.err" ] && continue
      for tool in helgrind drd; do
        skip=""
        for e in "${VG_SKIP[@]}"; do
          read -r re t reason <<< "$e"
          if [ "$t" = $tool ] && [[ $label =~ ^$re$ ]]; then skip=$reason; break; fi
        done
        if [ -n "$skip" ]; then
          echo "SKIP $tool: not run ($skip)" > "$W/c/$c/$tool.res"
        else
          echo "vg $c $tool"
        fi
      done
    done | run_jobs
    report helgrind
    report drd
  fi
fi
echo "stress-rt: stage 2 (helgrind, drd) took $(elapsed "$S") s, load average $(load)"

# ------------------------------------------------------------ 3. TSan

S=$EPOCHREALTIME
if [ -n "${NOTSAN:-}" ]; then
  result SKIP "stage 3" "ThreadSanitizer not run (NOTSAN=1)"
elif [ ! -x "$RUNNER" ]; then
  result FAIL "stage 3" "$RUNNER not found"
else
  TS=$W/tsan-src
  mkdir -p "$TS"
  # the probe: a data race that TSan must report (and System.Optional_Pins
  # linked in, so that its instrumentation can be checked)
  cat > "$TS/aaa_tsan_probe.adb" <<'EOF'
with Ada.Text_IO;
with System.Optional_Pins;
procedure Aaa_Tsan_Probe is
   X    : Integer := 0;
   Flag : Boolean := False;
   pragma Volatile (X);
   pragma Volatile (Flag);
   --  Volatile is no synchronization: T reads Flag while the main task
   --  writes it, and both write X, without any happens-before edge between
   --  them whatever the scheduling (T makes no synchronizing call between
   --  its activation and its last access; the main task none between the
   --  end of the activation and its write of Flag). A version where both
   --  just wrote X was not always reported: when T terminated before the
   --  main task had left Activate_Tasks, the termination ordered them.
   task T;
   task body T is
   begin
      while not Flag loop
         null;
      end loop;
      X := X + 1;
   end T;
begin
   X := X + 1;
   Flag := True;
   Ada.Text_IO.Put_Line ("pins" & System.Optional_Pins.Pin_Count'Image);
end Aaa_Tsan_Probe;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: pins 0
EOF
  expect_tsan=()
  for f in "${files[@]}"; do
    [ -f "$f" ] || continue
    n=$(basename "$f" .adb)
    # every run case gets a VALGRIND-TASKING directive (and no other memory
    # directive), except those of TSAN_SKIP
    skipk=" "
    while IFS=$'\t' read -r k _; do
      for e in "${TSAN_SKIP[@]}"; do
        read -r re reason <<< "$e"
        if [[ "$n#$k" =~ ^$re$ ]]; then
          result SKIP "$n#$k" "tsan: not run ($reason)"; skipk+="$k "; continue 2
        fi
      done
      expect_tsan+=("$n#$k")
    done < <(run_cases "$f")
    awk -v skip="$skipk" '
      /^--  TEST: /{c++}
      /^--  (VALGRIND|VALGRIND-ACCESS|VALGRIND-TASKING)$/ { next }
      { print }
      /^--  TEST: run/ && index(skip, " " c " ") == 0 { print "--  VALGRIND-TASKING" }
    ' "$f" > "$TS/$n.adb"
  done
  (cd "$W" && TMPDIR=$W RUN_JOBS=$JOBS "$RUNNER" --mem=tsan -j "$JOBS" -v --keep \
     --timeout "$TSAN_TIMEOUT" --filter '\+tsan' "$TS"/*.adb) > "$W/tsan.log" 2>&1
  st=$?
  RW=$(sed -n 's/^work directory kept: //p' "$W/tsan.log")
  # the probe must fail with a TSan report
  probe=$(grep -m1 '^\(PASS\|FAIL\) aaa_tsan_probe.adb#1 ' "$W/tsan.log")
  pexe=$(ls "$RW"/case/*/t/aaa_tsan_probe 2>/dev/null | head -n 1)
  if [ $st -eq 2 ] || [ -z "$RW" ]; then
    result FAIL "stage 3" "run-tests-fast.sh --mem=tsan setup error (status $st): $(grep -v '^ ' "$W/tsan.log" | tail -n 3 | tr '\n' ' ')"
  elif ! printf '%s\n' "$probe" | grep -q 'ThreadSanitizer: [1-9][0-9]* report'; then
    result FAIL "stage 3" "TSan setup does not work: the deliberate race of the probe was not reported (${probe:-no result}; $W/tsan.log)"
  elif [ -z "$pexe" ] || ! objdump -d --disassemble=system__optional_pins__check_release "$pexe" \
         2>/dev/null | grep -q '__tsan_'; then
    result FAIL "stage 3" "System.Optional_Pins is not instrumented in the TSan build (${pexe:-no probe executable})"
  else
    result PASS "stage 3" "TSan probe: race reported, s-optpin instrumented"
    for l in "${expect_tsan[@]}"; do
      n=${l%#*}; k=${l#*#}
      line=$(grep -m1 -E "^(PASS|FAIL) $n\.adb#$k \(.*\)\+tsan\(tasking\)" "$W/tsan.log")
      if [ -z "$line" ]; then
        result FAIL "$l" "tsan: no result from run-tests-fast.sh ($W/tsan.log)"
      elif [ "${line%% *}" = PASS ]; then
        result PASS "$l" "tsan"
      else
        result FAIL "$l" "tsan: ${line#*+tsan(tasking): }"
        # the details printed by -v (TSan report excerpt)
        awk -v h="$line" '$0 == h { p = 1; next } p && /^(PASS|FAIL|SKIP) |^$|^Summary:/ { exit } p' \
          "$W/tsan.log" | grep -v 'warning: ' | head -n 30
      fi
    done
  fi
fi
echo "stress-rt: stage 3 (TSan) took $(elapsed "$S") s, load average $(load)"

# ------------------------------------------------------------- summary

pass=$(cat "$R"/* 2>/dev/null | grep -c '^PASS ')
fail=$(cat "$R"/* 2>/dev/null | grep -c '^FAIL ')
skip=$(cat "$R"/* 2>/dev/null | grep -c '^SKIP ')
echo
echo "stress-rt: $pass passed, $fail failed, $skip skipped ($(elapsed "$T0") s, load average $(load))"
cat "$R"/* 2>/dev/null | grep '^FAIL ' | sed 's/^/  failed: /'
cat "$R"/* 2>/dev/null | grep '^SKIP ' | sed 's/^/  SKIPPED: /'
if [ "$fail" -eq 0 ] && [ -z "${KEEP:-}" ]; then
  rm -rf "$W"
else
  echo "work directory kept: $W"
fi
[ "$fail" -eq 0 ]
