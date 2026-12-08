#!/usr/bin/env python3
"""Fuzz driver for optional objects.  See README ("Profiles", "Oracle").

run.py --from N --to M [--jobs 5] [--out OUT] [--profile full|quick]
       [--rotation a2,ga,...] [--valgrind-every K] [--keep-all] ...

For each seed: generate (gen.py, in process), build the reference (check on,
-O0, ASan: a0) while removing the statements rejected by design, build the
other variants of the profile, run everything with timeouts, compare, and
append one JSON line per seed to OUT/results.jsonl (with per-phase times).
Failing cases are kept in OUT/keep/<seed>/.  Restarting with the same --out
skips the seeds already present in results.jsonl.
"""
import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
from concurrent.futures import ProcessPoolExecutor, as_completed
from concurrent.futures.process import BrokenProcessPool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen as GEN  # noqa: E402  (generation in process: deterministic per seed)

WORK = os.environ.get('FUZZ_WORK', '/var/tmp/gnat-optional/fuzz')
#  (FUZZ_BIN: another compiler, e.g. a frozen copy of the install tree for
#  timing comparisons; default the real install)
BIN = os.environ.get('FUZZ_BIN', os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'gcc', 'install', 'bin'))
ENV = dict(os.environ)
ENV['PATH'] = BIN + ':' + ENV.get('PATH', '')
ENV['ASAN_OPTIONS'] = 'detect_leaks=0:allocator_may_return_null=1'
ENV['LC_ALL'] = 'C'
ENV['TMPDIR'] = os.path.join(WORK, 'tmp')   # /tmp is a small shared tmpfs
os.makedirs(ENV['TMPDIR'], exist_ok=True)

BUILD_TIMEOUT = 600      # one compiler/binder/linker step
RUN_TIMEOUT = 20         # one run of a program
VALGRIND_TIMEOUT = 300

# designed compile-time rejections: the statement is removed and the
# program rebuilt; each is counted
REJECT_CLASSES = [
    #  (discriminant-dependent component with optional parts, RM 3.7.2(4)
    #  hazard: before the general verifier message)
    ('discr', 'component depending on a discriminant of a mutable object, '
              'with optional parts'),
    ('discr', 'could change the discriminant while the reference to the '
              'component'),
    ('discr', 'possible fix: copy the component into a constant'),
    ('verifier', 'interference cannot be checked'),
    #  (continuation lines of the verifier error)
    ('verifier', 'may release or replace the object while the reference'),
    ('verifier', 'possible fix: copy the value into a constant'),
    ('verifier', 'the reference is shared by two constructs'),
    #  (review 11: a discriminant that may change in place, reason 10)
    ('verifier', 'may change a discriminant on which the component depends'),
    ('verifier', 'possible fix: evaluate the call into a constant'),
    ('overlap', 'is \\(part of\\) the protected object of the call'),
    ('overlap', 'is part of an optional object that is'),
    ('overlap', 'the call could release it while the formal exists'),
    ('overlap', 'actual for ".*" is part of an optional object'),
    ('discr', 'depending on a discriminant of a mutable object'),
    ('discr', 'the call could change the discriminant while the formal'),
    ('discr', 'declare the object with a discriminant constraint'),
    ('std_iter', 'iterable name cannot be a discriminant-dependent'),
    ('std_order', 'may be affected by call in other actual'),
    ('rename_access', 'cannot be renamed'),
]
ERR_RE = re.compile(r'^fz_\d+\.adb:(\d+):(\d+): error: (.*)$')

VARIANTS = {
    # name: (compiler flags, link flags).  -g1 (line tables only) for the
    # -O2 builds: -g does not change the generated code, and at -O2 the
    # variable tracking of -g costs 15-30% of the compile time; ASan
    # reports keep their file:line frames with -g1.
    'c0': (['-gnatX0', '-g', '-O0'], []),
    'c2': (['-gnatX0', '-g1', '-O2'], []),
    'a0': (['-gnatX0', '-g', '-O0', '-fsanitize=address'], ['-fsanitize=address']),
    'a2': (['-gnatX0', '-g1', '-O2', '-fsanitize=address'], ['-fsanitize=address']),
    's0': (['-gnatX0', '-g', '-O0', '-gnatec=../suppress.adc'], []),
    'p0': (['-gnatX0', '-g', '-O0', '-gnatp'], []),
    # contracts and assertions, all validity checks, inlining across units
    'ga': (['-gnatX0', '-g', '-O0', '-gnata', '-fsanitize=address'],
           ['-fsanitize=address']),
    'va': (['-gnatX0', '-g', '-O0', '-gnatVa', '-fsanitize=address'],
           ['-fsanitize=address']),
    'na': (['-gnatX0', '-g1', '-O2', '-gnatn', '-fsanitize=address'],
           ['-fsanitize=address']),
}
CHECK_ON = ('c0', 'c2', 'a0', 'a2', 'ga', 'va', 'na')
ASAN = ('a0', 'a2', 'ga', 'va', 'na')
ORDER = ('c0', 'c2', 'a0', 'a2', 'ga', 'va', 'na', 's0', 'p0')

PROFILES = {
    # rotation: one entry per seed, indexed by (seed // 2) % len (seed // 2
    # so that nuke (odd) and no-nuke (even) seeds both get every entry);
    # nonuke: variants built for every program without nuke helpers;
    # valgrind_every: c0 + valgrind for every K-th seed (0: none) besides
    # the failing seeds
    'full': {'rotation': ['ga', 'va', 'ga', 'va', 'a2', 'ga', 'va', 'na'],
             'nonuke': ['s0', 'p0'], 'valgrind_every': 5},
    'quick': {'rotation': [], 'nonuke': ['p0'], 'valgrind_every': 0},
}


class Watchdog(Exception):
    pass


DEADLINE = [None]        # per-program wall-clock deadline (time.monotonic)
CURRENT = [None]         # the running child (its process group is killed)


def _killpg(p):
    try:
        os.killpg(p.pid, signal.SIGKILL)
    except (ProcessLookupError, PermissionError):
        pass


def sh(cmd, cwd, timeout, env=ENV):
    """Run cmd in its own session (process group); on timeout kill the whole
    group.  Returns (rc, stdout, stderr, seconds); rc 'TIMEOUT' on timeout.
    Raises Watchdog when the per-program deadline is reached."""
    t0 = time.monotonic()
    eff, wd = timeout, False
    if DEADLINE[0] is not None:
        left = DEADLINE[0] - t0
        if left <= 0:
            raise Watchdog()
        if left < timeout:
            eff, wd = left, True
    try:
        p = subprocess.Popen(cmd, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                             start_new_session=True)
    except OSError as e:          # e.g. the compiler is being reinstalled
        return 'EXEC', '', 'cannot execute %s: %s' % (cmd[0], e), 0.0
    CURRENT[0] = p
    try:
        out, err = p.communicate(timeout=eff)
        rc = p.returncode
    except subprocess.TimeoutExpired:
        _killpg(p)
        try:
            out, err = p.communicate(timeout=10)
        except subprocess.TimeoutExpired:
            #  a descendant left the group and holds the pipes
            for f in (p.stdout, p.stderr):
                try:
                    f.close()
                except OSError:
                    pass
            p.wait()
            out, err = b'', b''
        rc = 'TIMEOUT'
    except BaseException:
        _killpg(p)
        p.wait()
        raise
    finally:
        CURRENT[0] = None
    #  (the group may still hold background descendants: kill them too)
    _killpg(p)
    if rc == 'TIMEOUT' and wd:
        raise Watchdog()
    return rc, (out or b'').decode('latin-1'), (err or b'').decode('latin-1'), \
        time.monotonic() - t0


def is_comment(l):
    """A comment line, e.g. the "--R" lines (at column 0) left by the reject
    loop in place of a statement removed after a verifier rejection: not a
    line of the nesting structure (seed 7210424: such lines between an "if"
    and its elsif part with a declare expression hid stock_elsif_declare_expr
    from the forward scan)."""
    return l.lstrip().startswith('--')


def known_stock_crash(txt, src_lines):
    """Compiler crashes of stock GNAT 16.1 reproduced without optional
    objects by controls (repro/*pristine_also*, review8/fuzz/repro):
    a declare expression with a controlled constant in an elsif condition
    (Storage_Error, reported at the "if"), in a case expression under ASan
    (gimplify.cc:3097), in a component of an aggregate (trans.cc:8764); an
    aggregate with a box for an access component in an alternative of a
    case expression with -gnatX0 (trans.cc:8764)."""
    m = re.search(r'Error detected (?:at|around) fz_\d+\.adb:(\d+)', txt)
    if not m or int(m.group(1)) > len(src_lines):
        return None
    n = int(m.group(1)) - 1
    line = src_lines[n]
    if 'trans.cc:8764' in txt and 'case' in line and '=> <>' in line:
        return 'stock_trans_8764_case_expr_box_aggregate'
    #  (the same, reported at a wrong line)
    if 'trans.cc:8764' in txt and '(declare' not in line and any(
            re.search(r'\(case .* => <>', l) for l in src_lines):
        return 'stock_trans_8764_case_expr_box_aggregate'
    if 'Storage_Error' in txt and re.match(r'\s*if\b', line):
        #  an elsif part of this if statement, or of an enclosing one, with
        #  a declare expression
        ind = len(line) - len(line.lstrip())
        for l in src_lines[n + 1:n + 60]:
            if is_comment(l):
                continue
            i = len(l) - len(l.lstrip())
            if i < ind - 12:
                break
            if i <= ind and l.lstrip().startswith('elsif') and '(declare' in l:
                return 'stock_elsif_declare_expr'
    if 'Storage_Error' in txt:
        #  or reported at a statement of an elsif part with a declare
        #  expression (seed 600496, -gnatp, at a procedure call: the crash
        #  disappears when that declare expression is replaced by its
        #  expression)
        cur = len(line) - len(line.lstrip())
        for l in reversed(src_lines[max(0, n - 60):n]):
            i = len(l) - len(l.lstrip())
            if not l.strip() or is_comment(l) or i >= cur:
                continue
            cur = i
            w = l.lstrip()
            if w.startswith('elsif') and '(declare' in l:
                return 'stock_elsif_declare_expr'
            if w.startswith(('procedure', 'function', 'package', 'task')):
                break
        #  or at a statement of the if statement (or of an enclosing one)
        #  that has such an elsif part after it (seeds 1006122, 1013358)
        cur = len(line) - len(line.lstrip())
        for l in src_lines[n + 1:n + 120]:
            i = len(l) - len(l.lstrip())
            if not l.strip() or is_comment(l) or i >= cur:
                continue
            w = l.lstrip()
            if w.startswith('elsif') and '(declare' in l:
                return 'stock_elsif_declare_expr'
            if w.startswith(('elsif', 'else', 'end if')):
                cur = i + 1
                continue
            cur = i
            if w.startswith(('procedure', 'function', 'package', 'task')) \
                    or re.match(r'end \w', w) \
                    and not w.startswith(('end if', 'end loop', 'end case')):
                break
    if '(declare' not in line:
        return None
    if 'gimplify.cc:3097' in txt:
        return 'stock_gimplify_switch_declare_expr'
    if 'trans.cc:8764' in txt:
        return 'stock_trans_8764_declare_expr'
    if 'Storage_Error' in txt and 'elsif' in line:
        return 'stock_elsif_declare_expr'
    return None


def is_crash(txt):
    return 'GNAT BUG DETECTED' in txt or 'internal compiler error' in txt


#  A failed step that is not about the program: the toolchain is being
#  reinstalled (atomic moves of gcc/install), or the disk is full.  Retried.
GLITCH_RE = re.compile(
    r'cannot execute|installation problem|No such file or directory|'
    r'error while loading shared libraries|file truncated|file format not '
    r'recognized|Exec format error|not found|No space left on device|'
    r'Killed signal terminated program')


def glitch(rc, txt):
    return rc != 0 and rc != 'TIMEOUT' and not is_crash(txt) \
        and bool(GLITCH_RE.search(txt)) \
        and not re.search(r'^fz_\d+(_lib)?\.ad[bs]:\d+:\d+:', txt, re.M)


def step(cmd, d):
    """One compile/bind/link step, retried on toolchain glitches."""
    for attempt in range(4):
        rc, out, err, dt = sh(cmd, d, BUILD_TIMEOUT)
        txt = out + err
        if not glitch(rc, txt):
            break
        time.sleep(20 if 'No space left' not in txt else 30)
    return rc, txt


def flags(var):
    return VARIANTS[var]


def compile_main(wd, seed, var):
    """Compile the main unit of variant var (sources copied into wd/var).
    Returns (rc, text)."""
    d = os.path.join(wd, var)
    os.makedirs(d, exist_ok=True)
    for u in ['fz_%d.adb' % seed] + META_UNITS[0]:
        shutil.copy(os.path.join(wd, u), os.path.join(d, u))
    fl, lk = flags(var)
    return step(['gcc', '-c'] + fl + ['fz_%d.adb' % seed], d)


def build(wd, seed, var, main_done=False):
    """Build variant var in wd/var, as gnatmake -f would (the same commands:
    gcc -c of each unit, gnatbind -x, gnatlink with the compiler flags), but
    without recompiling the main unit when main_done (the reference build of
    the reject loop).  Returns (ok, rc, text, seconds)."""
    t0 = time.monotonic()
    d = os.path.join(wd, var)
    fl, lk = flags(var)
    exe = 'fz_%d' % seed
    txt = ''
    rc = 0
    if not main_done:
        rc, txt = compile_main(wd, seed, var)
    if os.path.exists(os.path.join(d, exe)):
        os.remove(os.path.join(d, exe))
    if rc == 0:
        bodies = [u for u in META_UNITS[0] if u.endswith('.adb')]
        specs = [u for u in META_UNITS[0] if u.endswith('.ads')
                 and u[:-1] + 'b' not in META_UNITS[0]]
        cmds = [['gcc', '-c'] + fl + [u] for u in bodies + specs]
        cmds.append(['gnatbind', '-x', exe + '.ali'])
        cmds.append(['gnatlink', exe + '.ali'] +
                    [f for f in fl if not f.startswith('-gnat')] +
                    ['-o', exe] + lk)
        for c in cmds:
            rc, t = step(c, d)
            txt += t
            if rc != 0:
                break
    ok = rc == 0 and os.path.exists(os.path.join(d, exe))
    return ok, rc, txt, time.monotonic() - t0


META_UNITS = [[]]


def run_exe(wd, seed, var, valgrind=False):
    d = os.path.join(wd, var)
    exe = './fz_%d' % seed
    if valgrind:
        cmd = ['/usr/bin/valgrind', '-q', '--error-exitcode=99',
               '--leak-check=no', exe]
        return sh(cmd, d, VALGRIND_TIMEOUT)
    return sh([exe], d, RUN_TIMEOUT)


def parse_errors(text):
    errs = []
    for l in text.splitlines():
        m = ERR_RE.match(l)
        if m:
            errs.append((int(m.group(1)), int(m.group(2)), m.group(3)))
    return errs


def classify_err(msg):
    for cls, pat in REJECT_CLASSES:
        if re.search(pat, msg):
            return cls
    return None


def remove_spans(src_lines, spans, lines_to_kill):
    """Replace the innermost removable statement containing each line."""
    killed = []
    for ln in lines_to_kill:
        best = None
        for (a, b) in spans:
            if a <= ln <= b and (best is None or b - a < best[1] - best[0]):
                best = (a, b)
        if best is None:
            return None
        killed.append(best)
    for (a, b) in killed:
        first = src_lines[a - 1]
        indent = first[:len(first) - len(first.lstrip())]
        if src_lines[a - 1].lstrip().startswith('null; --REMOVED'):
            continue
        src_lines[a - 1] = indent + 'null; --REMOVED'
        for i in range(a, b):
            src_lines[i] = '--R ' + src_lines[i]
    return src_lines


CTL_RE = re.compile(r'^(\s*(?:end )?ctl)( \d+)+', re.M)


def norm_ctl(out):
    """The counts of Adjust and Finalize calls (ctl lines) depend on the
    temporaries that the compiler makes, which differ with the interference
    check on and suppressed (the capture of the source of an assignment, see
    Optional_Objects.Capture_Assignment_Source): they are not compared
    between such builds. Nor is the line of the Program_Error raised for
    an exception propagated by Adjust or Finalize (the line of the type in
    a wrapper subprogram when the assignment is done there, of the
    statement otherwise)."""
    out = re.sub(r'fz_\d+\.adb:\d+ (finalize/adjust raised exception)',
                 r'\1', out)
    return CTL_RE.sub(r'\1 N', out)


def norm_fault_phases(out):
    """With fault injection (Pay.Adj_Fault, Pay.Fin_Fault: the N-th call
    of the user-defined Adjust or Finalize raises), which call raises, and
    so whether the statement being executed completes its assignment before
    the Program_Error "finalize/adjust raised exception", depends on the
    number of temporaries that are adjusted and finalized, which differs
    with the interference check on and suppressed (s0, p0). RM 7.6(21/3)
    permits the omission of the Adjust and Finalize of temporaries, so both
    behaviours are legal (seed 570730: the component holds the old value in
    a0 and the new one in p0). The phases in which such an exception is
    reported are therefore not compared between these builds: each phase
    starts from a fresh state (Reset_All) and ends with the dump that
    begins with a "phase N" line, so the other phases are compared."""
    if 'finalize/adjust raised exception' not in out:
        return out
    res, chunk, in_dump = [], [], False
    for line in out.split('\n'):
        if in_dump and not line.startswith('  '):
            res.append('<fault phase>' if any(
                'finalize/adjust raised exception' in l for l in chunk)
                else '\n'.join(chunk))
            chunk, in_dump = [], False
        chunk.append(line)
        if re.match(r'phase \d+', line):
            in_dump = True
    res.append('<fault phase>' if any(
        'finalize/adjust raised exception' in l for l in chunk)
        else '\n'.join(chunk))
    return '\n'.join(res)


EQ_CTL_RE = re.compile(r'^(\s*ctl \d+ \d+) \d+$', re.M)
OPTIMIZED = ('c2', 'a2', 'na')


def norm_eq_count(out):
    """Stock GNAT 16.1 marks the composite equality function of a record
    type (built when a component has a user-defined "=", exp_ch3.adb
    Build_Untagged_Record_Equality / Build_Variant_Record_Equality) Is_Pure,
    i.e. GCC "pure", although it calls the user-defined "=" (Eq_Count
    increment): at -O1 and above a call whose result is unused is deleted
    and reads of Eq_Count after a call are folded (seed 100390; controls
    repro/stock_composite_eq_pure_drops_user_eq_pristine_also.adb and
    composite_eq_pure_drops_user_eq.adb). The Eq_Count field of the ctl
    lines is not compared with the optimized builds until that is fixed."""
    return EQ_CTL_RE.sub(r'\1 N', out)


def drop_phases(out, pred):
    """out with the phases (each ends with the dump that begins with a
    "phase N" line and its indented continuation lines) for which pred
    holds (on the list of the lines of the phase) replaced by a marker."""
    res, chunk, in_dump = [], [], False
    for line in out.split('\n'):
        if in_dump and not line.startswith('  '):
            res.append('<phase>' if pred(chunk) else '\n'.join(chunk))
            chunk, in_dump = [], False
        chunk.append(line)
        if re.match(r'phase \d+', line):
            in_dump = True
    res.append('<phase>' if pred(chunk) else '\n'.join(chunk))
    return res


def va_order_artifact(ref, out):
    """Nuke programs: the validity checks of -gnatVa capture the operands
    of expressions, which fixes an order of evaluation that the RM leaves
    arbitrary (the target name and the expression of an assignment, RM
    5.2(7); the operands of an operator, RM 4.5(14) and 4.5.1; the actuals
    of a call, RM 6.4(10)). When a call in the statement releases or
    replaces an optional object, one order takes the pin of the reference
    first (Program_Error "optional object is in use" when the call releases
    the block), the other runs the call first (then a Constraint_Error of a
    null check, or another value): both are legal executions (seed 560189:
    GN.Left.L.K := (GN.Left.L.K + (if NukeB (5) then ... )) mod 1000).
    True if ref and out differ only in phases where one of them reports
    the interference check."""
    def pred(chunk):
        return any('optional object is in use' in l for l in chunk)
    a, b = drop_phases(ref, pred), drop_phases(out, pred)
    if len(a) != len(b):
        return False
    return all(x == y or '<phase>' in (x, y) for x, y in zip(a, b))


def same_before_fault(a, b):
    """True if a and b have the same phases before the first phase in
    which either reports a "finalize/adjust raised exception". After a
    fault injected in Adjust or Finalize has fired at another call in the
    -gnatp build (other temporaries, RM 7.6(21/3)), the executions diverge,
    and the -gnatp one may reach a check that the reference never reached
    (an unguarded name through a null optional): with the checks
    suppressed that execution is erroneous (RM 11.5(26)) and may crash
    (seed 2010154: Storage_Error in the next statement)."""
    pa = drop_phases(a, lambda c: False)
    pb = drop_phases(b, lambda c: False)
    k = None
    for ph in (pa, pb):
        for i, x in enumerate(ph):
            if 'finalize/adjust raised exception' in x:
                k = i if k is None else min(k, i)
                break
    return k is not None and pa[:k] == pb[:k]


SC_DECLX_RE = re.compile(
    r'^\s*(if|elsif|exit when|while)\b.*\b(and then|or else)\b.*\(declare ',
    re.M)


def stock_short_circuit_declx_p0(out, ref, src):
    """True if the -gnatp output out is the reference ref up to a line where
    out stops with an unhandled Storage_Error, and the program has the
    condition of an if, elsif, exit or while statement whose right operand
    of a short-circuit form has a declare expression. Stock GNAT 16.1
    finalizes the constant of such a declare expression (its master node,
    declared and initialized in the actions of the right operand) after
    the statement even when the right operand was not evaluated, on the
    garbage of the uninitialized node (seed 7203108: exit when A0 /= null
    and then (A0.T /= null) and then ((declare C14 : constant OLeaf :=
    A0.T.Left.Right.L; begin Leaf_K (C14)) in 2 .. 4) with A0.T null;
    control repro/stock_short_circuit_declx_finalize_pristine_also.adb,
    which crashes with and without -gnatp). With the interference check on
    the condition is evaluated in a block made by Optional_Objects whose
    master node is initialized before it, so only p0 (and s0) show it."""
    if not SC_DECLX_RE.search(src):
        return False
    a = out.rstrip('\n').split('\n')
    r = ref.split('\n')
    if not a or 'STORAGE_ERROR' not in a[-1]:
        return False
    return a[:-1] == r[:len(a) - 1]


def same_lines_per_phase(a, b):
    """True if a and b have the same lines in each phase, in some order.
    The actuals of a call, and the operands of an operator (a function
    call, RM 6.6), are evaluated in an arbitrary order (RM 6.4(10)), and so
    are the target and the expression of an assignment (RM 5.2(7)): when
    two of them call subprograms that print a trace (Tr), the order of the
    traces may differ between builds that make different temporaries
    (seed 600658: if F1 (LN) < F1 (G.T.Left) then, with -gnatp the second
    call first). Both orders are legal executions."""
    pa = drop_phases(a, lambda c: False)
    pb = drop_phases(b, lambda c: False)
    return len(pa) == len(pb) and all(
        sorted(x.split('\n')) == sorted(y.split('\n'))
        for x, y in zip(pa, pb))


CHECK_MSG_RE = re.compile(
    r'^(CE [^:]*: fz_\d+\.adb:\d+) (access|discriminant|index|range|length)'
    r' check failed$', re.M)


def same_but_check_name(a, b):
    """True if a and b differ only in the name of the check of some
    Constraint_Error lines that name the same source line (CE <where>:
    fz_N.adb:L <kind> check failed). An unguarded statement that fails two
    checks, one in its target and one in its source (seed 3001846:
    GR.Ov := (Leaf'(LH.Items (2)) with delta K => ...), GR of another
    variant and LH.Items (2) null): the target name and the expression of
    an assignment are evaluated in an arbitrary order (RM 5.2(7)), and so
    are the parts of a name and of an aggregate (RM 4.1.1(5), 4.3.1(19)),
    so either check may fail first. Both executions raise Constraint_Error
    in the same statement; the message of a language-defined check is
    implementation defined (RM 11.4.1(10.1/4)). The interference check
    makes the discriminant check of a variant component where the
    component is used (after the source, see Inline_Discriminant_Check),
    with the check suppressed (s0) or -gnatp (p0) it is made before."""
    if a == b:
        return False
    return CHECK_MSG_RE.sub(r'\1 <check>', a) == \
        CHECK_MSG_RE.sub(r'\1 <check>', b)


def double_finalize_after_fault(out):
    """True if every DOUBLE FINALIZE line of out follows, in the same phase
    (since the last "phase N" dump), a "finalize/adjust raised exception"
    message: stock GNAT 16.1 leaves the target of an assignment whose old
    value's Finalize raised (fault injection) in the finalized state, and
    finalizes it again at the end of its scope (seed 550316; control
    repro/stock_double_finalize_after_fault_pristine_also.adb). Or if it
    is immediately followed by that message: the scope of the target is a
    block left by the exception, finalized before the handler that reports
    it (review 11, seed 5401498; control
    repro/stock_double_finalize_after_fault_block_pristine_also.adb)."""
    seen = False
    found = False
    lines = out.split('\n')
    for i, line in enumerate(lines):
        if re.match(r'phase \d+', line):
            seen = False
        elif 'finalize/adjust raised exception' in line:
            seen = True
        elif 'DOUBLE FINALIZE' in line:
            nxt = lines[i + 1] if i + 1 < len(lines) else ''
            if not seen and 'finalize/adjust raised exception' not in nxt:
                return False
            found = True
    return found


def anomalies(out):
    a = []
    for pat, name in (('DOUBLE FINALIZE', 'double_finalize'),
                      ('FINALIZE of garbage', 'finalize_garbage'),
                      ('ADJUST of garbage', 'adjust_garbage'),
                      ('STORAGE_ERROR', 'storage_error'),
                      ('erroneous memory access', 'storage_error'),
                      ('GNAT BUG', 'bug')):
        if pat in out:
            a.append(name)
    return sorted(set(a))


def mismatch_name(u, v):
    a, b = sorted((u, v), key=ORDER.index)
    return 'mismatch_%s_%s' % (a, b)


def plan(seed, nuke, args):
    """The variants built for this seed besides the reference (a0)."""
    vs = []
    rot = args.rotation_list
    if rot and not args.o0_only:
        vs.append(rot[(seed // 2) % len(rot)])
    elif rot:
        #  (--o0-only: only the -O0 rotation entries)
        r0 = [v for v in rot if '-O0' in VARIANTS[v][0]]
        if r0:
            vs.append(r0[(seed // 2) % len(r0)])
    if not nuke:
        vs += args.nonuke_list
    if args.valgrind_every and seed % args.valgrind_every == 0:
        vs.append('c0')
    out = []
    for v in vs:
        if v != 'a0' and v not in out:
            out.append(v)
    return out


class Timer:
    def __init__(self):
        self.tm = {}

    def add(self, k, dt):
        self.tm[k] = round(self.tm.get(k, 0.0) + dt, 3)


def one(seed, args):
    t_start = time.time()
    m0, b0 = time.monotonic(), _boottime()
    DEADLINE[0] = m0 + args.watchdog if args.watchdog else None
    res = {'seed': seed, 'fail': [], 'notes': [], 'profile': args.profile}
    wd = os.path.join(args.out, 'work', str(seed))
    T = Timer()
    try:
        _one(seed, args, res, wd, T)
    except Watchdog:
        res['status'] = 'FAIL'
        res['fail'].append('watchdog')
        res['notes'].append('watchdog %ds after phases %s' % (
            args.watchdog, sorted(T.tm)))
        try:
            keep(wd, args, seed, res, None, None)
        except Exception:
            pass
    finally:
        DEADLINE[0] = None
    if not args.keep_all:
        shutil.rmtree(wd, ignore_errors=True)
    res['tm'] = T.tm
    res['t_start'] = round(t_start, 1)
    res['wall'] = round(time.monotonic() - m0, 2)
    susp = (_boottime() - b0) - (time.monotonic() - m0)
    if susp > 5:      # the host was suspended while this program ran
        res['suspended_s'] = round(susp, 1)
    res['jobs'] = args.jobs
    if res['status'] == 'FAIL':
        #  (rewrite res.json with the final fields)
        k = os.path.join(args.out, 'keep', str(seed))
        if os.path.isdir(k):
            json.dump(res, open(os.path.join(k, 'res.json'), 'w'), indent=1)
    return res


def _boottime():
    try:
        return time.clock_gettime(time.CLOCK_BOOTTIME)
    except (AttributeError, OSError):
        return time.monotonic()


def _one(seed, args, res, wd, T):
    shutil.rmtree(wd, ignore_errors=True)
    os.makedirs(wd)
    # ---- generate
    t = time.monotonic()
    gopts = []
    if args.mode == 'nuke':
        gopts = ['--nuke']
    elif args.mode == 'nonuke':
        gopts = ['--no-nuke']
    if args.allow_known:
        gopts.append('--allow-known')
    sys.argv = ['gen.py', str(seed), wd] + gopts
    GEN.main()
    meta = json.load(open(os.path.join(wd, 'fz_%d.json' % seed)))
    META_UNITS[0] = list(meta.get('units', []))
    res['nuke'] = meta['nuke']
    res['features'] = meta['features']
    res['lines'] = meta['lines']
    src = os.path.join(wd, 'fz_%d.adb' % seed)
    with open(os.path.join(wd, 'suppress.adc'), 'w') as f:
        f.write('pragma Suppress (Interference_Check);\n')
    T.add('gen', time.monotonic() - t)
    planned = plan(seed, meta['nuke'], args)
    res['planned'] = ['a0'] + planned
    rejects = {}
    res['rejects'] = rejects
    # ---- reference: compile the main unit with the a0 flags, removing the
    # statements rejected by design (the designed rejections come from the
    # front end, which does not depend on -O/-fsanitize); the last, successful
    # compile is the a0 build's
    ref = 'a0'
    a0_fail_txt = None
    rebuilds = 0
    for it in range(8):
        t = time.monotonic()
        rc, txt = compile_main(wd, seed, 'a0')
        #  (the successful compile is part of the a0 build; the failed ones
        #  are the cost of the reject loop)
        T.add('build_a0' if rc == 0 else 'reject_loop', time.monotonic() - t)
        if rc == 0:
            break
        if 'No space left on device' in txt:
            res['status'] = 'enospc'
            return
        if is_crash(txt) or rc == 'TIMEOUT' or not parse_errors(txt):
            #  a crash (or other failure) of the ASan compile: is it also a
            #  crash of the plain check-on compile (c0)?  If not, c0 is the
            #  reference and the a0 failure is classified as a variant's
            t = time.monotonic()
            rc2, txt2 = compile_main(wd, seed, 'c0')
            T.add('build_c0', time.monotonic() - t)
            if rc2 == 0:
                a0_fail_txt = (rc, txt)
                ref = 'c0'
                break
            rc, txt = rc2, txt2
            if parse_errors(txt) and not is_crash(txt):
                pass    # designed rejections seen by c0: handled below
            else:
                _ref_failure(seed, args, res, wd, src, rc, txt)
                return
        errs = parse_errors(txt)
        bad = [e for e in errs if classify_err(e[2]) is None]
        if bad:
            res['status'] = 'compile_error'
            res['compile_error'] = bad[0][2][:200]
            if args.keep_cerr:
                keep(wd, args, seed, res, txt)
            return
        lines = open(src).read().split('\n')
        for e in errs:
            c = classify_err(e[2])
            rejects[c] = rejects.get(c, 0) + 1
            if 'cannot be checked' in e[2]:
                res.setdefault('reject_lines', []).append(
                    lines[e[0] - 1].strip()[:200])
        new = remove_spans(lines, meta['spans'], sorted(set(e[0] for e in errs)))
        if new is None:
            res['status'] = 'reject_unremovable'
            return
        open(src, 'w').write('\n'.join(new))
        rebuilds += 1
    else:
        res['status'] = 'reject_loop'
        return
    res['rebuilds'] = rebuilds
    t = time.monotonic()
    ok, rc, txt, dt = build(wd, seed, ref, main_done=True)
    T.add('build_' + ref, time.monotonic() - t)
    if not ok and ref == 'a0':
        #  (binding or linking of a0 failed: c0 is the reference)
        a0_fail_txt = (rc, txt)
        ref = 'c0'
        t = time.monotonic()
        ok, rc, txt, dt = build(wd, seed, 'c0')
        T.add('build_c0', time.monotonic() - t)
    if not ok:
        _ref_failure(seed, args, res, wd, src, rc, txt)
        return
    res['status'] = 'built'
    res['ref'] = ref
    res['built'] = [ref]
    res['build_fail'] = []
    if a0_fail_txt:
        _variant_failure(res, 'a0', a0_fail_txt[1], src)
    # ---- other builds
    todo = [v for v in planned if v != ref]
    for v in todo:
        _build_variant(wd, seed, v, res, src, T)
    # ---- runs (reference first)
    outs = {}
    ran = set()
    srcs = open(src).read()

    def do_run(v):
        ran.add(v)
        t = time.monotonic()
        rc, out, err, dt = run_exe(wd, seed, v)
        T.add('run_' + v, time.monotonic() - t)
        outs[v] = (rc, out, err)
        if v in ASAN and 'ERROR: AddressSanitizer' in err:
            m = re.search(r'ERROR: AddressSanitizer: (\S+)', err)
            kind = m.group(1) if m else '?'
            frames = re.findall(r'#[0-3] 0x[0-9a-f]+ in (\S+)', err)
            #  A constant of a declare expression finalized by the enclosing
            #  scope after the storage of the declare expression has ended:
            #  stock GNAT 16.1 (review8/fuzz/repro/
            #  asan_declare_expr_const_in_aggregate_pristine_also.adb), with
            #  a controlled type as well as with an optional type: recorded,
            #  and the build is left out of the comparisons
            #  (review 11: the source line of the first frame of the
            #  program must have the declare expression; before, any
            #  declare expression of the program was enough, which hid seeds
            #  4009560 and 4017660, temporaries made by the expansion of the
            #  interference check in the actions of an expression, now
            #  finalized at the end of the actions)
            fl = re.findall(r'#(\d+) 0x[0-9a-f]+ in \S+ \S*/(fz_\d+\.adb):(\d+)',
                            err)
            dl = None
            if fl:
                sl = srcs.split('\n')
                ln = int(fl[0][2]) - 1
                dl = sl[ln] if 0 <= ln < len(sl) else None
            if kind == 'stack-use-after-scope' and any(
                    re.search(r'NIF(\.\d+)?$|NIFD', f) for f in frames) and \
                    dl is not None and '(declare' in dl:
                res.setdefault('known', []).append('stock_declx_finalize_' + v)
                del outs[v]
                return
            #  The same defect for the temporary of an aggregate in the
            #  actions of an if expression (finalized by the deep finalize
            #  procedure of its type, called from the enclosing scope, at a
            #  line with an if expression and a qualified aggregate): stock
            #  (repro/stock_if_expr_aggregate_finalize_pristine_also.adb,
            #  seed 1008719)
            #  (the deep finalize procedures of the enclosing types may be
            #  called in a chain, Holder -> VRec, before the frame of the
            #  source line: seeds 3003775 and 4011261, repro/stock_if_expr_
            #  aggregate_finalize_nested_pristine_also.adb; at -O2 their
            #  names carry .constprop/.isra suffixes)
            lm = None
            fl = re.findall(r'#(\d+) 0x[0-9a-f]+ in (\S+)(?: (\S*))?', err)
            for k, (num, fn, loc) in enumerate(fl[:8]):
                if num != str(k):
                    break
                m = re.search(r'fz_\d+\.adb:(\d+)', loc or '')
                if m:
                    if k >= 1 and all(
                            re.search(r'(DF|FD)(\.\d+)?(\.(constprop|isra)'
                                      r'\.\d+)*$', f[1]) for f in fl[:k]):
                        lm = m
                    break
            if kind == 'stack-use-after-scope' and lm:
                sl = srcs.split('\n')
                ln = int(lm.group(1)) - 1
                if 0 <= ln < len(sl) and '(if ' in sl[ln] and "'(" in sl[ln]:
                    res.setdefault('known', []).append(
                        'stock_aggr_finalize_' + v)
                    del outs[v]
                    return
            res['fail'].append('asan_' + v + ':' + kind)
        rt_check = v in ASAN and 'AddressSanitizer: CHECK failed' in err \
            and 'ERROR: AddressSanitizer' not in err
        if rt_check:
            #  (an internal check of the ASan run time: sigaltstack when a
            #  task thread ends, seen in task programs under load; recorded)
            res['notes'].append('asan_rt_check_' + v)
        if rc == 'TIMEOUT':
            res['fail'].append('timeout_' + v)
        elif isinstance(rc, int) and rc != 0 and v not in ('p0',):
            #  (a non-zero exit status is a failure; named apart when it
            #  comes with that ASan run-time check)
            res['fail'].append('asan_rt_check_' + v if rt_check
                               else 'rc%s_%s' % (rc, v))
        if v != 'p0':
            for an in anomalies(out):
                if an == 'double_finalize' and double_finalize_after_fault(out):
                    res['notes'].append('known_stock_double_finalize_after_fault_' + v)
                else:
                    res['fail'].append(an + '_' + v)

    do_run(ref)
    if ref not in outs and ref == 'a0':
        #  (the a0 run is left out: c0 is the reference)
        ref = res['ref'] = 'c0'
        if 'c0' not in res['built'] and 'c0' not in res['build_fail']:
            _build_variant(wd, seed, 'c0', res, src, T)
        if 'c0' in res['built']:
            do_run('c0')
    for v in list(res['built']):
        if v not in ran:
            do_run(v)
    refout = outs.get(ref, (None, '', ''))[1]
    res['in_use'] = 'optional object is in use' in refout
    res['in_use_c2'] = 'optional object is in use' in outs.get('c2', (0, '', ''))[1]
    #  (a handler "when others" of the generated program prints "other"
    #  and the name of the exception)
    res['ce'] = ('CE ' in refout) or ('CONSTRAINT_ERROR' in refout)
    #  A Constraint_Error in the reference: the -gnatp build is erroneous
    #  from that check on (RM 11.5(26)), and may not terminate (a loop
    #  whose exit relies on the failed check, seed 1000146)
    if res['ce'] and 'timeout_p0' in res['fail']:
        res['fail'].remove('timeout_p0')
        res['notes'].append('timeout_p0_after_ce')
    res['pe_other'] = bool(re.search(r'PE .*(?<!in use)$', refout, re.M))
    res['unhandled'] = 'UNHANDLED' in refout

    def compare():
        for v in CHECK_ON:
            if v != ref and v in outs and outs[v][1] != refout:
                if v in OPTIMIZED and \
                        norm_eq_count(outs[v][1]) == norm_eq_count(refout):
                    res['notes'].append('known_stock_composite_eq_pure_' + v)
                elif v == 'va' and meta['nuke'] and \
                        va_order_artifact(refout, outs[v][1]):
                    res['notes'].append('va_order_interference')
                elif same_lines_per_phase(refout, outs[v][1]):
                    res['notes'].append('call_order_' + v)
                else:
                    res['fail'].append(mismatch_name(ref, v))
        if not meta['nuke']:
            if res['in_use']:
                res['fail'].append('false_positive_in_use')
            for v in ('s0', 'p0'):
                if v not in outs:
                    continue
                if v == 'p0' and res['ce']:
                    res['notes'].append('p0_skipped_ce')
                    continue
                a, b = norm_ctl(outs[v][1]), norm_ctl(refout)
                if a != b:
                    if norm_fault_phases(a) == norm_fault_phases(b):
                        res['notes'].append('fault_phase_skipped_' + v)
                    elif v == 'p0' and same_before_fault(a, b):
                        res['notes'].append('fault_truncated_p0')
                    elif stock_short_circuit_declx_p0(
                            a, b, open(src).read()):
                        res['notes'].append(
                            'known_stock_short_circuit_declx_' + v)
                    elif same_lines_per_phase(a, b):
                        res['notes'].append('call_order_' + v)
                    elif same_but_check_name(a, b):
                        res['notes'].append('check_order_' + v)
                    else:
                        res['fail'].append(mismatch_name(ref, v))
    if ref in outs:
        compare()
    # programs with tasks: run the reference again, the output must not change
    if 'tasks_protected' in meta['features'] and ref in outs:
        t = time.monotonic()
        for i in range(3):
            rc, out, err, dt = run_exe(wd, seed, ref)
            if out != refout or rc != outs[ref][0]:
                if out == refout and 'AddressSanitizer: CHECK failed' in err:
                    res['fail'].append('asan_rt_check_' + ref)
                else:
                    res['fail'].append('tasks_nondeterministic_' + ref)
                outs[ref + '_rerun'] = (rc, out, err)
                break
        T.add('task_reruns', time.monotonic() - t)
    # ---- valgrind on c0: the sample, the failing seeds, and (--mode nuke)
    # every other program where interference was detected
    if seed % max(args.valgrind_every, 1) == 0 and args.valgrind_every or \
            (meta['nuke'] and res['in_use'] and seed % 2 == 0) or res['fail']:
        if 'c0' not in res['built'] and 'c0' not in res['build_fail']:
            _build_variant(wd, seed, 'c0', res, src, T)
            if 'c0' in res['built']:
                do_run('c0')
                if ref in outs and 'c0' in outs and outs['c0'][1] != refout:
                    res['fail'].append(mismatch_name(ref, 'c0'))
        if 'c0' in res['built']:
            t = time.monotonic()
            rc, out, err, dt = run_exe(wd, seed, 'c0', valgrind=True)
            T.add('valgrind_c0', time.monotonic() - t)
            res['valgrind'] = True
            if rc == 99 or re.search(r'ERROR SUMMARY: [1-9]', err) or \
                    re.search(r'==\d+== (Invalid|Conditional|Use of uninit|Mismatched)', err):
                m = re.search(r'==\d+== (Invalid \w+|Conditional jump|Use of uninitialised value|Invalid free|Mismatched)', err)
                res['fail'].append('valgrind_c0:' + (m.group(1) if m else str(rc)))
                outs['vg'] = (rc, out, err)
            if rc == 'TIMEOUT':
                res['notes'].append('valgrind_timeout')
    if 'c2' in res['built'] and (res.get('in_use_c2') and seed % 2 == 1 or
                                 args.valgrind_every and
                                 seed % (2 * args.valgrind_every) == 1):
        t = time.monotonic()
        rc, out, err, dt = run_exe(wd, seed, 'c2', valgrind=True)
        T.add('valgrind_c2', time.monotonic() - t)
        res['valgrind_c2'] = True
        if rc == 99 or re.search(r'ERROR SUMMARY: [1-9]', err) or \
                re.search(r'==\d+== (Invalid|Conditional|Use of uninit|Mismatched)', err):
            m = re.search(r'==\d+== (Invalid \w+|Conditional jump|Use of uninitialised value|Invalid free|Mismatched)', err)
            res['fail'].append('valgrind_c2:' + (m.group(1) if m else str(rc)))
            outs['vg2'] = (rc, out, err)
    if res['fail']:
        res['status'] = 'FAIL'
        t = time.monotonic()
        keep(wd, args, seed, res, None, outs)
        T.add('keep', time.monotonic() - t)


def _build_variant(wd, seed, v, res, src, T):
    t = time.monotonic()
    ok, rc, txt, dt = build(wd, seed, v)
    T.add('build_' + v, time.monotonic() - t)
    res.setdefault('btime', {})[v] = round(dt, 1)
    if ok:
        res['built'].append(v)
    else:
        _variant_failure(res, v, txt, src)


def _variant_failure(res, v, txt, src):
    res['build_fail'].append(v)
    if 'No space left on device' in txt:
        res['notes'].append('enospc_' + v)
    elif is_crash(txt):
        k = known_stock_crash(txt, open(src).read().split('\n'))
        if k:
            res.setdefault('known', []).append(k + '_' + v)
        else:
            res['fail'].append('compiler_crash_' + v)
    elif 'cannot be checked' in txt or classify_err(txt):
        #  legality must not depend on the switches
        res['fail'].append('legality_differs_' + v)
    else:
        res['fail'].append('build_fail_' + v)
    res.setdefault('build_txt', {})[v] = txt[-1500:]


def _ref_failure(seed, args, res, wd, src, rc, txt):
    """Neither a0 nor c0 can be built (not a designed rejection)."""
    if 'No space left on device' in txt:
        res['status'] = 'enospc'
        return
    if is_crash(txt):
        k = known_stock_crash(txt, open(src).read().split('\n'))
        if k:
            res['status'] = 'known_stock_crash'
            res['known'] = [k]
            return
        m = re.search(r'\| (16\.1\.0.*?)\|', txt)
        res['fail'].append('compiler_crash')
        res['crash_msg'] = (m.group(1).strip() if m else '') + ' :: ' + \
            (re.search(r'Error detected at (\S+)', txt) or
             re.search(r'(x)', 'x')).group(1)
        res['status'] = 'compiler_crash'
        keep(wd, args, seed, res, txt)
        return
    if rc == 'TIMEOUT':
        res['fail'].append('build_timeout')
    else:
        res['fail'].append('build_fail')
    res['status'] = 'build_fail_noerr'
    keep(wd, args, seed, res, txt)


def keep(wd, args, seed, res, txt, outs=None):
    k = os.path.join(args.out, 'keep', str(seed))
    shutil.rmtree(k, ignore_errors=True)
    os.makedirs(k)
    for u in ('fz_%d.adb' % seed, 'fz_%d.json' % seed,
              'fz_%d_lib.ads' % seed, 'fz_%d_lib.adb' % seed):
        if os.path.exists(os.path.join(wd, u)):
            shutil.copy(os.path.join(wd, u), k)
    if txt:
        open(os.path.join(k, 'build.txt'), 'w').write(txt)
    if outs:
        for v, (rc, out, err) in outs.items():
            open(os.path.join(k, 'out_%s.txt' % v), 'w').write(
                'rc=%s\n%s\n---stderr---\n%s' % (rc, out, err[-20000:]))
    json.dump(res, open(os.path.join(k, 'res.json'), 'w'), indent=1)


def _worker_init():
    #  kill the running build/run (its process group) when the worker is
    #  terminated
    def term(signum, frame):
        p = CURRENT[0]
        if p is not None:
            _killpg(p)
        os._exit(1)
    signal.signal(signal.SIGTERM, term)
    signal.signal(signal.SIGINT, signal.SIG_IGN)


def done_seeds(path):
    """Seeds already recorded in results.jsonl (resume); a truncated last
    line (killed driver) is ignored and its seed redone."""
    done = set()
    if not os.path.exists(path):
        return done
    for l in open(path, errors='replace'):
        try:
            r = json.loads(l)
        except ValueError:
            continue
        if r.get('status') != 'driver_error':
            done.add(r['seed'])
    return done


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--from', dest='lo', type=int, default=1)
    ap.add_argument('--to', dest='hi', type=int, default=100)
    ap.add_argument('--jobs', type=int, default=5)
    ap.add_argument('--out', default=os.path.join(WORK, 'results'))
    ap.add_argument('--profile', default='full', choices=sorted(PROFILES))
    ap.add_argument('--rotation', default=None,
                    help='comma-separated rotation (one per seed, by seed//2);'
                    ' "" for none; default: the profile\'s')
    ap.add_argument('--nonuke', default=None,
                    help='variants for every no-nuke program (default: the '
                    'profile\'s: s0,p0 for full, p0 for quick)')
    ap.add_argument('--mode', default='alt', choices=['alt', 'nuke', 'nonuke'])
    ap.add_argument('--valgrind-every', type=int, default=None,
                    help='c0 + valgrind for every K-th seed (0: only failing '
                    'seeds); default: the profile\'s')
    ap.add_argument('--watchdog', type=int, default=1800,
                    help='per-program wall-clock limit, seconds (0: none)')
    ap.add_argument('--allow-known', action='store_true')
    ap.add_argument('--keep-all', action='store_true')
    ap.add_argument('--o0-only', action='store_true',
                    help='only the -O0 builds (the -O0 entries of the rotation)')
    ap.add_argument('--keep-cerr', action='store_true', default=True)
    ap.add_argument('--o2-asan-every', type=int, default=None,
                    help=argparse.SUPPRESS)   # (obsolete, ignored)
    args = ap.parse_args()
    P = PROFILES[args.profile]
    rot = P['rotation'] if args.rotation is None else \
        [v for v in args.rotation.split(',') if v]
    nn = P['nonuke'] if args.nonuke is None else \
        [v for v in args.nonuke.split(',') if v]
    for v in rot + nn:
        if v not in VARIANTS:
            ap.error('unknown variant %s' % v)
    args.rotation_list, args.nonuke_list = rot, nn
    if args.valgrind_every is None:
        args.valgrind_every = P['valgrind_every']
    args.out = os.path.abspath(args.out)
    os.makedirs(args.out, exist_ok=True)
    rpath = os.path.join(args.out, 'results.jsonl')
    done = done_seeds(rpath)
    seeds = [s for s in range(args.lo, args.hi + 1) if s not in done]
    if done:
        print('resuming: %d of %d seeds already in %s' % (
            args.hi - args.lo + 1 - len(seeds), args.hi - args.lo + 1, rpath),
            flush=True)
    if os.path.exists(rpath) and os.path.getsize(rpath) > 0:
        with open(rpath, 'rb') as f:
            f.seek(-1, 2)
            if f.read(1) != b'\n':
                open(rpath, 'a').write('\n')
    resf = open(rpath, 'a')
    json.dump({'profile': args.profile, 'rotation': rot, 'nonuke': nn,
               'valgrind_every': args.valgrind_every, 'jobs': args.jobs,
               'from': args.lo, 'to': args.hi, 'start': time.time()},
              open(os.path.join(args.out, 'run_%d.json' % int(time.time())),
                   'w'))
    t0 = time.time()
    n = 0
    tries = {}
    pending = list(seeds)
    stop = []

    def on_term(signum, frame):
        stop.append(signum)
        raise KeyboardInterrupt
    signal.signal(signal.SIGTERM, on_term)
    while pending:
        ex = ProcessPoolExecutor(max_workers=args.jobs, initializer=_worker_init)
        futs = {ex.submit(one, s, args): s for s in pending}
        pending = []
        try:
            for f in as_completed(futs):
                s = futs[f]
                try:
                    r = f.result()
                except BrokenProcessPool:
                    raise
                except Exception as e:  # driver bug: record it
                    r = {'seed': s, 'status': 'driver_error', 'err': repr(e),
                         'fail': []}
                resf.write(json.dumps(r) + '\n')
                resf.flush()
                n += 1
                if r.get('fail'):
                    print('seed %d: %s %s' % (s, r['status'], r['fail']),
                          flush=True)
                if n % 25 == 0:
                    print('[%d done, %.0fs]' % (n, time.time() - t0), flush=True)
        except BrokenProcessPool:
            #  a worker died (e.g. killed): redo the unfinished seeds in a new
            #  pool; a seed that breaks the pool twice is recorded
            recorded = done_seeds(rpath)
            for s in futs.values():
                if s in recorded:
                    continue
                tries[s] = tries.get(s, 0) + 1
                if tries[s] >= 2:
                    resf.write(json.dumps({'seed': s, 'status': 'driver_error',
                                           'err': 'worker died', 'fail': []})
                               + '\n')
                    resf.flush()
                else:
                    pending.append(s)
            print('worker died: %d seeds requeued' % len(pending), flush=True)
            ex.shutdown(wait=False, cancel_futures=True)
            continue
        except KeyboardInterrupt:
            print('interrupted: killing the workers (rerun with the same '
                  '--out to resume)', flush=True)
            for p in list(getattr(ex, '_processes', {}).values()):
                try:
                    p.terminate()
                except Exception:
                    pass
            ex.shutdown(wait=False, cancel_futures=True)
            sys.exit(130)
        ex.shutdown(wait=True)
    print('[%d done, %.0fs]' % (n, time.time() - t0), flush=True)


if __name__ == '__main__':
    main()
