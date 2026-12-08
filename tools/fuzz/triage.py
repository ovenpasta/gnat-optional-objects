#!/usr/bin/env python3
"""Attribute kept failing cases (OUT/keep/*) to the known findings.

triage.py OUT [OUT2 ...]   prints one line per kept seed: seed, bucket, details
Buckets are the repro/ files; NEW means not attributed (inspect by hand).
"""
import glob
import json
import os
import re
import sys

SIG = [
    (r'sem_eval\.adb:4677', 'crash_sem_eval_4677 (patch)'),
    (r'trans\.cc:7240', 'crash_trans_7240 (upstream)'),
    (r'trans\.cc:8764', 'crash_trans_8764 (upstream -gnatX0)'),
    (r'gimplify\.cc:3097', 'crash_asan_gimplify_switch (upstream, ASan only)'),
]


def src_line(d, seed, n):
    try:
        return open(os.path.join(d, 'fz_%s.adb' % seed)).read().split('\n')[n - 1]
    except Exception:
        return ''


def bucket(d):
    seed = os.path.basename(d.rstrip('/'))
    r = json.load(open(os.path.join(d, 'res.json')))
    txt = ''
    if os.path.exists(os.path.join(d, 'build.txt')):
        txt += open(os.path.join(d, 'build.txt')).read()
    txt += ' '.join((r.get('build_txt') or {}).values())
    out = {}
    for f in glob.glob(os.path.join(d, 'out_*.txt')):
        out[os.path.basename(f)[4:-4]] = open(f, errors='replace').read()
    fails = r.get('fail', [])
    bs = set()
    for pat, b in SIG:
        if re.search(pat, txt):
            bs.add(b)
    if 'Storage_Error stack overflow' in txt and 'GNAT BUG' in txt:
        m = re.search(r'Error detected at fz_\d+\.adb:(\d+)', txt)
        lines = open(os.path.join(d, 'fz_%s.adb' % seed)).read().split('\n')
        n = int(m.group(1)) if m else 0
        blk = '\n'.join(lines)   # the reported line is often unrelated
        if re.search(r'elsif[^\n]*\(declare', blk):
            bs.add('crash_elsif_declare_expr (upstream)')
        else:
            bs.add('NEW compiler stack overflow')
    for v, o in out.items():
        for m in re.finditer(r'ERROR: AddressSanitizer: (\S+).*?\n((?:.*\n){0,12})', o):
            kind, stack = m.group(1), m.group(2)
            lm = re.search(r'fz_\d+\.adb:(\d+)', stack)
            ln = src_line(d, seed, int(lm.group(1))) if lm else ''
            if re.search(r'Nuke[SCF] \(', ln) and re.search(r'\((if|case) ', ln):
                bs.add('COND_OPERAND blocker (conditional operand + captured call result)')
            elif kind == 'stack-use-after-scope' and '(declare' in ln:
                bs.add('declare_expr_const (upstream root, invalid free with optionals)')
            else:
                bs.add('NEW asan %s line %s' % (kind, lm.group(1) if lm else '?'))
        if v.startswith('vg'):
            m = re.search(r'== (Invalid|Use of uninit|Conditional)[^\n]*\n((?:==.*\n){0,15})', o)
            if m:
                lm = re.search(r'fz_\d+\.adb:(\d+)', m.group(2))
                ln = src_line(d, seed, int(lm.group(1))) if lm else ''
                if re.search(r'Nuke[SCF] \(', ln) and re.search(r'\((if|case) ', ln):
                    bs.add('COND_OPERAND blocker (conditional operand + captured call result)')
                elif '(declare' in ln:
                    bs.add('declare_expr_const (upstream root, invalid free with optionals)')
                else:
                    bs.add('NEW valgrind %s line %s' % (m.group(1), lm.group(1) if lm else '?'))
    for f in fails:
        if f.startswith('false_positive') or \
                re.match(r'mismatch_\w+_(s0|p0)$', f):
            if any('declare_expr' in b for b in bs):
                continue
            bs.add('FALSE POSITIVE / mismatch (check: fp_box_aggregate_plain_target?)')
        if f.startswith('storage_error') and any('COND_OPERAND' in x for x in bs):
            continue
        if f.startswith('timeout') or f.startswith('storage_error') or \
                'garbage' in f or 'double' in f:
            bs.add('NEW ' + f)
        if f.startswith('mismatch_') and not re.match(r'mismatch_\w+_(s0|p0)$', f):
            if not bs:
                bs.add('NEW ' + f)
        if f.startswith('build_fail'):
            bs.add('build failure ' + f)
    if not bs:
        bs.add('NEW ' + ','.join(fails))
    return seed, sorted(bs), fails


for out in sys.argv[1:]:
    for d in sorted(glob.glob(os.path.join(out, 'keep', '*'))):
        if not os.path.exists(os.path.join(d, 'res.json')):
            continue
        s, b, f = bucket(d)
        print('%s %-6s %s   %s' % (os.path.basename(out), s, ' | '.join(b), f))
