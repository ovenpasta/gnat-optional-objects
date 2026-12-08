#!/usr/bin/env python3
"""Summarise OUT/results.jsonl (default: results/results.jsonl)."""
import collections
import json
import re
import sys

f = sys.argv[1] if len(sys.argv) > 1 else 'results/results.jsonl'
rs = {}
for l in open(f):
    r = json.loads(l)
    rs[r['seed']] = r          # last result for a seed wins
rs = list(rs.values())
C = collections.Counter
st = C(r['status'] for r in rs)
print('programs generated: %d' % len(rs))
for k, v in sorted(st.items()):
    print('  status %-20s %d' % (k, v))
built = [r for r in rs if r['status'] in ('built', 'FAIL')]
for mode in (True, False):
    b = [r for r in built if r.get('nuke') == mode]
    print('%s programs built (c0): %d' % ('nuke' if mode else 'no-nuke', len(b)))
    bv = C(v for r in b for v in r.get('built', []))
    print('   builds per variant: %s' % dict(sorted(bv.items())))
    print('   runs with "in use" PE: O0 %d, O2 %d' % (
        sum(1 for r in b if r.get('in_use')), sum(1 for r in b if r.get('in_use_c2'))))
    print('   runs with Constraint_Error: %d' % sum(1 for r in b if r.get('ce')))
    print('   valgrind runs: %d' % sum(1 for r in b if r.get('valgrind')))
rej = C()
progs_rej = C()
for r in rs:
    for k, v in (r.get('rejects') or {}).items():
        rej[k] += v
        progs_rej[k] += 1
print('designed rejections removed (errors / programs): %s' %
      {k: (rej[k], progs_rej[k]) for k in rej})
ce = C((r.get('compile_error') or '')[:90] for r in rs if r['status'] == 'compile_error')
print('other compile errors (unremovable), by message:')
for k, v in ce.most_common(15):
    print('  %4d  %s' % (v, k))
#  verifier rejections (statements removed), by shape: the rejected line
#  with its literals and the names of its objects abstracted
KEEP = {'and', 'then', 'or', 'else', 'if', 'case', 'when', 'others', 'is',
        'declare', 'begin', 'constant', 'for', 'all', 'some', 'of', 'in',
        'not', 'null', 'loop', 'mod', 'abs', 'rem', 'xor', 'reverse',
        'others', 'with', 'delta', 'do', 'end', 'exit', 'return'}


def shape(line):
    line = re.sub(r'"[^"]*"', '"s"', line)
    line = re.sub(r"'[^']'", "'c'", line)
    line = re.sub(r'\b\d+\b', '9', line)

    def name(m):
        w = m.group(0)
        if w.lower() in KEEP or re.match(r'[A-Z][a-z]', w) and '_' in w \
           or w in ('Leaf', 'Node', 'Holder', 'VRec', 'Vec', 'Arr', 'Tree',
                    'OLeaf', 'OVec', 'OHolder', 'Kind', 'Boolean', 'Integer'):
            return w
        if re.match(r"(Length|First|Last|Range|Pos|Image|Old|Result)$", w):
            return w
        if re.match(r'(Sz|Img\w*|Leaf_K|Sum_V|Nuke\w*|Mk_\w+|F\d+|P\d+|Tr|Chk_\w+|Use_G\d)$', w):
            return w
        return 'v'
    return re.sub(r'\b[A-Za-z_]\w*\b', name, line)


shapes = C()
for r in rs:
    for l in r.get('reject_lines', []):
        shapes[shape(l)] += 1
print('verifier rejections by shape (%d rejected statements, %d shapes):'
      % (sum(shapes.values()), len(shapes)))
for k, v in shapes.most_common(25):
    print('  %4d  %s' % (v, k[:150]))

fails = C()
for r in rs:
    for x in set(r.get('fail', [])):
        fails[x] += 1
print('failure classes (programs):')
for k, v in fails.most_common():
    print('  %4d  %s' % (v, k))
known = C()
for r in rs:
    for x in set(r.get('known', []) or []):
        known[x] += 1
    for x in set(r.get('notes', []) or []):
        if x.startswith('known_stock'):
            known[x] += 1
print('known stock GNAT problems, not counted as failures (programs):')
for k, v in known.most_common():
    print('  %4d  %s' % (v, k))
crash = C(r.get('crash_msg', '').split(' :: ')[0] for r in rs if r['status'] == 'compiler_crash')
print('compiler crashes: %s' % dict(crash))
feat = C(x for r in built for x in r.get('features', []))
print('feature coverage (built programs): %s' % ', '.join('%s=%d' % kv for kv in sorted(feat.items())))

# ---- variants: how many programs got each build (rotation of the profile)
print('profiles: %s' % dict(C(r.get('profile', '?') for r in rs)))
print('reference build: %s' % dict(C(r.get('ref', 'c0' if 'tm' not in r else '?')
                                       for r in built)))
VORD = ['c0', 'c2', 'a0', 'a2', 'ga', 'va', 'na', 's0', 'p0']
nb = len(built) or 1
print('programs per variant (of %d built programs; planned / built / '
      'build failed / run compared or checked):' % len(built))
for v in VORD:
    pl = sum(1 for r in built if v in r.get('planned', r.get('built', [])))
    bu = sum(1 for r in built if v in r.get('built', []))
    bf = sum(1 for r in built if v in r.get('build_fail', []))
    if pl or bu or bf:
        print('  %-3s %6d / %6d / %4d   (%5.1f%% of the programs built)'
              % (v, pl, bu, bf, 100.0 * bu / nb))
print('  valgrind (c0) %d, task reruns %d' % (
    sum(1 for r in built if r.get('valgrind')),
    sum(1 for r in built if 'tasks_protected' in r.get('features', []))))

# ---- per-phase times (seconds of one job; the builds include the
# compiles, binds and links of the variant)
tm = C()
tn = C()
for r in rs:
    for k, v in (r.get('tm') or {}).items():
        tm[k] += v
        tn[k] += 1
timed = [r for r in rs if 'wall' in r]
if timed:
    W = sum(r['wall'] for r in timed)
    print('per-phase times (%d timed programs, sum of program wall times '
          '%.0f s, mean %.2f s/program):' % (len(timed), W, W / len(timed)))
    print('  %-14s %9s %7s %9s %9s %6s' % ('phase', 'total_s', 'progs',
                                          's/prog_w', 's/program', 'share'))
    for k, v in sorted(tm.items(), key=lambda kv: -kv[1]):
        print('  %-14s %9.1f %7d %9.2f %9.2f %5.1f%%' % (
            k, v, tn[k], v / tn[k], v / len(timed), 100.0 * v / W))
    print('  (s/prog_w: per program that has the phase; s/program: over all '
          'programs; the rest of the wall time is driver overhead: %.1f%%)'
          % (100.0 - 100.0 * sum(tm.values()) / W))
    susp = [r for r in timed if r.get('suspended_s')]
    if susp:
        print('  WARNING: %d programs ran while the host was suspended '
              '(%.0f s in all): excluded from the rates below'
              % (len(susp), sum(r['suspended_s'] for r in susp)))
    ok = [r for r in timed if not r.get('suspended_s') and 't_start' in r]
    if ok:
        #  busy span: the union of the intervals in which programs ran
        #  (gaps between resumed sessions do not count)
        iv = sorted((r['t_start'], r['t_start'] + r['wall']) for r in ok)
        span, cs, ce = 0.0, iv[0][0], iv[0][1]
        for a, b in iv[1:]:
            if a > ce:
                span += ce - cs
                cs, ce = a, b
            else:
                ce = max(ce, b)
        span += ce - cs
        jobs = C(r.get('jobs') for r in ok).most_common(1)[0][0]
        mw = sum(r['wall'] for r in ok) / len(ok)
        print('programs/hour: %.0f (%d programs in a busy span of %.0f s); '
              '%s jobs x 3600 / mean wall %.2f s = %.0f'
              % (3600.0 * len(ok) / span if span else 0, len(ok), span,
                 jobs, mw, (jobs or 1) * 3600.0 / mw))
