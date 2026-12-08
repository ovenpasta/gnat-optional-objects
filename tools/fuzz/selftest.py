#!/usr/bin/env python3
"""Self-test of the driver's oracle and robustness (run after changing
run.py).  Generates normal programs, injects a known defect into the main
body of some of them (on the line of the main "begin", so that the line
numbers of the removable statements do not move), runs run.py on them and
checks that each defect is reported with the expected failure class.

  selftest.py OUT [--jobs N]        (about 2 minutes with 8 jobs)

Injections (seed parity: odd = nuke program, even = no-nuke program):
  asan       heap use after free  -> asan_a0:heap-use-after-free, and the
                                     valgrind run of the failing seed
                                     (valgrind_c0:Invalid read)
  uninit     read of an uninitialised stack component in a condition, on a
             valgrind-sample seed -> valgrind_c0:Conditional jump
  anomaly    output "DOUBLE FINALIZE"           -> double_finalize_a0
  mismatch   pragma Assert (False), seed whose rotation entry is ga
                                                -> mismatch_a0_ga
  timeout    a program that sleeps 25 s         -> timeout_a0
  grandchild the program starts "sleep 60 &" that keeps stdout open: the
             run must end at the 20 s timeout (process group killed)
                                                -> timeout_a0
  fp         output "optional object is in use" in a no-nuke program
                                                -> false_positive_in_use
  gnatp      an overflow that -gnatp does not detect (no-nuke)
                                                -> mismatch_a0_p0 (or the
                                                   note p0_skipped_ce)
  watchdog   a 25 s sleep with --watchdog 8     -> watchdog
plus: the classification of a variant rejected by the verifier
(legality_differs_<v>), and resuming (a second run does nothing).
"""
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

WITH = 'with Ada.Unchecked_Deallocation; with Interfaces.C; '
INJ = {
    'asan': 'declare type IA is array (1 .. 10) of Integer; '
            'type PA is access IA; '
            'procedure Free is new Ada.Unchecked_Deallocation (IA, PA); '
            'P : PA := new IA\'(others => 7); Q : PA := P; '
            'begin Free (P); Tr ("uaf" & Integer\'Image (Q (3))); end;',
    'uninit': 'declare type R is record A : Integer; end record; X : R; '
              'begin if X.A = 12345 then Tr ("u"); end if; end;',
    'anomaly': 'Tr ("DOUBLE FINALIZE");',
    'mismatch': 'begin pragma Assert (False); Tr ("noassert"); '
                'exception when others => Tr ("assert"); end;',
    'timeout': 'delay 25.0;',
    'grandchild': 'declare function Sys (C : Interfaces.C.char_array) '
                  'return Integer with Import, Convention => C, '
                  'External_Name => "system"; '
                  'R : Integer := Sys (Interfaces.C.To_C ("sleep 60 &")); '
                  'begin null; end;',
    'fp': 'Tr ("PE optional object is in use");',
    'gnatp': 'declare X : Integer := Integer\'Last; '
             'begin X := X + Integer\'Value ("1"); Tr ("ok" & X\'Image); '
             'exception when others => Tr ("ovf"); end;',
    'watchdog': 'delay 25.0;',
}


def pick(pred, start):
    s = start
    while not pred(s):
        s += 1
    return s


def main():
    out = os.path.abspath(sys.argv[1])
    jobs = sys.argv[sys.argv.index('--jobs') + 1] if '--jobs' in sys.argv else '8'
    base = 700000
    rot = ['ga', 'va', 'ga', 'va', 'a2', 'ga', 'va', 'na']   # (full profile)
    # seeds: rotation entry ga or va (fast), the right parity, and not a
    # valgrind sample (seed % 5) unless wanted
    fast = lambda s: rot[(s // 2) % 8] in ('ga', 'va')
    seeds = {}
    used = set()

    def take(name, pred):
        s = pick(lambda s: s not in used and pred(s), base)
        used.add(s)
        seeds[name] = s
    take('asan', lambda s: s % 2 == 1 and fast(s) and s % 5)
    take('uninit', lambda s: s % 2 == 1 and fast(s) and s % 5 == 0)
    take('anomaly', lambda s: s % 2 == 1 and fast(s) and s % 5)
    take('mismatch', lambda s: s % 2 == 1 and rot[(s // 2) % 8] == 'ga'
         and s % 5)
    take('timeout', lambda s: s % 2 == 1 and fast(s) and s % 5)
    take('grandchild', lambda s: s % 2 == 1 and fast(s) and s % 5)
    take('fp', lambda s: s % 2 == 0 and fast(s) and s % 5)
    for i in range(3):
        take('gnatp%d' % i, lambda s: s % 2 == 0 and fast(s) and s % 5)
    for i in range(4):
        take('plain%d' % i, lambda s: fast(s))
    inj = {s: n.rstrip('0123456789') for n, s in seeds.items()}
    os.makedirs(out, exist_ok=True)
    json.dump(inj, open(os.path.join(out, 'inject.json'), 'w'))
    t0 = time.time()
    cmd = [sys.executable, os.path.abspath(__file__), '--driver', out]
    sel = ','.join(str(s) for s in sorted(seeds.values()))
    subprocess.run(cmd + ['--seeds', sel, '--jobs', jobs, '--out', out],
                   check=True)
    # watchdog: its own run, with a short limit
    wseed = pick(lambda s: s not in used and s % 2 == 1 and fast(s) and s % 5,
                 base)
    json.dump({wseed: 'watchdog'}, open(os.path.join(out, 'inject.json'), 'w'))
    subprocess.run(cmd + ['--seeds', str(wseed), '--jobs', '1', '--out', out,
                          '--watchdog', '8'], check=True)
    dt = time.time() - t0
    rs = {}
    for l in open(os.path.join(out, 'results.jsonl')):
        r = json.loads(l)
        rs[r['seed']] = r
    inj[wseed] = 'watchdog'
    expect = {
        'asan': ['asan_a0:heap-use-after-free', 'valgrind_c0:Invalid read'],
        'uninit': ['valgrind_c0:Conditional jump'],
        'anomaly': ['double_finalize_a0'],
        'mismatch': ['mismatch_a0_ga'],
        'timeout': ['timeout_a0'],
        'grandchild': ['timeout_a0'],
        'fp': ['false_positive_in_use'],
        'watchdog': ['watchdog'],
        'plain': [],
    }
    bad = 0
    gnatp_ok = 0
    for s in sorted(inj):
        n = inj[s]
        r = rs.get(s)
        if r is None:
            print('MISSING %s %d' % (n, s))
            bad += 1
            continue
        f = r.get('fail', [])
        if n == 'gnatp':
            ok = 'mismatch_a0_p0' in f or 'p0_skipped_ce' in r.get('notes', [])
            gnatp_ok += 'mismatch_a0_p0' in f
        elif n == 'plain':
            ok = True      # (whatever the compiler does: just reported)
        else:
            ok = all(x in f for x in expect[n])
        if n == 'grandchild':
            ok = ok and r['tm'].get('run_a0', 99) < 30
        print('%-4s %-10s %d status=%s fail=%s wall=%.1f' % (
            'ok' if ok else 'BAD', n, s, r.get('status'), f, r.get('wall', 0)))
        bad += not ok
    if not gnatp_ok:
        print('BAD gnatp: no program compared with p0 (all had CE)')
        bad += 1
    # legality differences (classification of a failed variant build)
    import run as R
    res = {'fail': [], 'build_fail': [], 'notes': []}
    R._variant_failure(res, 'na', 'fz_1.adb:10:4: error: interference cannot '
                       'be checked', '/dev/null')
    ok = res['fail'] == ['legality_differs_na']
    print('%-4s legality  %s' % ('ok' if ok else 'BAD', res['fail']))
    bad += not ok
    # leftover processes of the grandchild test
    left = subprocess.run(['pgrep', '-f', '^sleep 60$'], stdout=subprocess.PIPE)
    if left.stdout.strip():
        print('BAD leftover "sleep 60" processes: %s' % left.stdout.split())
        bad += 1
    # resume: nothing to do
    p = subprocess.run(cmd + ['--seeds', sel, '--jobs', jobs, '--out', out],
                       stdout=subprocess.PIPE, check=True)
    n_lines = sum(1 for _ in open(os.path.join(out, 'results.jsonl')))
    ok = n_lines == len(inj) and b'resuming' in p.stdout
    print('%-4s resume    (%d lines)' % ('ok' if ok else 'BAD', n_lines))
    bad += not ok
    print('selftest: %s (%d bad), %.0f s' % ('PASS' if not bad else 'FAIL',
                                            bad, dt))
    sys.exit(1 if bad else 0)


def driver():
    """run.py with the injecting generator; --seeds S1,S2,... instead of
    --from/--to."""
    out = sys.argv[sys.argv.index('--driver') + 1]
    inj = {int(k): v for k, v in
           json.load(open(os.path.join(out, 'inject.json'))).items()}
    i = sys.argv.index('--seeds')
    seeds = [int(x) for x in sys.argv[i + 1].split(',')]
    argv = sys.argv[1:i] + sys.argv[i + 2:]
    argv = argv[argv.index('--driver') + 2:]
    import run as R
    real = R.GEN.main

    def gen_main():
        real()
        seed, wd = int(sys.argv[1]), sys.argv[2]
        if inj.get(seed, 'plain') == 'plain':
            return
        p = os.path.join(wd, 'fz_%d.adb' % seed)
        lines = open(p).read().split('\n')
        lines[0] = WITH + lines[0]
        k = max(i for i, l in enumerate(lines) if l == 'begin')
        lines[k] = 'begin ' + INJ[inj[seed]]
        open(p, 'w').write('\n'.join(lines))
    R.GEN.main = gen_main
    #  (run.py runs the seeds of --from..--to not yet recorded: the seeds
    #  in between that are not selected are reported as recorded)
    lo, hi = min(seeds), max(seeds)
    skip = set(range(lo, hi + 1)) - set(seeds)
    orig_done = R.done_seeds
    R.done_seeds = lambda path: orig_done(path) | skip
    sys.argv = ['run.py', '--from', str(lo), '--to', str(hi)] + argv
    R.main()


if __name__ == '__main__':
    if '--driver' in sys.argv:
        driver()
    else:
        main()
