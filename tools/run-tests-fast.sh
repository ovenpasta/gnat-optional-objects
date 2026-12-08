#!/bin/bash
# Parallel test runner for tests/optional, with AddressSanitizer as the
# default memory checker. Replacement for tools/run-tests.sh: same test
# discovery, same directives, same PASS/FAIL lines and summary, same exit
# status; see tools/san/README.md for the rationale and the measurements.
#
# Directives (comment lines starting in column 1 of the test file):
#
#   --  TEST: compile <switches>   must compile (gcc -c <switches> file)
#   --  TEST: error <switches>     must be rejected (non-zero exit status)
#   --  TEST: run <switches>       must build with gnatmake, run with exit
#                                  status 0, and print exactly the OUTPUT
#                                  lines (stdout and stderr together)
#
# The following lines apply to the most recent TEST line:
#
#   --  EXPECT: <text>       <text> must occur in the compiler output
#   --  EXPECT-LINE: <text>  a line of the compiler output, without its
#                            leading and trailing blanks, must be exactly
#                            <text> (e.g. "pinned: 1", which EXPECT would also
#                            find in "pinned: 12")
#   --  NOT-EXPECT: <text>   <text> must not occur in the compiler output
#   --  ERRORS: <n>          exactly <n> lines of the output contain "error:"
#   --  OUTPUT: <line>       expected output line of the program ("run")
#   --  OUTPUT-VA: <line>    expected output line when RUN_EXTRA_SWITCHES
#                            contains a validity check switch (-gnatV...):
#                            if a case has such lines, they replace its
#                            OUTPUT lines then (the validity checks capture
#                            operands, which fixes an order of evaluation
#                            that the RM leaves arbitrary)
#   --  WITH: <file> ...     extra source files (relative to tests/optional)
#                            copied next to the test
#   --  SKIP-WITH: <switch> <reason>
#                            the case is not run (reported as SKIP, counted
#                            apart) when RUN_EXTRA_SWITCHES contains <switch>
#                            (a program that loops forever with -gnatp, for
#                            example)
#   --  VALGRIND             memory check, strict: no invalid access and no
#                            heap block left at exit (valgrind: "ERROR
#                            SUMMARY: 0 errors" and "in use at exit: 0 bytes
#                            in 0 blocks")
#   --  VALGRIND-TASKING     memory check: no invalid access, nothing lost,
#                            and every block still allocated at exit was
#                            allocated by the tasking run time for itself
#                            (valgrind: tools/valgrind-tasking-allow.txt;
#                            ASan: tools/san/lsan-tasking.supp)
#   --  VALGRIND-ACCESS      memory check: no invalid access; leaks are not
#                            checked
#   --  MEMCHECK: <how> [reason]
#                            (new, optional) which checker runs the memory
#                            check of this case when the default is ASan:
#                              valgrind  the case cannot run under ASan (or
#                                        ASan cannot check what it asserts):
#                                        valgrind only
#                              both      ASan and valgrind (valgrind adds
#                                        something, e.g. uninitialised reads)
#                              asan      ASan (the default)
#                            For a case without a VALGRIND* directive,
#                            "valgrind" only means "not under ASan" (it
#                            matters with --asan-all).
#
# How the memory checks map to AddressSanitizer (--mem=asan, the default):
# the case is built with -fsanitize=address (compiler and linker) and run
# natively, with the reports written to a log file (not to the program's
# stdout/stderr, so OUTPUT is compared as usual) and ASAN_OPTIONS
# exitcode=$ASAN_EXIT so that a report is distinguishable from the
# program's own exit status.
#   VALGRIND          ASan error => FAIL; LeakSanitizer with *no roots*
#                     (use_globals=0, use_stacks=0, use_tls=0,
#                     use_registers=0), so that every heap block still
#                     allocated at exit is reported, reachable or not: the
#                     equivalent of "in use at exit: 0 bytes" (blocks of
#                     libc/libstdc++ that valgrind frees with its freeres
#                     hooks are suppressed by tools/san/lsan-common.supp).
#   VALGRIND-TASKING  two runs of the same executable: (1) ASan errors and
#                     LeakSanitizer with the normal roots, no tasking
#                     suppression ("nothing lost"); (2) LeakSanitizer with no
#                     roots and tools/san/lsan-tasking.supp ("everything still
#                     allocated was allocated by the tasking run time").
#   VALGRIND-ACCESS   ASan errors only (detect_leaks=0).
# What ASan does not check (uninitialised reads, accesses made inside the
# uninstrumented run time other than through libc functions) is described
# in tools/san/README.md; such cases are marked "MEMCHECK: both/valgrind".
#
# Every case fails if the compiler output contains "GNAT BUG DETECTED" or
# reports a crash of gnat1. An "error" case also fails if the compiler
# could not be run (status 126 or 127, or above 128 for a signal) or if its
# output has no "error:" line. Each case is compiled in its own fresh
# directory (one subdirectory per build), so cases can run in parallel.
# Helper units live in tests/optional/support and are not run as tests.
#
# Usage: tools/run-tests-fast.sh [options] [test-file ...]
#   -v                 show the compiler output, output diff and checker
#                      report of failing cases
#   -j N, --jobs N     number of cases run in parallel (default: number of
#                      CPUs; env RUN_JOBS)
#   --mem=MODE         memory checker for the VALGRIND* cases (env RUN_MEM):
#                        asan      ASan/LSan, except cases marked MEMCHECK
#                                  valgrind/both (default)
#                        valgrind  valgrind only (as tools/run-tests.sh)
#                        both      valgrind and ASan for every case
#                        none      no memory check (only build/run/output)
#                        tsan      (experimental) ThreadSanitizer for the
#                                  VALGRIND-TASKING cases (data races and
#                                  lock-order inversions, see README.md),
#                                  no memory check for the other cases
#   --asan-plain=yes|no
#                      in asan mode, also build each VALGRIND* case without
#                      instrumentation and check the output of that build
#                      too (default no: the instrumented build is compiled
#                      from the same expanded code at the same -O level;
#                      "yes" costs about 45% more; --mem=both always has
#                      the plain build; env RUN_ASAN_PLAIN)
#   --asan-stack=yes|no
#                      "no" builds with --param=asan-stack=0: no redzones
#                      around stack objects, so no stack-buffer-overflow or
#                      stack-use-after-scope detection (valgrind detects
#                      neither), and ASan builds cost about as much as
#                      plain ones (default yes; env RUN_ASAN_STACK)
#   --fallback=valgrind
#                      if -fsanitize=address does not work, use valgrind
#                      instead of stopping (env RUN_ASAN_FALLBACK=valgrind)
#   --asan-rts=UNITS   run-time units (file names without extension, blank
#                      separated) compiled with -fsanitize=address (or
#                      thread for --mem=tsan) once per invocation and linked
#                      into every sanitizer build instead of the
#                      uninstrumented copy in libgnat (default "s-optpin",
#                      the run-time unit of this project; "" for none; env
#                      RUN_ASAN_RTS)
#   --ignore-memcheck  ignore the MEMCHECK directives (to re-check under ASan
#                      the cases marked valgrind or both)
#   --asan-all         (exploration) also build and run under ASan the "run"
#                      cases that have no VALGRIND* directive, checking
#                      access errors only, as VALGRIND-ACCESS (cases marked
#                      MEMCHECK valgrind are left alone)
#   --timeout SECS     limit for each compilation and each program run
#                      (default 300; valgrind runs get 4 times as much;
#                      env RUN_TIMEOUT); a case that exceeds it fails
#   --filter REGEX     only the cases whose label matches the extended
#                      regular expression (the label is what the PASS/FAIL
#                      line prints, e.g. 'opt_pin_.*\+asan\(tasking\)')
#   --list             print the labels of the selected cases, run nothing
#   --time             print the wall time of each case, and the total wall
#                      and CPU time at the end
#   --keep             keep the work directory (default: removed; the
#                      directories of passing cases are removed at once)
#   RUN_EXTRA_SWITCHES (environment): switches added to every "run" build
#   TMPDIR (environment): where the work directory is created
# Exits non-zero if any case fails (1), or on a usage/setup error (2).

set -u

ROOT=${GNAT_OPT_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
TESTDIR=$ROOT/tests/optional
SANDIR=$ROOT/tools/san
VALGRIND_BIN=/usr/bin/valgrind
LIB64=$ROOT/gcc/install/lib64
export PATH=$ROOT/gcc/install/bin:$PATH

ALLOW_LIST=$ROOT/tools/valgrind-tasking-allow.txt
LSAN_COMMON_SUPP=$SANDIR/lsan-common.supp
LSAN_TASKING_SUPP=$SANDIR/lsan-tasking.supp

# Exit status of an instrumented program when ASan or LSan reports
# something (the programs of the tests exit with 0, or 1 for an unhandled
# exception)
ASAN_EXIT=86

# --param=asan-instrumentation-with-call-threshold=0: checks as calls to
# __asan_load/store instead of inline code: same detection, the -O2 builds
# of the big generic instances are about 40% faster to compile (the build,
# not the run, dominates the cost of an ASan case in this suite)
ASAN_CFLAGS="-fsanitize=address -fno-omit-frame-pointer -g"
ASAN_CFLAGS+=" --param=asan-instrumentation-with-call-threshold=0"
# -shared-libgcc: the unwinder then comes from libgcc_s.so, so that ASan's
# interceptor of _Unwind_RaiseException runs for every Ada exception and
# unpoisons the stack of the frames it abandons (with the static unwinder
# the exceptions raised in the uninstrumented run time leave stale stack
# redzones behind). -rpath: the libasan of gcc/install, not the system's.
ASAN_LFLAGS="-fsanitize=address -shared-libgcc -Wl,-rpath,$LIB64"

# ASan options common to all runs (see tools/san/README.md):
#  - log_path: reports go to files, never to the program's stdout/stderr
#  - allocator_may_return_null=1: a failing malloc returns null as in libc,
#    so that GNAT raises Storage_Error instead of ASan aborting
#  - malloc_context_size=50: as valgrind --num-callers=50
#  - fast_unwind_on_malloc stays 1 (frame pointers only; the run time is
#    built without them, so allocation stacks stop at __gnat_malloc): 0
#    makes allocation-heavy programs 10-20 times slower. Only the second
#    run of a tasking case (whose suppressions match frames inside the
#    tasking run time), and the re-run that produces the report of a
#    failing leak check, use fast_unwind_on_malloc=0.
#  - handle_segv/handle_sigbus/handle_sigfpe=0: GNAT's own handlers map
#    these signals to Storage_Error/Constraint_Error (GNAT installs them
#    after ASan anyway; this makes it explicit)
#  - use_sigaltstack=0: the tasking run time installs its own alternate
#    signal stack in each task; with ASan's default (1), ASan fails a CHECK
#    ("sigaltstack(&altstack, &oldstack)") at the end of every task
#  - detect_stack_use_after_return=0: this libasan enables fake stacks by
#    default; the trampoline of a nested subprogram whose 'Address is taken
#    then lives on a non-executable fake stack (SIGSEGV when called)
ASAN_COMMON="exitcode=$ASAN_EXIT:allocator_may_return_null=1"
ASAN_COMMON+=":malloc_context_size=50"
ASAN_COMMON+=":handle_segv=0:handle_sigbus=0:handle_sigfpe=0:use_sigaltstack=0"
ASAN_COMMON+=":detect_stack_use_after_return=0:symbolize=1"
LSAN_NOROOTS="use_globals=0:use_stacks=0:use_tls=0:use_registers=0"

# ThreadSanitizer (--mem=tsan): report_signal_unsafe=0 because an
# asynchronous transfer of control or an abort raises an exception from the
# signal handler of the tasking run time, after which TSan believes that
# all the code runs inside a signal handler (thousands of "signal-unsafe
# call inside of a signal" reports for malloc/free)
TSAN_SUPP=$SANDIR/tsan.supp
TSAN_CFLAGS="-fsanitize=thread -g"
TSAN_LFLAGS="-fsanitize=thread -Wl,-rpath,$LIB64"
TSAN_COMMON="exitcode=$ASAN_EXIT:report_signal_unsafe=0:halt_on_error=0"
TSAN_COMMON+=":suppressions=$TSAN_SUPP"

# ---------------------------------------------------------------- options

usage () {
  sed -n '/^# Usage:/,/^# Exits/p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
}

VERBOSE=0
JOBS=${RUN_JOBS:-$(nproc 2>/dev/null || echo 1)}
MEM=${RUN_MEM:-asan}
ASAN_PLAIN=${RUN_ASAN_PLAIN:-no}
ASAN_STACK=${RUN_ASAN_STACK:-yes}
FALLBACK=${RUN_ASAN_FALLBACK:-}
IGNORE_MEMCHECK=0
ASAN_ALL=0
ASAN_RTS=${RUN_ASAN_RTS-s-optpin}
TIMEOUT=${RUN_TIMEOUT:-300}
FILTER=""
LIST=0
SHOW_TIME=0
KEEP=0
FILES=()

while [ $# -gt 0 ]; do
  case $1 in
    -v) VERBOSE=1 ;;
    -j) JOBS=${2:?-j needs a number}; shift ;;
    -j*) JOBS=${1#-j} ;;
    --jobs) JOBS=${2:?--jobs needs a number}; shift ;;
    --jobs=*) JOBS=${1#--jobs=} ;;
    --mem=*) MEM=${1#--mem=} ;;
    --mem) MEM=${2:?--mem needs a mode}; shift ;;
    --asan-plain=*) ASAN_PLAIN=${1#--asan-plain=} ;;
    --asan-stack=*) ASAN_STACK=${1#--asan-stack=} ;;
    --fallback=*) FALLBACK=${1#--fallback=} ;;
    --ignore-memcheck) IGNORE_MEMCHECK=1 ;;
    --asan-all) ASAN_ALL=1 ;;
    --asan-rts=*) ASAN_RTS=${1#--asan-rts=} ;;
    --timeout) TIMEOUT=${2:?--timeout needs seconds}; shift ;;
    --timeout=*) TIMEOUT=${1#--timeout=} ;;
    --filter) FILTER=${2?--filter needs a regex}; shift ;;
    --filter=*) FILTER=${1#--filter=} ;;
    --list) LIST=1 ;;
    --time) SHOW_TIME=1 ;;
    --keep) KEEP=1 ;;
    -h|--help) usage ;;
    --) shift; FILES+=("$@"); break ;;
    -*) echo "unknown option $1" >&2; usage ;;
    *) FILES+=("$1") ;;
  esac
  shift
done

case $MEM in asan|valgrind|both|none|tsan) ;; *)
  echo "--mem must be asan, valgrind, both, none or tsan (not '$MEM')" >&2; exit 2 ;;
esac
case $ASAN_PLAIN in yes|no) ;; *)
  echo "--asan-plain must be yes or no" >&2; exit 2 ;;
esac
case $ASAN_STACK in yes) ;; no) ASAN_CFLAGS+=" --param=asan-stack=0" ;; *)
  echo "--asan-stack must be yes or no" >&2; exit 2 ;;
esac
case $FALLBACK in ""|valgrind) ;; *)
  echo "--fallback must be valgrind" >&2; exit 2 ;;
esac
if ! [[ $JOBS =~ ^[1-9][0-9]*$ ]]; then
  echo "-j needs a positive number (not '$JOBS')" >&2; exit 2
fi
if ! [[ $TIMEOUT =~ ^[1-9][0-9]*$ ]]; then
  echo "--timeout needs a positive number of seconds" >&2; exit 2
fi

if [ ${#FILES[@]} -eq 0 ]; then
  FILES=($(ls "$TESTDIR"/*.ad[sb] 2>/dev/null | sort))
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/run-tests-fast.XXXXXX") || exit 2
cleanup () {
  if [ $KEEP -eq 1 ]; then
    echo "work directory kept: $WORK" >&2
  else
    rm -rf "$WORK"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# --------------------------------------------------------------- helpers

# check_reachable FILE: succeed if every block that valgrind reports as
# still reachable in FILE (output of --show-leak-kinds=all) has a stack
# frame that matches a pattern of the allow-list (as tools/run-tests.sh)
check_reachable () {
  awk -v allow="$ALLOW_LIST" '
    BEGIN {
      while ((getline line < allow) > 0)
        if (line !~ /^#/ && line != "") pat[++np] = line
    }
    / are still reachable in loss record / { inrec = 1; ok = 0; next }
    inrec && /== *$/ { if (!ok) bad++; inrec = 0; next }
    inrec { for (i = 1; i <= np; i++) if ($0 ~ pat[i]) ok = 1 }
    END { if (inrec && !ok) bad++; exit (bad > 0) }
  ' "$1"
}

# memcheck_override BASE IDX DIRECTIVE: print the MEMCHECK value of a case
# (the directive in the test file, else nothing)
memcheck_override () {
  local directive=$3
  if [ $IGNORE_MEMCHECK -eq 1 ]; then return; fi
  if [ -n "$directive" ]; then echo "$directive"; fi
}

# tools_for VG OVERRIDE: print the memory checkers of a case ("valgrind",
# "asan", "valgrind asan" or nothing)
tools_for () {
  local vg=$1 ov=$2
  [ "$vg" = 0 ] && return
  [ "$ov" = asan-only ] && { echo asan; return; }
  case $MEM in
    tsan) [ "$vg" = 2 ] && echo tsan ;;
    none) ;;
    valgrind) echo valgrind ;;
    both) if [ "$ov" = valgrind ]; then echo valgrind; else echo "valgrind asan"; fi ;;
    asan)
      case $ov in
        valgrind) echo valgrind ;;
        both) echo "valgrind asan" ;;
        *) echo asan ;;
      esac ;;
  esac
}

# label BASE IDX MODE SWITCHES VG TOOLS
make_label () {
  local base=$1 idx=$2 mode=$3 switches=$4 vg=$5 tools=$6 t kind=""
  local label="$base#$idx ($mode $switches)"
  case $vg in 2) kind="(tasking)" ;; 3) kind="(access)" ;; esac
  for t in $tools; do label+="+$t$kind"; done
  printf '%s' "$label"
}

# timed_run SECS LOGFILE CMD...: run CMD with a time limit, stdout and
# stderr to LOGFILE; return its status (124 on timeout)
timed_run () {
  local secs=$1 log=$2
  shift 2
  timeout -k 10 "$secs" "$@" >"$log" 2>&1
}

# status_reason WHAT STATUS: describe a non-zero exit status
status_reason () {
  local what=$1 st=$2
  if [ "$st" -eq 124 ]; then
    echo "$what timed out after ${TIMEOUT}s"
  elif [ "$st" -gt 128 ] && [ "$st" -lt 160 ]; then
    echo "$what killed by signal $((st - 128)) ($(kill -l $((st - 128)) 2>/dev/null))"
  else
    echo "$what exited with status $st"
  fi
}

# prepare_dir DIR FILE WITH: copy the test and its WITH files into DIR;
# print an error reason if a WITH file is missing
prepare_dir () {
  local dir=$1 file=$2 with=$3 f
  mkdir -p "$dir"
  cp "$file" "$dir/"
  for f in $with; do
    cp "$TESTDIR/$f" "$dir/" 2>/dev/null || echo "missing WITH file $f"
  done
}

# asan_report DIR PREFIX: print the first lines of the ASan/LSan logs
asan_report () {
  local f
  for f in "$1/$2".*; do
    [ -f "$f" ] || continue
    grep -E -m 12 "ERROR:|SUMMARY:|CHECK failed|^    #[0-9] |leak of|READ|WRITE" "$f"
  done
}

# asan_log_bad DIR PREFIX: succeed if an ASan/LSan log reports an error
asan_log_bad () {
  local f
  for f in "$1/$2".*; do
    [ -f "$f" ] || continue
    grep -q -E "ERROR: (AddressSanitizer|LeakSanitizer)|^==[0-9]+==ERROR|Sanitizer: CHECK failed" \
      "$f" && return 0
  done
  return 1
}

# ------------------------------------------------------------- one case

# run_case SEQ: run the case described in $WORK/spec/SEQ and write its
# result to $WORK/res/SEQ (first line "PASS label" or "FAIL label: reason",
# then the verbose details), and its wall time to $WORK/res/SEQ.time
run_case () {
  local seq=$1 spec=$WORK/spec/$1
  local file idx mode switches nerrors with vg tools label
  {
    IFS= read -r file; IFS= read -r idx; IFS= read -r mode
    IFS= read -r switches; IFS= read -r nerrors; IFS= read -r with
    IFS= read -r vg; IFS= read -r tools; IFS= read -r label
  } < "$spec/meta"
  local t0=$EPOCHREALTIME
  local base exe dir out="" reason="" detail=$WORK/res/$seq.detail line count
  base=$(basename "$file")
  exe=${base%.*}
  dir=$WORK/case/$seq
  mkdir -p "$dir"
  : > "$detail"

  case $mode in
    compile|error)
      reason=$(prepare_dir "$dir/c" "$file" "$with")
      out=$dir/c/compiler.out
      (cd "$dir/c" && timeout -k 10 "$TIMEOUT" gcc -c $switches "$base") >"$out" 2>&1
      local status=$?
      if [ -n "$reason" ]; then
        :
      elif [ $status -eq 124 ]; then
        reason="compilation timed out after ${TIMEOUT}s"
      elif [ "$mode" = compile ] && [ $status -ne 0 ]; then
        reason="compilation failed (status $status)"
      elif [ "$mode" = error ] && [ $status -eq 0 ]; then
        reason="compilation unexpectedly succeeded"
      elif [ "$mode" = error ] && { [ $status -eq 126 ] || [ $status -eq 127 ] \
                                     || [ $status -gt 128 ]; }; then
        reason="compiler could not be run or was killed (status $status)"
      elif [ "$mode" = error ] && ! grep -q "error:" "$out"; then
        reason="compilation failed without any error message"
      fi
      ;;
    run)
      local need_plain=1 need_asan=0 use_vg=0
      case " $tools " in *" asan "*) need_asan=1 ;; esac
      case " $tools " in *" valgrind "*) use_vg=1 ;; esac
      if [ $need_asan -eq 1 ] && [ $use_vg -eq 0 ] && [ "$ASAN_PLAIN" = no ]; then
        need_plain=0
      fi
      # ASan first: its report explains a failure better than a wrong output
      if [ $need_asan -eq 1 ]; then
        reason=$(run_asan "$dir/a" "$file" "$with" "$switches" "$exe" "$vg" \
                          "$spec" "$detail")
        out=$dir/a/compiler.out
      fi
      if [ -z "$reason" ] && [ $need_plain -eq 1 ]; then
        reason=$(run_plain "$dir/p" "$file" "$with" "$switches" "$exe" "$vg" \
                           "$use_vg" "$spec" "$detail")
        out=$dir/p/compiler.out
      fi
      if [ -z "$reason" ]; then
        case " $tools " in *" tsan "*)
          reason=$(run_tsan "$dir/t" "$file" "$with" "$switches" "$exe" "$spec" \
                            "$detail") ;;
        esac
      fi
      ;;
    *)
      reason="unknown mode '$mode'"
      ;;
  esac

  [ -n "$out" ] && [ -f "$out" ] || out=/dev/null

  if [ -z "$reason" ] && grep -q -e "GNAT BUG DETECTED" -e "terminated by signal" \
       -e "internal compiler error" "$out"; then
    reason="compiler crash"
  fi

  if [ -z "$reason" ]; then
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      if ! grep -qF -- "$line" "$out"; then
        reason="expected text not found: $line"
        break
      fi
    done < "$spec/expects"
  fi

  if [ -z "$reason" ] && [ -s "$spec/expect_lines" ]; then
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      if ! sed 's/^[[:space:]]*//; s/[[:space:]]*$//' "$out" \
           | grep -qxF -- "$line"; then
        reason="expected line not found: $line"
        break
      fi
    done < "$spec/expect_lines"
  fi

  if [ -z "$reason" ]; then
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      if grep -qF -- "$line" "$out"; then
        reason="unexpected text found: $line"
        break
      fi
    done < "$spec/not_expects"
  fi

  if [ -z "$reason" ] && [ -n "$nerrors" ]; then
    count=$(grep -c "error:" "$out")
    if [ "$count" -ne "$nerrors" ]; then
      reason="expected $nerrors error lines, got $count"
    fi
  fi

  local t1=$EPOCHREALTIME
  {
    if [ -z "$reason" ]; then
      echo "PASS $label"
    else
      echo "FAIL $label: $reason"
      if [ $VERBOSE -eq 1 ]; then
        cat "$detail"
        sed 's/^/    | /' "$out"
      fi
    fi
  } > "$WORK/res/$seq.tmp"
  echo "$t0 $t1" > "$WORK/res/$seq.time"
  if [ -z "$reason" ] && [ $KEEP -eq 0 ]; then
    rm -rf "$dir"
  fi
  mv "$WORK/res/$seq.tmp" "$WORK/res/$seq"
}

# check_output DIR SPEC DETAIL: compare DIR/run.out with the OUTPUT lines;
# print a reason if they differ
check_output () {
  local dir=$1 spec=$2 detail=$3
  if ! cmp -s "$spec/outputs" "$dir/run.out"; then
    echo "program output differs"
    diff "$spec/outputs" "$dir/run.out" | head -40 | sed 's/^/    /' >> "$detail"
  fi
}

# run_plain DIR FILE WITH SWITCHES EXE VG USE_VG SPEC DETAIL: uninstrumented
# build, native run, and valgrind if USE_VG; print the failure reason
run_plain () {
  local dir=$1 file=$2 with=$3 switches=$4 exe=$5 vg=$6 use_vg=$7 spec=$8
  local detail=$9 base status r
  base=$(basename "$file")
  r=$(prepare_dir "$dir" "$file" "$with")
  if [ -n "$r" ]; then echo "$r"; return; fi
  (cd "$dir" && timeout -k 10 "$TIMEOUT" gnatmake -q $switches ${RUN_EXTRA_SWITCHES:-} \
     "$base") >"$dir/compiler.out" 2>&1
  status=$?
  if [ $status -eq 124 ]; then echo "build timed out after ${TIMEOUT}s"; return; fi
  if [ $status -ne 0 ]; then echo "build failed (status $status)"; return; fi
  (cd "$dir" && timed_run "$TIMEOUT" run.out "./$exe")
  status=$?
  if [ $status -ne 0 ]; then
    echo "$(status_reason program $status)"
    sed 's/^/    > /' "$dir/run.out" | head -20 >> "$detail"
    return
  fi
  r=$(check_output "$dir" "$spec" "$detail")
  if [ -n "$r" ]; then echo "$r"; return; fi
  [ "$use_vg" = 1 ] || return

  local vg_opts="--leak-check=full --show-leak-kinds=all"
  [ "$vg" = 3 ] && vg_opts="--leak-check=no"
  (cd "$dir" && timed_run $((TIMEOUT * 4)) valgrind.out \
     "$VALGRIND_BIN" $vg_opts --num-callers=50 "./$exe")
  status=$?
  if [ $status -eq 124 ]; then
    echo "valgrind run timed out after $((TIMEOUT * 4))s"; return
  fi
  local vg_leak=0
  if [ "$vg" = 1 ]; then
    grep -q "in use at exit: 0 bytes in 0 blocks" "$dir/valgrind.out" || vg_leak=1
  elif [ "$vg" = 2 ]; then
    if grep -E -q "(definitely|indirectly|possibly) lost: [1-9]" "$dir/valgrind.out"; then
      vg_leak=1
    elif ! check_reachable "$dir/valgrind.out"; then
      vg_leak=1
    fi
  fi
  if ! grep -q "ERROR SUMMARY: 0 errors" "$dir/valgrind.out" || [ $vg_leak -eq 1 ]; then
    echo "valgrind reports errors or leaks"
    grep -E "ERROR SUMMARY|in use at exit|Invalid|lost|uninitialised" \
      "$dir/valgrind.out" | head -20 | sed 's/^/    /' >> "$detail"
  fi
}

# run_asan DIR FILE WITH SWITCHES EXE VG SPEC DETAIL: build with ASan, run,
# check output and the ASan/LSan reports; print the failure reason
run_asan () {
  local dir=$1 file=$2 with=$3 switches=$4 exe=$5 vg=$6 spec=$7 detail=$8
  local base status r opts lsan
  base=$(basename "$file")
  r=$(prepare_dir "$dir" "$file" "$with")
  if [ -n "$r" ]; then echo "$r"; return; fi
  (cd "$dir" && timeout -k 10 "$TIMEOUT" gnatmake -q $switches ${RUN_EXTRA_SWITCHES:-} \
     $ASAN_CFLAGS "$base" -largs $ASAN_LFLAGS) >"$dir/compiler.out" 2>&1
  status=$?
  if [ $status -eq 124 ]; then echo "ASan build timed out after ${TIMEOUT}s"; return; fi
  if [ $status -ne 0 ]; then echo "ASan build failed (status $status)"; return; fi

  # first run: output, ASan errors, and leaks as the directive says
  case $vg in
    1) opts="detect_leaks=1"; lsan="$LSAN_NOROOTS:suppressions=$LSAN_COMMON_SUPP" ;;
    2) opts="detect_leaks=1"; lsan="suppressions=$LSAN_COMMON_SUPP" ;;
    *) opts="detect_leaks=0"; lsan="" ;;
  esac
  (cd "$dir" && ASAN_OPTIONS="$ASAN_COMMON:$opts:log_path=$dir/asan1" \
     LSAN_OPTIONS="$lsan" timed_run "$TIMEOUT" run.out "./$exe")
  status=$?
  if [ $status -eq $ASAN_EXIT ] || asan_log_bad "$dir" asan1; then
    if grep -q "LeakSanitizer" "$dir"/asan1.* 2>/dev/null \
       && ! grep -q "ERROR: AddressSanitizer" "$dir"/asan1.* 2>/dev/null; then
      if [ "$vg" = 1 ]; then
        echo "LeakSanitizer: heap blocks left at exit"
      else
        echo "LeakSanitizer: memory lost"
      fi
      # the fast unwinder stops in the run time: run again with full
      # allocation stacks for the report (log files asan1full.*)
      (cd "$dir" && ASAN_OPTIONS="$ASAN_COMMON:$opts:fast_unwind_on_malloc=0:log_path=$dir/asan1full" \
         LSAN_OPTIONS="$lsan" timed_run "$TIMEOUT" run1full.out "./$exe")
      asan_report "$dir" asan1full | sed 's/^/    /' >> "$detail"
    else
      echo "AddressSanitizer reports an error"
      asan_report "$dir" asan1 | sed 's/^/    /' >> "$detail"
    fi
    return
  fi
  if [ $status -ne 0 ]; then
    echo "$(status_reason "program (ASan)" $status)"
    sed 's/^/    > /' "$dir/run.out" | head -20 >> "$detail"
    return
  fi
  r=$(check_output "$dir" "$spec" "$detail")
  if [ -n "$r" ]; then echo "$r (ASan build)"; return; fi

  # second run (tasking): everything still allocated must be allow-listed
  if [ "$vg" = 2 ]; then
    (cd "$dir" && ASAN_OPTIONS="$ASAN_COMMON:detect_leaks=1:fast_unwind_on_malloc=0:log_path=$dir/asan2" \
       LSAN_OPTIONS="$LSAN_NOROOTS:suppressions=$WORK/lsan-tasking.supp" \
       timed_run "$TIMEOUT" run2.out "./$exe")
    status=$?
    if [ $status -eq $ASAN_EXIT ] || asan_log_bad "$dir" asan2; then
      if grep -q "ERROR: AddressSanitizer" "$dir"/asan2.* 2>/dev/null; then
        echo "AddressSanitizer reports an error (second run)"
      else
        echo "LeakSanitizer: blocks left at exit not allocated by the tasking run time"
      fi
      asan_report "$dir" asan2 | sed 's/^/    /' >> "$detail"
      return
    fi
    if [ $status -ne 0 ]; then
      echo "$(status_reason "program (ASan, second run)" $status)"
      return
    fi
  fi
}

# run_tsan DIR FILE WITH SWITCHES EXE SPEC DETAIL: build with TSan, run,
# check output and the TSan reports; print the failure reason
run_tsan () {
  local dir=$1 file=$2 with=$3 switches=$4 exe=$5 spec=$6 detail=$7
  local base status r f
  base=$(basename "$file")
  r=$(prepare_dir "$dir" "$file" "$with")
  if [ -n "$r" ]; then echo "$r"; return; fi
  (cd "$dir" && timeout -k 10 "$TIMEOUT" gnatmake -q $switches ${RUN_EXTRA_SWITCHES:-} \
     $TSAN_CFLAGS "$base" -largs $TSAN_LFLAGS) >"$dir/compiler.out" 2>&1
  status=$?
  if [ $status -ne 0 ]; then echo "TSan build failed (status $status)"; return; fi
  (cd "$dir" && TSAN_OPTIONS="$TSAN_COMMON:log_path=$dir/tsan" \
     timed_run $((TIMEOUT * 2)) run.out "./$exe")
  status=$?
  if [ $status -eq $ASAN_EXIT ] || cat "$dir"/tsan.* 2>/dev/null | grep -q "WARNING: ThreadSanitizer"; then
    echo "ThreadSanitizer: $(cat "$dir"/tsan.* | grep -c 'WARNING: ThreadSanitizer') report(s)"
    for f in "$dir"/tsan.*; do
      grep -E -m 20 "WARNING|SUMMARY|^    #[0-3] " "$f"
    done | sed 's/^/    /' >> "$detail"
    return
  fi
  if [ $status -ne 0 ]; then
    echo "$(status_reason "program (TSan)" $status)"
    return
  fi
  r=$(check_output "$dir" "$spec" "$detail")
  if [ -n "$r" ]; then echo "$r (TSan build)"; fi
}

# --------------------------------------------------------------- parsing

# write_case FILE IDX MODE SWITCHES ... : record one case in $WORK/spec
NCASES=0
NSELECTED=0
write_case () {
  local file=$1 idx=$2 mode=$3 switches=$4 expects=$5 not_expects=$6
  local nerrors=$7 outputs=$8 with=$9 vg=${10} memdir=${11}
  local base ov tools label
  base=$(basename "$file")
  ov=$(memcheck_override "$base" "$idx" "$memdir")
  if [ "$vg" = 0 ] && [ $ASAN_ALL -eq 1 ] && [ "$mode" = run ] \
     && [ "$ov" != valgrind ] && { [ "$MEM" = asan ] || [ "$MEM" = both ]; }; then
    vg=3; ov=asan-only
  fi
  if [ "$mode" = run ]; then tools=$(tools_for "$vg" "$ov"); else tools=""; fi
  label=$(make_label "$base" "$idx" "$mode" "$switches" "$vg" "$tools")
  NCASES=$((NCASES + 1))
  if [ -n "$FILTER" ] && ! printf '%s\n' "$label" | grep -E -q -- "$FILTER"; then
    return
  fi
  NSELECTED=$((NSELECTED + 1))
  local seq
  printf -v seq '%05d' $NSELECTED
  local d=$WORK/spec/$seq
  mkdir -p "$d"
  if [ -n "${skip_with:-}" ]; then
    local sw=${skip_with%% *}
    case " ${RUN_EXTRA_SWITCHES:-} " in
      *" $sw "*)
        echo "SKIP $label: with $sw (${skip_with#* })" > "$WORK/res/$seq"
        echo "0 0" > "$WORK/res/$seq.time"
        : > "$d/bad"
        return ;;
    esac
  fi
  printf '%s\n' "$file" "$idx" "$mode" "$switches" "$nerrors" "$with" "$vg" \
    "$tools" "$label" > "$d/meta"
  printf '%s' "$expects" > "$d/expects"
  printf '%s' "$not_expects" > "$d/not_expects"
  printf '%s' "${expect_lines:-}" > "$d/expect_lines"
  printf '%s' "$outputs" > "$d/outputs"
  case " ${RUN_EXTRA_SWITCHES:-} " in
    *" -gnatV"*)
      [ -n "${outputs_va:-}" ] && printf '%s' "$outputs_va" > "$d/outputs" ;;
  esac
  case " $tools " in *" asan "*) NEED_ASAN=1 ;; esac
  case " $tools " in *" valgrind "*) NEED_VG=1 ;; esac
  case " $tools " in *" tsan "*) NEED_TSAN=1 ;; esac
}

# a file without any TEST line is a failing pseudo-case
write_bad_file () {
  local name=$1
  NCASES=$((NCASES + 1))
  if [ -n "$FILTER" ] && ! printf '%s\n' "$name" | grep -E -q -- "$FILTER"; then
    return
  fi
  NSELECTED=$((NSELECTED + 1))
  local seq
  printf -v seq '%05d' $NSELECTED
  mkdir -p "$WORK/spec/$seq"
  echo "FAIL $name: no TEST line" > "$WORK/res/$seq"
  echo "0 0" > "$WORK/res/$seq.time"
  : > "$WORK/spec/$seq/bad"
}

# parse_file FILE: same parser as tools/run-tests.sh (plus MEMCHECK)
parse_file () {
  local file=$1 idx=0 mode="" have_case=0 with="" vg=0 memdir="" line rest
  local switches="" expects="" not_expects="" nerrors="" outputs=""
  local expect_lines="" outputs_va="" skip_with=""
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      "--  TEST: "*)
        if [ $have_case -eq 1 ]; then
          write_case "$file" "$idx" "$mode" "$switches" "$expects" \
                     "$not_expects" "$nerrors" "$outputs" "$with" "$vg" "$memdir"
        fi
        idx=$((idx + 1))
        have_case=1
        rest=${line#--  TEST: }
        mode=${rest%% *}
        if [ "$rest" = "$mode" ]; then switches=""; else switches=${rest#* }; fi
        expects=""; not_expects=""; nerrors=""; outputs=""; with=""; vg=0
        expect_lines=""; outputs_va=""; skip_with=""
        memdir=""
        ;;
      "--  EXPECT: "*)
        expects+="${line#--  EXPECT: }"$'\n' ;;
      "--  EXPECT-LINE: "*)
        expect_lines+="${line#--  EXPECT-LINE: }"$'\n' ;;
      "--  NOT-EXPECT: "*)
        not_expects+="${line#--  NOT-EXPECT: }"$'\n' ;;
      "--  ERRORS: "*)
        nerrors=${line#--  ERRORS: } ;;
      "--  OUTPUT: "*)
        outputs+="${line#--  OUTPUT: }"$'\n' ;;
      "--  SKIP-WITH: "*)
        skip_with=${line#--  SKIP-WITH: } ;;
      "--  OUTPUT-VA: "*)
        outputs_va+="${line#--  OUTPUT-VA: }"$'\n' ;;
      "--  OUTPUT:")
        outputs+=$'\n' ;;
      "--  WITH: "*)
        with+="${line#--  WITH: } " ;;
      "--  VALGRIND")
        vg=1 ;;
      "--  VALGRIND-TASKING")
        vg=2 ;;
      "--  VALGRIND-ACCESS")
        vg=3 ;;
      "--  MEMCHECK: "*)
        rest=${line#--  MEMCHECK: }
        memdir=${rest%% *} ;;
    esac
  done < "$file"

  if [ $have_case -eq 1 ]; then
    write_case "$file" "$idx" "$mode" "$switches" "$expects" "$not_expects" \
               "$nerrors" "$outputs" "$with" "$vg" "$memdir"
  else
    write_bad_file "$(basename "$file")"
  fi
}

# ------------------------------------------------------------ main part

# probe_asan: succeed if an Ada program built with -fsanitize=address runs
# and ASan detects a use after free in it
probe_asan () {
  local d=$WORK/probe
  mkdir -p "$d"
  cat > "$d/probe.adb" <<'EOF'
with Ada.Unchecked_Deallocation;
procedure Probe is
   type P is access Integer;
   procedure Free is new Ada.Unchecked_Deallocation (Integer, P);
   X : P := new Integer'(1);
   Y : constant P := X;
begin
   Free (X);
   Y.all := 2;
end Probe;
EOF
  (cd "$d" && gnatmake -q $ASAN_CFLAGS probe.adb -largs $ASAN_LFLAGS) \
    >"$d/build.out" 2>&1 || return 1
  (cd "$d" && ASAN_OPTIONS="$ASAN_COMMON:log_path=$d/log" ./probe) >/dev/null 2>&1
  [ $? -eq $ASAN_EXIT ] && grep -q heap-use-after-free "$d"/log.* 2>/dev/null
}

mkdir -p "$WORK/spec" "$WORK/res" "$WORK/case"
NEED_ASAN=0
NEED_VG=0
NEED_TSAN=0

for file in "${FILES[@]}"; do
  if [ ! -f "$file" ]; then
    echo "no such test file: $file" >&2
    exit 2
  fi
  parse_file "$file"
done

if [ $LIST -eq 1 ]; then
  for d in "$WORK"/spec/*; do
    [ -d "$d" ] || continue
    if [ -f "$d/bad" ]; then
      sed 's/^FAIL //' "$WORK/res/$(basename "$d")"
    else
      sed -n 9p "$d/meta"
    fi
  done
  echo "($NSELECTED of $NCASES cases)"
  exit 0
fi

if [ $NEED_ASAN -eq 1 ] && ! probe_asan; then
  echo "AddressSanitizer does not work with this compiler (-fsanitize=address):" >&2
  sed 's/^/  /' "$WORK/probe/build.out" >&2
  if [ "$FALLBACK" = valgrind ]; then
    echo "falling back to valgrind (--fallback=valgrind)" >&2
    MEM=valgrind
    # recompute the checkers of every case
    rm -rf "$WORK/spec" "$WORK/res"; mkdir -p "$WORK/spec" "$WORK/res"
    NCASES=0; NSELECTED=0; NEED_ASAN=0; NEED_VG=0
    for file in "${FILES[@]}"; do parse_file "$file"; done
  else
    echo "use --mem=valgrind, or --fallback=valgrind" >&2
    exit 2
  fi
fi
if [ $NEED_VG -eq 1 ] && [ ! -x "$VALGRIND_BIN" ]; then
  echo "valgrind not found at $VALGRIND_BIN" >&2
  exit 2
fi
for f in "$LSAN_COMMON_SUPP" "$LSAN_TASKING_SUPP"; do
  if [ $NEED_ASAN -eq 1 ] && [ ! -f "$f" ]; then
    echo "missing suppression file $f" >&2
    exit 2
  fi
done
# instrumented copies of run-time units (see --asan-rts): compiled with
# the switches of the run time (A lines of their ALI files in adalib) plus
# ASan; gnatmake finds them first through -aO
build_rts () {
  local d=$1 flags=$2 u adainc
  mkdir -p "$d"
  adainc=$(dirname "$(gcc -print-libgcc-file-name)")/adainclude
  for u in $ASAN_RTS; do
    if [ ! -f "$adainc/$u.adb" ] && [ ! -f "$adainc/$u.ads" ]; then
      echo "--asan-rts: no run-time unit $u in $adainc" >&2; return 1
    fi
    cp "$adainc/$u".ad? "$d/"
    if [ -f "$d/$u.adb" ]; then f=$u.adb; else f=$u.ads; fi
    (cd "$d" && gcc -c -O2 -g -gnatp -gnatg $flags "$f") > "$d/$u.build" 2>&1 \
      || { echo "--asan-rts: cannot compile $u:" >&2; cat "$d/$u.build" >&2; return 1; }
    chmod a-w "$d/$u.ali"
  done
}
if [ $NEED_ASAN -eq 1 ] && [ -n "$ASAN_RTS" ]; then
  build_rts "$WORK/asan-rts" "$ASAN_CFLAGS" || exit 2
  ASAN_CFLAGS+=" -aO$WORK/asan-rts"
fi
if [ $NEED_TSAN -eq 1 ]; then
  [ -f "$TSAN_SUPP" ] || { echo "missing suppression file $TSAN_SUPP" >&2; exit 2; }
  if [ -n "$ASAN_RTS" ]; then
    build_rts "$WORK/tsan-rts" "$TSAN_CFLAGS" || exit 2
    TSAN_CFLAGS+=" -aO$WORK/tsan-rts"
  fi
fi

# LeakSanitizer takes one suppression file: the tasking one includes the
# common one
if [ $NEED_ASAN -eq 1 ]; then
  cat "$LSAN_COMMON_SUPP" "$LSAN_TASKING_SUPP" > "$WORK/lsan-tasking.supp"
fi

# The workers get their variables and functions from a generated script
# rather than from the environment (export -f would put every function
# body into the environment of the test programs, which moves their stack
# and changes the outcome of the stack-overflow tests)
export PATH
{
  echo "set -u"
  declare -p ROOT TESTDIR VALGRIND_BIN LIB64 ALLOW_LIST WORK VERBOSE TIMEOUT \
    KEEP ASAN_EXIT ASAN_CFLAGS ASAN_LFLAGS ASAN_COMMON LSAN_NOROOTS \
    LSAN_COMMON_SUPP ASAN_PLAIN TSAN_CFLAGS TSAN_LFLAGS TSAN_COMMON TSAN_SUPP
  declare -f run_case run_plain run_asan run_tsan check_output \
    check_reachable timed_run status_reason prepare_dir asan_report asan_log_bad
  echo 'run_case "$1"'
} > "$WORK/worker.sh"

T_START=$EPOCHREALTIME

# run the cases in the background, JOBS at a time (the longest first would
# be better for the makespan, but the file order keeps it simple)
for d in "$WORK"/spec/*; do
  [ -d "$d" ] && [ ! -f "$d/bad" ] && basename "$d"
done | xargs -r -P "$JOBS" -n 1 bash "$WORK/worker.sh" &
XARGS_PID=$!
# timeout(1) puts each program in its own process group, out of reach of
# the terminal's ^C: kill the whole tree of the workers
kill_tree () {
  local c
  for c in $(pgrep -P "$1"); do kill_tree "$c"; done
  kill -TERM "$1" 2>/dev/null
}
trap 'kill_tree $XARGS_PID; exit 130' INT TERM

# print the results in order as they arrive
pass=0
fail=0
skip=0
failed_names=()
total_case_time=0
for d in "$WORK"/spec/*; do
  [ -d "$d" ] || continue
  seq=$(basename "$d")
  res=$WORK/res/$seq
  while [ ! -f "$res" ]; do
    if ! kill -0 $XARGS_PID 2>/dev/null && [ ! -f "$res" ]; then
      sleep 0.2
      [ -f "$res" ] && break
      label=$(sed -n 9p "$d/meta")
      echo "FAIL $label: runner error (no result)" > "$res"
      break
    fi
    sleep 0.1
  done
  first=$(head -n 1 "$res")
  if [ $SHOW_TIME -eq 1 ]; then
    read -r a b < "$res.time"
    el=$(awk -v a="$a" -v b="$b" 'BEGIN { printf "%.2f", b - a }')
    echo "$first [${el}s]"
    total_case_time=$(awk -v t="$total_case_time" -v e="$el" 'BEGIN { print t + e }')
  else
    echo "$first"
  fi
  tail -n +2 "$res"
  case $first in
    PASS*) pass=$((pass + 1)) ;;
    SKIP*) skip=$((skip + 1)) ;;
    *)
      fail=$((fail + 1))
      name=${first#FAIL }
      failed_names+=("${name%%: *}")
      ;;
  esac
done
wait $XARGS_PID 2>/dev/null
T_END=$EPOCHREALTIME

echo
if [ $skip -ne 0 ]; then skipped=" ($skip skipped)"; else skipped=""; fi
echo "Summary: $pass passed, $fail failed, $((pass + fail)) total$skipped"
if [ $fail -ne 0 ]; then
  for n in "${failed_names[@]}"; do
    echo "  failed: $n"
  done
fi
if [ $SHOW_TIME -eq 1 ]; then
  # "times" must run in this shell (not in a subshell) to see the CPU time
  # of the workers
  times > "$WORK/times"
  read -r cu cs < <(tr '\n' ' ' < "$WORK/times" | sed 's/m/ /g; s/s//g' | awk '
    { print $5 * 60 + $6, $7 * 60 + $8 }')
  awk -v a="$T_START" -v b="$T_END" -v s="$total_case_time" -v j="$JOBS" \
      -v cu="$cu" -v cs="$cs" -v l="$(cut -d' ' -f1-3 /proc/loadavg)" \
      -v m="$MEM" 'BEGIN {
    printf "Time: %.1fs wall (-j %d, --mem=%s), %.1fs summed over cases, CPU %.1fs user + %.1fs sys; load average at end %s\n", b - a, j, m, s, cu, cs, l }'
fi
[ $fail -eq 0 ]
