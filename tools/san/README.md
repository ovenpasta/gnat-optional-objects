# Sanitizers for tests/optional (tools/run-tests-fast.sh)

In short: `tools/run-tests-fast.sh` runs the suite in parallel, with ASan
(+LeakSanitizer) instead of valgrind for the `VALGRIND*` cases. All 1097
cases pass in every mode, with no verdict differing between valgrind and
ASan. Times on this shared machine: old runner 23 min, new runner 2.5 min
(default, ASan), 3.7 min (`--mem=valgrind`), 5 min (`--mem=both`). What
valgrind still adds is uninitialised reads, and accesses that libgnat's
own loops make (calls to memcpy/memcmp/... are intercepted by ASan). Use
`--mem=both` before a review. The rest of this file explains the mapping,
the options and the measurements.

`tools/run-tests-fast.sh` replaces `tools/run-tests.sh`: same test files,
same directives, same `PASS`/`FAIL` lines and summary, same exit status,
plus parallel execution (`-j`, default: all CPUs) and a choice of memory
checker for the `VALGRIND*` cases (`--mem=asan` by default). The old
runner is unchanged.

Files here:

| file | used for |
|---|---|
| `lsan-common.supp` | LeakSanitizer suppressions for every leak check: blocks that valgrind frees itself at exit (libstdc++ emergency EH pool) |
| `lsan-tasking.supp` | the `VALGRIND-TASKING` allow-list, counterpart of `tools/valgrind-tasking-allow.txt` |
| `tsan.supp` | ThreadSanitizer suppressions (`--mem=tsan`, experimental) |
| `helgrind-optpin.supp` | helgrind/drd suppressions of `tools/stress-rt.sh`: one entry per access site of `s-optpin.adb` that these tools cannot judge (C11 atomics, and plain accesses ordered only by them), each justified in the file, with `#@` lines that the script checks against the installed `s-optpin.adb`; plus three upstream GNAT/glibc entries |
| (retired) `valgrind-only.txt` | its entries are now `--  MEMCHECK: valgrind|both` directives in the test files |

## Usage

    tools/run-tests-fast.sh                      # whole suite, ASan, -j$(nproc)
    tools/run-tests-fast.sh --mem=both           # valgrind and ASan (thorough)
    tools/run-tests-fast.sh --mem=valgrind       # exactly the old checks, in parallel
    tools/run-tests-fast.sh --list --filter 'opt_pin_'    # what would run
    tools/run-tests-fast.sh -v --time tests/optional/opt_pin_oom.adb
    tools/run-tests-fast.sh --help

Options: `-j N`, `--mem=asan|valgrind|both|none|tsan`, `--asan-plain=yes|no`,
`--asan-stack=yes|no`, `--asan-rts=UNITS`, `--fallback=valgrind`,
`--ignore-memcheck`, `--asan-all`, `--timeout SECS`, `--filter REGEX`,
`--list`, `--time`, `--keep`, `-v` (documented at the top of the script).
`RUN_EXTRA_SWITCHES` works as before. Put `TMPDIR` on a disk if /tmp is a
small tmpfs (the directories of passing cases are removed at once, so the
peak is about one build per job, but `--keep` keeps everything).

Recommended:

* quick check: `tools/run-tests-fast.sh` (ASan, no second plain build of
  the memory-checked cases, all CPUs; about 2.5 min on this machine under
  load, 10x faster than the old runner); `--mem=none` for an even
  quicker functional pass (2 min);
* thorough pre-review run: `tools/run-tests-fast.sh --mem=both` (every
  `VALGRIND*` case built twice: plain + valgrind exactly as before, and
  ASan; a case fails if either fails; about 5 min), optionally followed
  by `--asan-all` (ASan on the cases without a memory directive) and
  `--mem=tsan` (tasking cases; expect the 16 known test-code races).

## How the directives map to ASan

The case is built with `-fsanitize=address` (compile and link; see "Build
flags") and run natively. ASan/LSan reports go to log files
(`log_path`), never to the program's stdout/stderr, so `OUTPUT` is compared
exactly as before; `exitcode=86` makes a report distinguishable from the
program's own exit status (the tests exit with 0, or 1 for an unhandled
exception).

* `VALGRIND` (valgrind: `ERROR SUMMARY: 0 errors` and `in use at exit: 0
  bytes in 0 blocks`). ASan error = FAIL. Leaks: LeakSanitizer normally
  reports only *unreachable* blocks (valgrind's definitely + indirectly
  lost); a block still referenced from a library-level variable at exit
  is not reported, while valgrind's "in use at exit: 0" counts it.
  `report_objects=1` does not change what is reported. What does: running
  LSan with **no roots** (`use_globals=0:use_stacks=0:use_tls=0:
  use_registers=0`): nothing is then reachable, so every heap block still
  allocated at exit is reported. This is the exact equivalent of "0 bytes
  in use at exit" except for blocks that valgrind releases itself before
  counting (it calls `__libc_freeres` and `__gnu_cxx::__freeres`): the
  only one seen in this suite is the emergency exception pool of
  libstdc++ (libasan.so depends on libstdc++.so), suppressed by
  `lsan-common.supp`. Checked with a program that keeps a block in a
  library-level variable: default LSan passes it, no-roots LSan fails it
  (as valgrind does).
* `VALGRIND-TASKING` (valgrind: nothing definitely/indirectly/possibly
  lost, and every still-reachable block has an allocation frame in the
  allow-list). Two runs of the same executable: (1) ASan errors and LSan
  with the normal roots and no tasking suppression = "nothing lost"; (2)
  LSan with no roots and `lsan-common.supp` + `lsan-tasking.supp` =
  "everything still allocated was allocated by `System.Tasking.Initialize`,
  the `Async_Delays` timer task, or `System.Optional_Pins.Choose_Mode/Claim`".
  LSan suppressions match any frame of the allocation stack, like the
  awk check of the old runner. Difference: valgrind's "possibly lost"
  (only interior pointers) is reachable for LSan, so in run (1) such a
  block passes; in run (2) it fails unless allow-listed.
  Run (2) uses `fast_unwind_on_malloc=0`: the run time is built without
  frame pointers, so the fast unwinder stops at `__gnat_malloc` and the
  suppressions would never match; the slow unwinder costs 10-20 times
  more on allocation-heavy programs, so it is used only there (and to
  re-run a failing leak check for a readable report).
* `VALGRIND-ACCESS`: ASan errors only (`detect_leaks=0`).

## Build flags and ASAN_OPTIONS (and why)

Compile: `-fsanitize=address -fno-omit-frame-pointer -g
--param=asan-instrumentation-with-call-threshold=0`; link:
`-fsanitize=address -shared-libgcc -Wl,-rpath,gcc/install/lib64`; plus an
instrumented copy of `s-optpin` (below).

* `-Wl,-rpath,.../gcc/install/lib64`: without it the executable picks up
  the system's libasan.so.8 (Debian GCC 14), not the one built with GCC 16.
* `-shared-libgcc`: with the static unwinder (the default for Ada) the
  executable contains its own `_Unwind_RaiseException`, so ASan's
  interceptor of it never runs; exceptions raised inside the
  uninstrumented run time (Storage_Error of a stack overflow, the abort
  signal, Program_Error of `System.Optional_Pins`) then leave stale stack
  redzones behind. With libgcc_s.so the interceptor calls
  `__asan_handle_no_return` for every Ada exception.
* `--param=asan-instrumentation-with-call-threshold=0`: same detection,
  checks as calls; the -O2 builds of large generic instances compile
  about 40% faster (opt_corpus2_d14_ledger -O2: 41 s -> 24 s). The build,
  not the run, dominates the cost of an ASan case here.
* `--asan-stack=no` adds `--param=asan-stack=0`: no stack redzones, so no
  stack-buffer-overflow / use-after-scope detection (valgrind has
  neither) and ASan builds cost about as much as plain ones.
* `--asan-rts=s-optpin` (default): `s-optpin.adb` (the run-time unit of
  this project, `System.Optional_Pins`) is compiled once per invocation
  with the run time's switches plus ASan into `$WORK/asan-rts` and found
  first through `-aO`, so the pin tables, the group stack and the
  lock-free list of tables are checked like user code. This works for any
  run-time unit (verified with `i-cstrin`: `Interfaces.C.Strings.Value` of
  a freed string is missed with libgnat's copy, found with the
  instrumented one).

ASAN_OPTIONS:
`exitcode=86:allocator_may_return_null=1:malloc_context_size=50:handle_segv=0:handle_sigbus=0:handle_sigfpe=0:use_sigaltstack=0:detect_stack_use_after_return=0:log_path=...`
plus `detect_leaks=0|1` per directive; LSAN_OPTIONS:
`suppressions=...` and, for the no-roots runs,
`use_globals=0:use_stacks=0:use_tls=0:use_registers=0`.

* `use_sigaltstack=0`: the tasking run time installs its own alternate
  signal stack in every task; with ASan's default, ASan fails a CHECK
  (`sigaltstack(&altstack, &oldstack)`) at the end of every task and
  prints it on stderr (breaks OUTPUT).
* `detect_stack_use_after_return=0`: this libasan enables fake stacks by
  default; a nested subprogram whose `'Address` is taken (trampoline, e.g.
  `Release_Y'Address` in tools/test-dlopen-pins.sh m2) then lives on a
  non-executable fake stack and the call jumps into it (SIGSEGV, seen as
  Storage_Error from s-intman.adb). Off, m1/m2/m3 of the dlopen test pass
  under ASan.
* `handle_segv=0` etc.: GNAT maps SIGSEGV/SIGBUS/SIGFPE to
  Storage_Error/Constraint_Error itself (and installs its handlers after
  ASan anyway); stack-overflow tests need GNAT's handler.
* `allocator_may_return_null=1`: a failing allocation returns null as in
  libc, so GNAT raises Storage_Error instead of ASan aborting.
* `malloc_context_size=50`: as `valgrind --num-callers=50`.
* `fast_unwind_on_malloc` stays 1 except as said above.

## Compatibility of ASan with this GNAT run time

| feature | result |
|---|---|
| exceptions (ZCX) through instrumented frames | works (every test that raises/handles passes; 1097/1097) |
| secondary stack | works (function results of unconstrained types; a read of a freed block through a function result is reported) |
| tasking (libgnarl, many tasks, termination) | works with `use_sigaltstack=0`; all 98 `VALGRIND-TASKING` cases pass both leak runs |
| abort / ATC | works (opt_pin_tasks_abort, opt_cov_atc*, opt_abort_adjust); one unreproduced CHECK failure in `__asan_handle_no_return` -> `sigaltstack` interceptor was seen before `-shared-libgcc` (0 in 400 runs afterwards) |
| stack overflow -> Storage_Error | works with `handle_segv=0:use_sigaltstack=0`, in the main task and in tasks (opt_rt_overflow_detach/unpin pass under `--asan-all`; they have no valgrind directive because memcheck reports uninitialised values in `_Unwind_RaiseException` after any task stack overflow) |
| stack budget measured to the byte | does not work: opt_rt_probe_guard (R = 1500 bytes left) - ASan frames are larger; marked `--  MEMCHECK: valgrind` |
| malloc failure injection (`-Wl,--wrap=malloc`) | works (opt_pin_oom: `__real_malloc` is ASan's malloc) |
| dlopen of an Ada shared library with tasking | works (tools/test-dlopen-pins.sh rebuilt with ASan: m1, m2, m3 pass) once `detect_stack_use_after_return=0` |
| exact heap behaviour (counts, "total heap usage") | no test depends on it (custom pools allocate from arrays, invisible to both checkers) |
| deep recursion | works: opt_corpus2_d21_deep (3000-deep recursion) 9 s under ASan vs 43 s under valgrind, 1.6 s native; no 10^5-10^6-deep recursion in the suite |
| -O2, -gnatp, -gnata, -gnatVa, -gnatn, -gnatN | work (all such cases pass) |
| Ada.Task_Attributes, pragma Thread_Local_Storage (s-optpin) | work (opt_nat_task_attr_size; every pin test, s-optpin instrumented) |

## Detection power

Small deliberately wrong programs (scratch, not part of the suite), each
built at -O0 and -O2, valgrind on the plain build, ASan (+LSan) on the
instrumented one. Same result at -O0 and -O2 unless noted.

| # | bug | valgrind memcheck | ASan/LSan |
|---|---|---|---|
| 1 | heap use after free, read | yes | yes |
| 2 | heap use after free, write | yes | yes |
| 3 | double free (Unchecked_Deallocation twice) | yes | yes |
| 4 | heap overflow, one element past the end (-gnatp) | yes | yes |
| 5 | leak (unreachable block) | yes | yes |
| 5b | block still reachable at exit (library-level variable) | yes (`VALGRIND`) | only with no-roots LSan (the runner's `VALGRIND` mapping) |
| 6a | use after free after 30 MB of other blocks were freed, address reused by a live block | **no** (freelist 20 MB) | yes (quarantine 256 MB) |
| 6b | same after 400 MB | no | no |
| 7 | stack buffer overflow (-gnatp) | **no** | yes (not with `--asan-stack=no`) |
| 8 | global (library-level array) overflow (-gnatp) | **no** | yes |
| 9 | read of an uninitialised local | yes at -O0, no at -O2 | **no** |
| 10 | null access + large index landing in a mapped global (-gnatp) | no | no (the null check catches it without -gnatp) |
| 11 | libgnat copies a freed String (To_Unbounded_String, memmove) | yes | yes (memmove interceptor) |
| 12 | Ada.Strings.Fixed.Index on a freed String (memcmp in a-strsea) | yes | yes (memcmp interceptor) |
| 13 | Ada.Text_IO.Get_Line into a freed buffer (memcpy in a-tigeli) | yes | yes |
| 14 | Ada.Text_IO.Put_Line of a freed String (memcpy in a-textio) | yes | yes |
| 15 | Ada.Strings.Fixed.Move into a freed String (memmove) | yes | yes |
| 16 | "=" on a freed String (memcmp) | yes | yes |
| 17 | Interfaces.C.Strings.Value of a freed chars_ptr (Ada loop in i-cstrin) | yes | **no**; yes with i-cstrin instrumented |
| 18 | function result (secondary stack) copied from a freed block | yes | yes |
| 19 | Ada.Strings.Hash of a freed String (loop in libgnat) | yes | **no** |
| 20 | Ada.Characters.Handling.To_Upper of a freed String | yes | **no**; yes with the run time instrumented (`gnatmake -a`) |
| 21 | Integer'Value of a freed String (s-valint loop) | yes | **no** |
| 22 | in-place Ada.Strings.Fixed.Translate of a freed String (writes in a loop) | yes | **no** |

What valgrind still adds:

1. uninitialised reads (there is no MSan in GCC); only at -O0 in
   practice;
2. accesses made by uninstrumented run-time code through plain loads and
   stores (not memcpy/memmove/memcmp/strlen..., which ASan intercepts):
   string scanning, hashing, 'Value, character mapping loops. The
   generic containers are instantiated in the test, hence instrumented;
   `System.Optional_Pins` is instrumented by the runner (`--asan-rts`).

What ASan adds: stack and global overflows, use after free beyond
valgrind's 20 MB freelist, checks in the cases that cannot run under
valgrind (stack overflow tests, see `--asan-all`), speed on long runs.

A fully instrumented run time: `gnatmake -a -f -fsanitize=address`
recompiles the whole closure of run-time units of a program (89 units,
about 8 s per program here) and then catches #19-#22; that is too slow
per case but proves the units build. A reusable instrumented run time
would be: compile every unit of `adainclude` once with
`-O2 -g -gnatp -gnatg -fsanitize=address` into a directory (about 800
units; a minute or two with -j16), keep the C objects of `libgnat.a`
uninstrumented, and point builds at it with `-aO` (as `--asan-rts` does
for chosen units) or `--RTS=`. Not done: the installed run time must not
be rebuilt.

## The suite under ASan and under valgrind

All 821 `VALGRIND*` cases (694 `VALGRIND`, 98 `VALGRIND-TASKING`, 29
`VALGRIND-ACCESS` counted as run cases with a directive) pass under ASan
with the mapping above, and under valgrind; the remaining 276 cases do
not involve a memory checker. **No verdict differs** between valgrind
(old runner, new runner `--mem=valgrind`) and ASan (`--mem=asan`, with and
without the plain build, with and without stack instrumentation). ASan
found nothing that valgrind had not.

`--asan-all` (exploration: every run case without a directive also under
ASan, access errors only): the 274 cases without a memory directive pass as
well, except opt_rt_probe_guard (both variants, see above). That includes
the stack-overflow tests and opt_corpus2_d09/d34/d35, which are kept off
valgrind because of "uninitialised value" reports at -O0; so ASan extends
memory checking to cases valgrind cannot take.

## Timings

The machine (16 CPUs) was shared with other jobs: load averages 15-35
during the measurements, so wall times are noisy; CPU times (user+sys of
all children) are less so, but they also grow with the load (slower
cores, shared caches).

| configuration | wall | CPU user+sys | load avg (start -> end) |
|---|---|---|---|
| old runner, sequential (valgrind), measured | 1407 s | 1023 + 130 s | 7.1 -> 20.5 |
| new, `--mem=valgrind -j16` (output identical to the old runner) | 224 s | 1546 + 213 s | 31 -> 33 |
| new, `--mem=none -j16` (lower bound: builds and native runs only) | 113 s | 739 + 149 s | 31 -> 31 |
| new, `--mem=asan -j16`, first flags, plain build too | 279 s | 1916 + 300 s | 17 -> 31 |
| new, `--mem=asan -j16`, first flags, no plain build | 197 s | 1394 + 213 s | 33 -> 31 |
| new, `--mem=asan -j16`, call threshold 0, plain build too | 253 s | (not recorded) | 30 -> 29 |
| new, `--mem=asan -j16`, call threshold 0, no plain build | 171 s | 1196 + 206 s | 25 -> 30 |
| **new, default (`-j16`, as above + 19 `both` cases on valgrind too)** | **142 s** | **1134 + 184 s** | 16 -> 28 |
| new, default + `--asan-stack=no` | 154 s | 1071 + 190 s | 29 -> 32 |
| new, `--mem=both -j16` | 301 s | 2435 + 348 s | 28 -> 28 |
| new, `--asan-all --ignore-memcheck -j16` (275 more cases under ASan) | 163 s | 1252 + 210 s | 32 -> 29 |
| new, default, `-j1` | 1086 s | 753 + 123 s | 28 -> 10 |

Why ASan is not much faster here: almost every program runs for a few
milliseconds, so valgrind's 20-50x slowdown costs ~1-2 s per case while
the build costs 0.5-15 s, and an ASan build at -O2 costs 2-3 times a plain
one (stack redzones on the many address-taken temporaries of the expanded
code). Valgrind dominates only for long runs (opt_corpus2_d21_deep: 150 s
vs 38 s per case) and for tasking. Parallelism (`-j`) is the big win;
ASan's is the extra detection and a moderate speed-up once the build is
made cheaper (`asan-instrumentation-with-call-threshold=0`, no second
plain build, optionally `--asan-stack=no`).

## ThreadSanitizer (`--mem=tsan`, experimental)

`-fsanitize=thread` works with GNAT tasking here: every
`VALGRIND-TASKING` case builds and runs with the expected output.
`report_signal_unsafe=0` is required (an abort or ATC raises from the
signal handler of the run time; TSan then believes everything runs in a
signal handler and reports each malloc/free: 1000-20000 reports per
program in tools/review7/b/t10*). With the uninstrumented libgnat/libgnarl:

* `System.Optional_Pins`: a data race between `malloc` in `New_Table`
  (task A) and `pthread_mutex_lock` of that table in `Lock` (task B). The
  table is published with `__atomic` compare-and-swap/acquire loads, which
  TSan cannot see in uninstrumented code: false positive (t04, t06,
  opt_pin_tasks_stress, intermittently). With `s-optpin` instrumented (the
  runner does it, `--asan-rts`) or the whole closure (`gnatmake -a`),
  **no report at all** for `System.Optional_Pins` in any test or
  tools/review7/b program: its lock-free reads are atomic accesses.
* upstream GNAT: lock-order inversion in
  `Ada.Synchronous_Task_Control.Suspend_Until_True` (S.L then Self, and
  Self then S.L after Sleep): suppressed in `tsan.supp`.
* in the test programs themselves: real (benign by intent) races, e.g.
  `Done : Boolean with Volatile` written by a task and polled by the main
  program in opt_cov_hnd_choice_task, opt_cov_quant_in_guard,
  opt_cov_select_*, opt_cov_task_body* (16 cases fail under
  `--mem=tsan`); Volatile is not a synchronization in Ada (RM 9.10,
  C.6), Atomic would be. Same pattern in tools/review7/b/t01 (`Got`) and
  t11 (`A (2) := A (2) + 1` from several holders); their ports
  tests/optional/opt_rt_b_t01 and opt_rt_b_t11 were fixed on 6 December
  2026 (a protected object instead of the polled `Got`; the holders only
  read the pinned block), and `tools/stress-rt.sh` runs every
  opt_rt_* case under TSan (except opt_rt_b_t10 and opt_rt_probe_guard,
  whose outputs depend on the stack layout).
* missed: synchronization done inside uninstrumented code with atomics
  (gives false positives, above); races inside the uninstrumented run
  time (not seen at all). One segfault (t10s with the closure
  instrumented) and one timeout (rav, 300 s) were not investigated.

Worth it as an occasional extra check of the tasking tests (82 of 98
pass, the 16 others are the test-code races above), not as a default.

## UBSan

`-fsanitize=undefined` builds and runs Ada; only the middle-end checks
apply (signed integer overflow is reported, e.g. `X + 1` with checks
suppressed; division by zero is not, GNAT gets SIGFPE). The whole
suite (983 run cases) built with `-fsanitize=undefined` (through
`RUN_EXTRA_SWITCHES="-fsanitize=undefined -largs -fsanitize=undefined
-Wl,-rpath,.../lib64 -margs" --mem=none`; a report would have changed
the output) passes: no report. Usable but of little value here: Ada's own
checks cover what UBSan checks in Ada code, and in the -gnatp variants
only signed overflow would be caught. Not added as a mode.

## Not verified

* A CHECK failure of ASan inside `__asan_handle_no_return` (sigaltstack
  interceptor) in opt_pin_tasks_abort#1 and a hang of
  opt_rt_overflow_unpin#2 (`--asan-all`) were each seen once, before the
  runner stopped passing its functions through the environment (it moved
  the stacks) and before `-shared-libgcc`; not reproduced since (400+
  standalone runs each, 6 full suite runs). Sanitizer CHECK failures are
  reported as failures by the runner.
* The `MEMCHECK: both` directives are chosen by subject (default
  initialization), not because valgrind found something there; no case
  in the suite currently depends on valgrind for its verdict.
* No 10^5-10^6-deep recursion exists in the suite; the deepest are the
  stack-overflow tests (recursion until Storage_Error, which work) and
  opt_corpus2_d21_deep (3000 levels).
* A fully instrumented run time was assessed (gnatmake -a), not built.
* TSan: the segfault of tools/review7/b/t10s with the whole run-time
  closure instrumented and the timeout of rav were not investigated.
* Timings: one run per configuration on a shared machine (load 10-35);
  differences under ~15% are within the noise.
