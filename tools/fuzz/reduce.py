#!/usr/bin/env python3
"""Greedy statement-level reducer for generated programs.

reduce.py IN.adb IN.json PRED.sh OUTDIR

PRED.sh is run in OUTDIR/try with the candidate written as fz_<seed>.adb
(same name as the input); exit status 0 = still interesting.  Removable
statement spans come from the generator's sidecar JSON; a removed statement
is replaced by "null;" (line numbers are preserved).  Then a line-based pass
deletes declarations/lines that are not needed.  Result: OUTDIR/min.adb.
"""
import json
import os
import shutil
import subprocess
import sys

src, meta, pred, out = sys.argv[1:5]
os.makedirs(out, exist_ok=True)
name = os.path.basename(src)
lines = open(src).read().split('\n')
spans = [tuple(s) for s in json.load(open(meta))['spans']] if meta != '-' else []
env = dict(os.environ)
env['TMPDIR'] = os.environ.get('TMPDIR', '/var/tmp/gnat-optional/tmp')
env['PATH'] = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'gcc', 'install', 'bin') + ':' + env['PATH']
n_tests = 0


def test(cand):
    global n_tests
    n_tests += 1
    d = os.path.join(out, 'try')
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d)
    open(os.path.join(d, name), 'w').write('\n'.join(cand))
    #  (the library package of a multi-unit program, unchanged)
    for ext in ('ads', 'adb'):
        lib = os.path.splitext(src)[0] + '_lib.' + ext
        if os.path.exists(lib):
            shutil.copy(lib, d)
    try:
        r = subprocess.run(['bash', os.path.abspath(pred)], cwd=d, env=env,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                           timeout=900)
        return r.returncode == 0
    except subprocess.TimeoutExpired:
        return False


def kill(cand, a, b):
    c = list(cand)
    first = c[a - 1]
    indent = first[:len(first) - len(first.lstrip())]
    c[a - 1] = indent + 'null;'
    for i in range(a, b):
        c[i] = ''
    return c


assert test(lines), 'input is not interesting'
cur = lines
# pass 1: statement spans, outermost first
changed = True
while changed:
    changed = False
    for (a, b) in sorted(spans, key=lambda s: s[0] - s[1]):
        if cur[a - 1].strip() in ('null;', ''):
            continue
        c = kill(cur, a, b)
        if test(c):
            cur = c
            changed = True
            print('removed %d-%d (tests %d)' % (a, b, n_tests), flush=True)
    open(os.path.join(out, 'min.adb'), 'w').write('\n'.join(cur))
# pass 1b: indentation-delimited blocks (subprograms, types, blocks, ifs)
def ind_of(l):
    return len(l) - len(l.lstrip())


changed = True
while changed:
    changed = False
    i = len(cur) - 1
    while i >= 0:
        l = cur[i]
        if l.strip() and not l.strip().startswith('end'):
            for j in range(i + 1, len(cur)):
                lj = cur[j]
                if lj.strip() and ind_of(lj) < ind_of(l):
                    break
                if lj.strip() and ind_of(lj) == ind_of(l) and lj.strip().startswith('end'):
                    c = cur[:i] + [''] * (j + 1 - i) + cur[j + 1:]
                    if test(c):
                        cur = c
                        changed = True
                        print('deleted block %d-%d (tests %d)' % (i + 1, j + 1, n_tests), flush=True)
                    break
        i -= 1
    open(os.path.join(out, 'min.adb'), 'w').write('\n'.join(cur))
# pass 2: single lines (and chunks), from the end
for chunk in (8, 4, 2, 1):
    i = len(cur) - 1
    while i >= 0:
        lo = max(0, i - chunk + 1)
        if all(not x.strip() for x in cur[lo:i + 1]):
            i -= chunk
            continue
        c = cur[:lo] + [''] * (i + 1 - lo) + cur[i + 1:]
        if test(c):
            cur = c
            print('deleted lines %d-%d (tests %d)' % (lo + 1, i + 1, n_tests), flush=True)
        i -= chunk
    open(os.path.join(out, 'min.adb'), 'w').write('\n'.join(cur))
final = [l for l in cur if l.strip()]
open(os.path.join(out, 'min.adb'), 'w').write('\n'.join(cur))
open(os.path.join(out, 'min_compact.adb'), 'w').write('\n'.join(final) + '\n')
print('done, %d tests, %d lines' % (n_tests, len(final)))
