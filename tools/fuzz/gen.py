#!/usr/bin/env python3
"""Random program generator for GNAT optional objects (AI22-0152-1, -gnatX0).

Usage: gen.py SEED OUTDIR [--nuke|--no-nuke] [--allow-known]

Writes OUTDIR/fz_<seed>.adb and OUTDIR/fz_<seed>.json (sidecar: mode,
removable statement spans).  Deterministic for a given seed and options.

Modes:
  no-nuke: no subprogram writes a global; Adjust/Finalize do not touch
           globals; only the main body assigns globals, as plain statements.
           Such a program never interferes: with the check on, it must
           behave exactly like the build with the check suppressed.
  nuke:    "nuke" helpers release/replace global optionals and are called
           from everywhere (statements, actuals, index expressions, loop
           bodies, callee bodies, user Adjust/Finalize hooks).
"""
import json
import random
import re
import sys

OPT_OF = {'leaf': 'oleaf', 'node': 'onode', 'vec': 'ovec', 'holder': 'oholder'}
BASE_OF = {v: k for k, v in OPT_OF.items()}
ADA_T = {'int': 'Integer', 'leaf': 'Leaf', 'oleaf': 'OLeaf', 'node': 'Node',
         'onode': 'Tree', 'vec': 'Vec', 'ovec': 'OVec', 'holder': 'Holder',
         'oholder': 'OHolder', 'vrec': 'VRec', 'arr': 'Arr', 'str': 'Str4',
         'ustr': 'String', 'bool': 'Boolean'}
OPTS = ('oleaf', 'onode', 'ovec', 'oholder')


class Var:
    def __init__(self, name, ty, mutable=True, glob=False, kind='local'):
        self.name, self.ty, self.mutable, self.glob, self.kind = \
            name, ty, mutable, glob, kind


class Path:
    """A name denoting an object (or part) of type ty."""
    def __init__(self, text, ty, guards, mutable, root, optpart, depth):
        self.text, self.ty, self.guards = text, ty, guards
        self.mutable, self.root, self.optpart, self.depth = \
            mutable, root, optpart, depth


class Ctx:
    def __init__(self, gen, roots, where, nuke_ok, writes_globals,
                 in_func=False, ret_ty=None):
        self.g = gen
        self.roots = list(roots)
        self.where = where          # subprogram name
        self.nuke_ok = nuke_ok
        self.wglob = writes_globals
        self.in_func = in_func
        self.ret_ty = ret_ty
        self.loopvars = []          # (name, lo, hi) integer loop vars
        self.guards = []            # collected guards of current statement
        self.depth = 0
        self._cache = None
        self.frozen = set()         # roots iterated by an enclosing loop

    def child(self):
        c = Ctx(self.g, self.roots, self.where, self.nuke_ok, self.wglob,
                self.in_func, self.ret_ty)
        c.loopvars = list(self.loopvars)
        c.frozen = set(self.frozen)
        c.depth = self.depth + 1
        return c


class Gen:
    def __init__(self, seed, nuke, allow_known=False, tasks=None):
        self.r = random.Random(seed)
        self.seed = seed
        self.nuke = nuke
        self.allow_known = allow_known
        self.uid = 0
        self.spans = 0
        self.features = set()
        r = self.r
        self.ctl = r.random() < 0.7          # controlled payload in Leaf
        self.user_eq = r.random() < 0.4      # user "=" on Leaf
        self.vec_items = r.randint(2, 4)     # Arr'Length
        # tasks with a protected object sharing an optional (1 in 5); the
        # draw uses a separate generator so that the rest of the program
        # does not depend on it
        self.tasks = (random.Random(seed * 7919 + 13).random() < 0.2
                      if tasks is None else tasks)
        # a library package with its own optional type and object, used by
        # the main program (1 in 3; separate generator, see above)
        self.multi = random.Random(seed * 104729 + 7).random() < 0.33
        self.lib = 'Fz_%d_Lib' % seed
        self.procs = []                      # (name, [(mode, ty)])
        self.funcs = []                      # (name, [(mode, ty)], ret)
        self.nukes = []                      # nuke procedure names
        self.nuke_roots = []                 # roots each nuke touches
        self.victims = []                    # (name, mode, ty, is_func)
        self.globals = [
            Var('G', 'oholder', glob=True, kind='global'),
            Var('GT', 'onode', glob=True, kind='global'),
            Var('GV', 'ovec', glob=True, kind='global'),
            Var('GL', 'oleaf', glob=True, kind='global'),
            Var('GR', 'vrec', glob=True, kind='global'),
            Var('GH', 'holder', glob=True, kind='global'),
            Var('GA', 'arr', glob=True, kind='global'),
            Var('GN', 'node', glob=True, kind='global'),
        ]

    # ------------------------------------------------------------ helpers
    def n(self, p='s'):
        self.uid += 1
        return '%s%d' % (p, self.uid)

    def ch(self, seq):
        return self.r.choice(seq)

    def p(self, x):
        return self.r.random() < x

    def feat(self, f):
        self.features.add(f)

    # -------------------------------------------------------------- paths
    def all_paths(self, ctx):
        if ctx._cache is not None:
            return ctx._cache
        out = []
        lv = [v for v, lo, hi in ctx.loopvars if lo >= 1 and hi <= 3]

        def walk(text, ty, guards, mut, root, optpart, depth):
            out.append(Path(text, ty, guards, mut, root, optpart, depth))
            if depth >= 4:
                return
            t = ty
            g = guards
            if t in OPTS:
                g = g + ('%s /= null' % text,)
                t = BASE_OF[t]
                optpart = True
            if t == 'holder':
                for f, ft in (('Cnt', 'int'), ('Items', 'arr'), ('V', 'ovec'),
                              ('T', 'onode'), ('R', 'vrec'), ('S', 'str')):
                    walk('%s.%s' % (text, f), ft, g, mut, root, optpart,
                         depth + 1)
            elif t == 'leaf':
                for f, ft in (('K', 'int'), ('S', 'str')):
                    walk('%s.%s' % (text, f), ft, g, mut, root, optpart,
                         depth + 1)
            elif t == 'node':
                for f, ft in (('K', 'int'), ('L', 'oleaf'), ('Left', 'onode'),
                              ('Right', 'onode')):
                    if f in ('Left', 'Right') and \
                            text.count('.Left') + text.count('.Right') >= 2:
                        continue
                    walk('%s.%s' % (text, f), ft, g, mut, root, optpart,
                         depth + 1)
            elif t == 'vrec':
                walk('%s.K' % text, 'int', g, mut, root, optpart, depth + 1)
                walk('%s.Ov' % text, 'oleaf', g + ('%s.D = KA' % text,), mut,
                     root, optpart, depth + 1)
                walk('%s.Vv' % text, 'ovec', g + ('%s.D = KB' % text,), mut,
                     root, optpart, depth + 1)
            elif t == 'arr':
                idxs = [str(i) for i in range(1, self.vec_items + 1)]
                idxs += [x for x in lv]
                for i in self.r.sample(idxs, min(2, len(idxs))):
                    gg = g
                    if not i.isdigit():
                        gg = g + ('%s in %s\'Range' % (i, text),)
                    walk('%s (%s)' % (text, i), 'oleaf', gg, mut, root,
                         optpart, depth + 1)
            elif t == 'vec':
                for i in ("%s'First" % text, "%s'Last" % text,
                          str(self.r.randint(1, 4))) + tuple(lv[:1]):
                    gg = g + ('%s in %s\'Range' % (i, text),) if \
                        not i.startswith(text) else \
                        g + ("%s'Length > 0" % text,)
                    out.append(Path('%s (%s)' % (text, i), 'int', gg, mut,
                                    root, optpart, depth + 1))

        for v in ctx.roots:
            walk(v.name, v.ty, (), v.mutable, v, False, 0)
        ctx._cache = out
        return out

    def param_may_alias_frozen(self, ctx, p):
        #  In a subprogram of a no-nuke program, a writable formal may
        #  denote a global (the main program passes globals for in out and
        #  out formals): while a loop iterates over a global, a write
        #  through a formal could release the iterated block, a true
        #  interference (seeds 4001986: for E of G.V loop A0 := GH.V with
        #  A0 => G.V; 4011462: for E of GN.Left.Left.L.S loop
        #  A0.Left.Left := ... with A0 => GN)
        return p.root.kind == 'param' and any(
            v.name in ctx.frozen for v in self.globals)

    def pick_path(self, ctx, tys, mutable=False, maxdepth=4, novar=False):
        cands = [p for p in self.all_paths(ctx)
                 if p.ty in tys and (p.mutable or not mutable)
                 and p.depth <= maxdepth
                 and (not mutable or ctx.wglob or not p.root.glob)]
        if mutable and not self.nuke and ctx.frozen:
            cands = [p for p in cands if p.root.name not in ctx.frozen
                     and not self.param_may_alias_frozen(ctx, p)]
        av = getattr(ctx, 'avoid_roots', None)
        if av:
            cands = [p for p in cands if p.root.name not in av]
        if novar or (getattr(ctx, 'in_actual', False) and self.p(0.95)):
            cands = [p for p in cands if '.Vv' not in p.text and
                     '.Ov' not in p.text]
        if not cands:
            return None
        # prefer parts of optionals and deeper paths
        w = [(1 + (2 if c.optpart else 0) + min(c.depth, 2)) /
             (1 + len(c.guards)) for c in cands]
        return self.r.choices(cands, weights=w)[0]

    def use(self, ctx, path, deref=False):
        """Record the guards of a path used in the current statement."""
        for g in path.guards:
            if g not in ctx.guards:
                ctx.guards.append(g)
        if deref and path.ty in OPTS:
            g = '%s /= null' % path.text
            if g not in ctx.guards:
                ctx.guards.append(g)
        return path.text

    # -------------------------------------------------------- expressions
    def int_expr(self, ctx, d=0):
        r = self.r
        k = r.randint(0, 16 if d < 2 else 4)
        if k <= 1:
            return str(r.randint(0, 9))
        if k <= 4:
            p = self.pick_path(ctx, ('int',))
            if p:
                return self.use(ctx, p)
            if ctx.loopvars:
                return ctx.loopvars[-1][0]
            return str(r.randint(0, 9))
        if k == 5 and ctx.loopvars:
            return self.ch(ctx.loopvars)[0]
        if k == 6:
            p = self.pick_path(ctx, ('ovec', 'vec', 'str', 'ustr'))
            if p:
                self.feat('attr_length')
                return "%s'Length" % self.use(ctx, p, deref=True)
        if k == 7:
            p = self.pick_path(ctx, ('onode', 'ovec', 'oleaf', 'node',
                                     'vec', 'leaf'), novar=True)
            if p:
                f = {'onode': 'Sz', 'node': 'Sz', 'ovec': 'Sum_V',
                     'vec': 'Sum_V', 'oleaf': 'Leaf_K', 'leaf': 'Leaf_K'}[p.ty]
                self.feat('helper_call_on_part')
                return '%s (%s)' % (f, self.use(ctx, p))
        if k == 8 and self.funcs:
            f = [x for x in self.funcs if x[2] == 'int' and x[0] != ctx.where
                 and self.callable_from(ctx, x[0])]
            if f:
                return self.call_text(ctx, self.ch(f), d + 1)
        if k == 9:
            self.feat('if_expr')
            return '(if %s then %s else %s)' % (
                self.cond(ctx, d + 1), self.int_expr(ctx, d + 1),
                self.int_expr(ctx, d + 1))
        if k == 10:
            self.feat('case_expr')
            return '(case (%s) mod 3 is when 0 => %s, when 1 => %s, ' \
                   'when others => %s)' % (
                       self.int_expr(ctx, d + 1), self.int_expr(ctx, d + 1),
                       self.int_expr(ctx, d + 1), self.int_expr(ctx, d + 1))
        if k == 11:
            self.feat('declare_expr')
            c = self.n('C')
            if r.random() < 0.08:
                p = self.pick_path(ctx, ('oleaf', 'onode'), novar=True)
                if p:
                    self.feat('declare_expr_opt_const')
                    t = p.ty
                    pt = self.use(ctx, p)
                    fn = 'Leaf_K' if t == 'oleaf' else 'Sz'
                    return '(declare %s : constant %s := %s; begin %s (%s))' \
                        % (c, ADA_T[t], pt, fn, c)
            return '(declare %s : constant Integer := %s; begin %s + %s)' % (
                c, self.int_expr(ctx, d + 1), c, self.int_expr(ctx, d + 1))
        if k == 12:
            return '((%s + %s) mod 1000)' % (self.int_expr(ctx, d + 1),
                                             self.int_expr(ctx, d + 1))
        if k == 13:
            return "Boolean'Pos (%s)" % self.cond(ctx, d + 1)
        if k == 14 and ctx.nuke_ok:
            self.feat('nuke_in_expr')
            return 'NukeF (%d)' % r.randint(1, len(self.nukes))
        if k == 15:
            p = self.pick_path(ctx, ('ovec', 'vec'), novar=True)
            if p:
                self.feat('quantified')
                e = self.n('E')
                return "Boolean'Pos (for %s %s of %s => %s > %d)" % (
                    self.ch(['all', 'some']), e, self.use(ctx, p, True), e,
                    r.randint(0, 5))
        if k == 16:
            p = self.pick_path(ctx, ('vrec',))
            if p:
                return "Kind'Pos (%s.D)" % self.use(ctx, p)
        return '(%s + %d) mod 1000' % (self.int_expr(ctx, d + 1),
                                       r.randint(1, 9)) if d < 2 \
            else str(r.randint(0, 9))

    def idx_expr(self, ctx, arrtext):
        """Index into vec text; may call a nuke function."""
        r = self.r
        if ctx.nuke_ok and r.random() < 0.15:
            self.feat('nuke_in_index')
            return 'NukeIdx (%d)' % r.randint(1, len(self.nukes))
        if r.random() < 0.15:
            fs = [x for x in self.funcs if x[2] == 'int' and
                  self.callable_from(ctx, x[0])]
            if fs:
                self.feat('call_in_index')
                return '1 + (abs (%s) mod 2)' % self.call_text(ctx, self.ch(fs), 2)
        return self.ch(["%s'First" % arrtext, "%s'Last" % arrtext, '1', '2'])

    def str_expr(self, ctx, d=0):
        r = self.r
        k = r.randint(0, 5)
        if k <= 1:
            return '"%s"' % ''.join(r.choice('abcdwxyz') for _ in range(4))
        if k <= 3:
            p = self.pick_path(ctx, ('str',))
            if p:
                return self.use(ctx, p)
        if k == 4:
            p = self.pick_path(ctx, ('str',))
            if p:
                self.feat('slice_concat')
                t = self.use(ctx, p)
                return 'Str4 (%s (3 .. 4) & %s (1 .. 2))' % (t, t)
        return 'Img4 (%s)' % self.int_expr(ctx, d + 1)

    def cond(self, ctx, d=0):
        r = self.r
        k = r.randint(0, 9 if d < 2 else 3)
        if k <= 1:
            return '%s %s %s' % (self.int_expr(ctx, d + 1),
                                 self.ch(['<', '>', '=', '/=', '<=']),
                                 self.int_expr(ctx, d + 1))
        if k <= 3:
            p = self.pick_path(ctx, OPTS)
            if p:
                self.feat('null_test')
                return '%s %s null' % (self.use(ctx, p),
                                       self.ch(['=', '/=']))
        if k == 4:
            self.feat('short_circuit')
            return '(%s) %s (%s)' % (self.cond(ctx, d + 1),
                                     self.ch(['and then', 'or else']),
                                     self.cond(ctx, d + 1))
        if k == 5:
            return 'not (%s)' % self.cond(ctx, d + 1)
        if k == 6:
            # deep equality between two values of the same type
            ty = self.ch(['leaf', 'node', 'vec', 'holder', 'vrec', 'arr'])
            a = self.pick_path(ctx, (ty, OPT_OF.get(ty, ty)))
            b = self.pick_path(ctx, (ty, OPT_OF.get(ty, ty)))
            if a and b and a.ty == b.ty:
                self.feat('deep_eq')
                return '%s %s %s' % (self.use(ctx, a), self.ch(['=', '/=']),
                                     self.use(ctx, b))
        if k == 7:
            self.feat('membership')
            return '%s in %d .. %d' % (self.int_expr(ctx, d + 1),
                                       r.randint(0, 3), r.randint(3, 9))
        if k == 8 and self.funcs:
            fs = [x for x in self.funcs if x[2] == 'bool' and
                  self.callable_from(ctx, x[0])]
            if fs:
                return self.call_text(ctx, self.ch(fs), d + 1)
        if k == 9 and ctx.nuke_ok:
            self.feat('nuke_in_cond')
            return 'NukeB (%d)' % r.randint(1, len(self.nukes))
        return 'True' if r.random() < 0.5 else '%s > 3' % self.int_expr(ctx, d + 1)

    def leaf_agg(self, ctx, d):
        k = self.r.randint(0, 3)
        if k == 0:
            return "Leaf'(others => <>)"
        extra = ''
        if self.ctl:
            extra = self.ch([', P => <>', ', others => <>'])
        return "Leaf'(K => %s, S => %s%s)" % (self.int_expr(ctx, d + 1),
                                               self.str_expr(ctx, d + 1), extra)

    def vec_agg(self, ctx, d):
        k = self.r.randint(0, 3)
        if k == 0:
            return "Vec'(1 .. %d => %s)" % (self.r.randint(0, 5),
                                            self.int_expr(ctx, d + 1))
        if k == 1:
            return "Vec'(%s)" % ', '.join(self.int_expr(ctx, d + 1)
                                          for _ in range(self.r.randint(2, 4)))
        if k == 2:
            return "Mk_Vec (%d, %s)" % (self.r.randint(0, 5),
                                        self.int_expr(ctx, d + 1))
        self.feat('iterated_agg')
        e = self.n('J')
        return "Vec'(for %s in 1 .. %d => %s * 2)" % (e, self.r.randint(1, 4), e)

    def value(self, ctx, ty, d=0):
        """Expression of type ty (value context)."""
        r = self.r
        if ty == 'int':
            return self.int_expr(ctx, d)
        if ty == 'str':
            return self.str_expr(ctx, d)
        if ty == 'ustr':
            k = r.randint(0, 2)
            if k == 0:
                p = self.pick_path(ctx, ('str', 'ustr'))
                if p:
                    return self.use(ctx, p)
            if k == 1:
                p = self.pick_path(ctx, ('str',))
                if p:
                    self.feat('slice_actual')
                    return '%s (2 .. 3)' % self.use(ctx, p)
            return self.str_expr(ctx, d)
        if ty == 'bool':
            return self.cond(ctx, d)
        base = BASE_OF.get(ty, ty)
        isopt = ty in OPTS
        # name of an existing object (copy)
        if r.random() < 0.45 and d < 3:
            cands = (base, OPT_OF[base]) if base in OPT_OF else (base,)
            p = self.pick_path(ctx, cands)
            if p:
                if base == 'vec' and r.random() < 0.3:
                    t = self.use(ctx, p, deref=True)
                    self.feat('slice_value')
                    return "%s (%s'First .. %s'Last - 1)" % (t, t, t)
                return self.use(ctx, p, deref=(not isopt))
        if isopt and r.random() < 0.2:
            return 'null'
        if r.random() < 0.15:
            fs = [x for x in self.funcs if x[2] in (base, OPT_OF.get(base))
                  and self.callable_from(ctx, x[0])
                  and (isopt or x[2] == base)]
            if fs:
                self.feat('func_result_value')
                return self.call_text(ctx, self.ch(fs), d + 1)
        if base == 'leaf':
            if r.random() < 0.2 and d < 2:
                p = self.pick_path(ctx, ('leaf', 'oleaf'))
                if p:
                    self.feat('delta_agg')
                    return '(%s with delta K => %s)' % (
                        self.use(ctx, p, True), self.int_expr(ctx, d + 1)) \
                        if p.ty == 'leaf' else \
                        "(Leaf'(%s) with delta K => %s)" % (
                        self.use(ctx, p, True), self.int_expr(ctx, d + 1))
            return self.leaf_agg(ctx, d)
        if base == 'vec':
            if r.random() < 0.15 and d < 2:
                p = self.pick_path(ctx, ('vec', 'ovec'))
                if p:
                    self.feat('concat')
                    t = self.use(ctx, p, True)
                    if p.ty == 'ovec':
                        t = "Vec'(%s)" % t
                    return '%s & %s' % (t, self.int_expr(ctx, d + 1))
            return self.vec_agg(ctx, d)
        if base == 'node':
            if r.random() < 0.3:
                return 'Mk_Tree (%d, %s)' % (r.randint(0, 3),
                                             self.int_expr(ctx, d + 1))
            if d >= 2:
                return "Node'(K => %s, others => <>)" % self.int_expr(ctx, d + 1)
            return "Node'(K => %s, L => %s, Left => %s, Right => %s)" % (
                self.int_expr(ctx, d + 1), self.value(ctx, 'oleaf', d + 1),
                self.value(ctx, 'onode', d + 1), self.ch(
                    ['null', '<>', 'Mk_Tree (1, 5)']))
        if base == 'vrec':
            k = r.randint(0, 2)
            if k == 0:
                return "VRec'(D => KA, K => %s, Ov => %s)" % (
                    self.int_expr(ctx, d + 1), self.value(ctx, 'oleaf', d + 1))
            if k == 1:
                return "VRec'(D => KB, K => %s, Vv => %s)" % (
                    self.int_expr(ctx, d + 1), self.value(ctx, 'ovec', d + 1))
            return "VRec'(D => KC, K => %s)" % self.int_expr(ctx, d + 1)
        if base == 'arr':
            k = r.randint(0, 3)
            if k == 0:
                return '(others => null)'
            if k == 1:
                return "Arr'(1 => %s, others => %s)" % (
                    self.value(ctx, 'oleaf', d + 1),
                    self.ch(['null', "Leaf'(K => 7, S => \"arra\", others => <>)"]))
            if k == 2:
                self.feat('iterated_agg')
                j = self.n('J')
                return "Arr'(for %s in Arr'Range => Leaf'(K => %s, others => <>))" % (j, j)
            p = self.pick_path(ctx, ('arr',))
            if p:
                self.feat('delta_agg_arr')
                return '(%s with delta 1 => %s)' % (self.use(ctx, p),
                                                    self.value(ctx, 'oleaf', d + 1))
            return '(others => null)'
        if base == 'holder':
            if d >= 2 or r.random() < 0.25:
                return "Holder'(others => <>)"
            if r.random() < 0.2:
                p = self.pick_path(ctx, ('holder', 'oholder'))
                if p:
                    self.feat('delta_agg_holder')
                    return "(%s with delta Cnt => %s, T => %s)" % (
                        self.use(ctx, p, True) if p.ty == 'holder' else
                        "Holder'(%s)" % self.use(ctx, p, True),
                        self.int_expr(ctx, d + 1), self.value(ctx, 'onode', d + 1))
            return ("Holder'(Cnt => %s, Items => %s, V => %s, T => %s, "
                    "R => %s, S => %s)") % (
                self.int_expr(ctx, d + 1), self.value(ctx, 'arr', d + 1),
                self.value(ctx, 'ovec', d + 1), self.value(ctx, 'onode', d + 1),
                self.value(ctx, 'vrec', d + 1), self.str_expr(ctx, d + 1))
        raise ValueError(ty)

    # ---------------------------------------------------------- calls
    def callable_from(self, ctx, name):
        # only subprograms declared before the current one (no recursion),
        # main body may call everything
        order = [x[0] for x in self.funcs] + [x[0] for x in self.procs]
        if ctx.where == 'main':
            return True
        if ctx.where not in order or name not in order:
            return False
        return order.index(name) < order.index(ctx.where)

    def actual(self, ctx, mode, ty, used_roots, d):
        if mode == 'in':
            old = getattr(ctx, 'in_actual', False)
            ctx.in_actual = True
            try:
                return self.value(ctx, ty, d)
            finally:
                ctx.in_actual = old
        # in out / out: a variable of the type (or deref of an optional)
        tys = (ty,)
        if ty in OPT_OF and self.p(0.5):
            tys = (ty, OPT_OF[ty])
        if ty == 'ustr':
            tys = ('str', 'ustr')
        cands = [p for p in self.all_paths(ctx) if p.ty in tys and p.mutable
                 and (ctx.wglob or not p.root.glob)
                 and (self.nuke or (p.root.name not in ctx.frozen and
                                    not self.param_may_alias_frozen(ctx, p)))]
        if not self.allow_known or self.p(0.9):
            cands = [p for p in cands if p.root.name not in used_roots]
        if self.p(0.9):
            cands = [p for p in cands if '.Vv' not in p.text and
                     '.Ov' not in p.text]
        if not cands:
            return None
        w = [(1 + (3 if c.optpart else 0) + min(c.depth, 2)) /
             (1 + len(c.guards)) for c in cands]
        p = self.r.choices(cands, weights=w)[0]
        used_roots.add(p.root.name)
        #  A formal parameter may denote a global object (P2 (G)), and a
        #  global may be denoted by a formal: in a program without nuke,
        #  the other actuals of the call then avoid all of them, otherwise
        #  the call itself interferes (seed 570214: A1 := ... in P1, A1
        #  being G.V through the in out formal A0 of P2 (G), while the in
        #  actual G.V (...) is passed by reference)
        if not self.nuke and (p.root.glob or p.root.kind == 'param'):
            used_roots.update(r.name for r in ctx.roots
                              if r.glob or r.kind == 'param')
        t = self.use(ctx, p, deref=(p.ty != ty))
        if ty == 'ustr' and p.ty == 'str' and self.p(0.4):
            self.feat('slice_inout_actual')
            return '%s (%d .. %d)' % (t, self.r.randint(1, 2), self.r.randint(2, 4))
        if ty == 'vec' and self.p(0.3):
            self.feat('slice_inout_actual')
            return "%s (%s'First .. %s'Last)" % (t, t, t)
        return t

    def call_text(self, ctx, sub, d=0):
        name, params = sub[0], sub[1]
        used = set()
        acts = []
        # first the writable actuals (so that their roots are reserved)
        tmp = {}
        for i, (m, t) in enumerate(params):
            if m != 'in':
                a = self.actual(ctx, m, t, used, d)
                if a is None:
                    return None
                tmp[i] = a
        for i, (m, t) in enumerate(params):
            if m == 'in':
                if ctx.nuke_ok and self.p(0.08):
                    self.feat('nuke_actual')
                    tmp[i] = {'int': 'NukeF (%d)' % self.r.randint(1, len(self.nukes))}.get(
                        t, self.actual(ctx, m, t, used, d))
                else:
                    if not self.allow_known or self.p(0.9):
                        ctx.avoid_roots = used
                    tmp[i] = self.actual(ctx, m, t, used, d)
                    ctx.avoid_roots = set()
        acts = [tmp[i] for i in range(len(params))]
        if not acts:
            return name
        return '%s (%s)' % (name, ', '.join(acts))

    # ---------------------------------------------------------- statements
    def wrap(self, ctx, body, removable=True):
        """Wrap statement lines with the guards collected in ctx."""
        guards = ctx.guards
        ctx.guards = []
        lines = body
        if guards and not self.p(0.07):
            self.feat('guarded')
            g = ' and then '.join('(%s)' % x for x in guards) \
                if len(guards) > 1 else guards[0]
            lines = ['if %s then' % g] + ind(body) + ['end if;']
        if removable:
            self.spans += 1
            lines = [('B',)] + lines + [('E',)]
        return lines

    def stmt(self, ctx):
        r = self.r
        ctx.guards = []
        ctx._cache = None
        kinds = [('trace', 8), ('asg_int', 8), ('asg_str', 3),
                 ('asg_opt', 10), ('asg_comp', 6), ('call', 12),
                 ('if', 6), ('case', 3), ('for', 4), ('for_of', 5),
                 ('while', 2), ('block', 3), ('nuke', 6 if ctx.nuke_ok else 0),
                 ('return', 2 if ctx.where != 'main' and not ctx.in_func else 0),
                 ('hook', 2 if ctx.nuke_ok and self.ctl else 0),
                 ('fault', 1 if self.ctl and ctx.where == 'main' else 0),
                 ('dump', 3), ('swap', 2), ('move', 5),
                 ('declx', 3), ('fpread', 3), ('tgtname', 2), ('lib', 3),
                 ('condcall', 3), ('contract', 2), ('generic', 1),
                 ('genopt', 4 if ctx.where == 'main' else 0),
                 ('interfere', (14 if ctx.where == 'main' else 6) if ctx.nuke_ok else 0)]
        if ctx.depth >= 2:
            kinds = [(k, w) for k, w in kinds if k not in
                     ('if', 'case', 'for', 'for_of', 'while', 'block')]
        k = r.choices([k for k, _ in kinds], weights=[w for _, w in kinds])[0]
        out = getattr(self, 'st_' + k)(ctx)
        if out is None:
            ctx.guards = []
            return self.wrap(ctx, ['Tr ("%s");' % self.n('t')])
        return out

    def st_trace(self, ctx):
        e = self.int_expr(ctx)
        return self.wrap(ctx, ['Tr ("%s" & Img (%s));' % (self.n('v'), e)])

    def st_dump(self, ctx):
        p = self.pick_path(ctx, ('oholder', 'holder', 'onode', 'node', 'oleaf',
                                 'leaf', 'ovec', 'vec', 'vrec', 'arr', 'str'), novar=True)
        if not p:
            return None
        f = {'oholder': 'Img_H', 'holder': 'Img_H', 'onode': 'Img_T',
             'node': 'Img_T', 'oleaf': 'Img_L', 'leaf': 'Img_L',
             'ovec': 'Img_V', 'vec': 'Img_V', 'vrec': 'Img_R', 'arr': 'Img_A',
             'str': ''}[p.ty]
        t = self.use(ctx, p)
        return self.wrap(ctx, ['Tr ("%s " & %s (%s));' % (self.n('d'), f, t)])

    def st_asg_int(self, ctx):
        p = self.pick_path(ctx, ('int',), mutable=True)
        if not p:
            return None
        t = self.use(ctx, p)
        e = self.int_expr(ctx)
        return self.wrap(ctx, ['%s := (%s) mod 1000;' % (t, e)])

    def st_asg_str(self, ctx):
        p = self.pick_path(ctx, ('str',), mutable=True)
        if not p:
            return None
        t = self.use(ctx, p)
        if self.p(0.3):
            self.feat('slice_target')
            e = self.str_expr(ctx)
            q = "Str4'" if e.startswith('"') else 'Str4 '
            return self.wrap(ctx, ['%s (2 .. 3) := %s(%s) (1 .. 2);' % (
                t, q, e)])
        return self.wrap(ctx, ['%s := %s;' % (t, self.str_expr(ctx))])

    def st_asg_opt(self, ctx):
        r = self.r
        p = self.pick_path(ctx, OPTS + ('leaf', 'node', 'holder', 'vrec', 'arr'),
                           mutable=True)
        if not p:
            return None
        t = self.use(ctx, p)
        base = BASE_OF.get(p.ty, p.ty)
        k = r.randint(0, 9)
        if p.ty in OPTS and k <= 1:
            self.feat('asg_null')
            return self.wrap(ctx, ['%s := null;' % t])
        if k <= 4:
            # copy from another (possibly overlapping) object
            cands = (base, OPT_OF[base]) if base in OPT_OF else (base,)
            q = self.pick_path(ctx, cands)
            if q:
                plain_target = p.root.kind == 'param' or p.root.ty not in OPTS
                if q.text.startswith(t) and q.text != t:
                    if plain_target and not self.allow_known:
                        q = None
                    else:
                        self.feat('asg_from_own_part')
                if q:
                    self.feat('asg_copy')
                    src = self.use(ctx, q, deref=(p.ty not in OPTS))
                    return self.wrap(ctx, ['%s := %s;' % (t, src)])
        if p.ty == 'onode' and k == 5 and self.p(0.5):
            self.feat('target_name')
            return self.wrap(ctx, ['if @ /= null then %s := @.Left; end if;'
                                   % t] if False else
                             ['%s := (if %s = null then null else Node\'(K => 1, Left => @, others => <>));' % (t, t)])
        v = self.value(ctx, p.ty)
        if p.ty in OPTS or base != p.ty:
            self.feat('asg_value')
        return self.wrap(ctx, ['%s := %s;' % (t, v)])

    def st_asg_comp(self, ctx):
        # assignment of a component / element (incl. delta aggregate)
        p = self.pick_path(ctx, ('oleaf', 'leaf'), mutable=True)
        if not p:
            return None
        t = self.use(ctx, p, deref=True)
        k = self.r.randint(0, 2)
        if k == 0:
            self.feat('delta_inplace')
            return self.wrap(ctx, ['%s := (%s with delta K => %s);' % (
                t, "Leaf'(%s)" % t if p.ty == 'oleaf' else t,
                self.int_expr(ctx))])
        if k == 1:
            return self.wrap(ctx, ['%s.K := (%s.K + %s) mod 1000;' % (
                t, t, self.int_expr(ctx))])
        q = self.pick_path(ctx, ('ovec', 'vec'), mutable=True)
        if not q:
            return None
        qt = self.use(ctx, q, deref=True)
        i = self.idx_expr(ctx, qt)
        return self.wrap(ctx, ['%s (%s) := (%s) mod 1000;' % (
            qt, i, self.int_expr(ctx))] if self.p(0.7) else
            ['%s (%s) := %s.K;' % (qt, i, t)])

    # --------------------------------------------------- review 8 templates
    def safe_int_call(self, ctx):
        """A call of a function that returns an Integer: NukeF in a nuke
        program (interference), a read-only helper otherwise."""
        if ctx.nuke_ok and self.p(0.6):
            self.feat('call_nukef')
            return 'NukeF (%d)' % self.r.randint(1, len(self.nukes))
        return self.ch(['Sz (GT)', 'Leaf_K (GL)', 'Sum_V (GV)'])

    def st_declx(self, ctx):
        """Declare expression with constants of an optional type (review 7
        d23, review 8 dx4): the constants own copies."""
        p = self.pick_path(ctx, ('oleaf',))
        q = self.pick_path(ctx, ('onode',))
        t = self.pick_path(ctx, ('int',), mutable=True)
        if not p or not t:
            return None
        tt = self.use(ctx, t)
        pt = self.use(ctx, p)
        c1, c2 = self.n('C'), self.n('C')
        k = self.r.randint(0, 3)
        self.feat('declx_opt_const')
        if k == 0:
            e = '(declare %s : constant OLeaf := %s; begin (if %s = null then -1 else %s.K))' % (
                c1, pt, c1, c1)
        elif k == 1 and q:
            qt = self.use(ctx, q)
            self.feat('declx_opt_const_chain')
            e = ('(declare %s : constant Tree := %s; %s : constant OLeaf := '
                 '(if %s = null then null else %s.L); begin Leaf_K (%s) + %s)') % (
                c1, qt, c2, c1, c1, c2, self.safe_int_call(ctx))
        elif k == 2:
            self.feat('declx_opt_const_call')
            e = '(declare %s : constant OLeaf := %s; begin Leaf_K (%s) + %s)' % (
                c1, pt, c1, self.safe_int_call(ctx))
        else:
            #  (a declare expression in a component of an aggregate crashes
            #  gigi, trans.cc:8764, also without optional objects: not
            #  generated)
            self.feat('declx_opt_value')
            e = '(Leaf_K ((declare %s : constant OLeaf := %s; begin %s)) + %s)' % (
                c1, pt, c1, self.safe_int_call(ctx))
        return self.wrap(ctx, ['%s := (%s) mod 1000;' % (tt, e)])

    def st_fpread(self, ctx):
        """An elementary value read from an optional and an operand of the
        same expression that calls a function (review 8 FP3, finding 1)."""
        p = self.pick_path(ctx, ('oleaf', 'leaf'))
        t = self.pick_path(ctx, ('int',), mutable=True)
        if not p or not t:
            return None
        tt = self.use(ctx, t)
        pt = self.use(ctx, p, deref=True)
        c = self.safe_int_call(ctx)
        k = self.r.randint(0, 3)
        self.feat('fpread_' + str(k))
        if k == 0:
            e = '%s.K + %s' % (pt, c)
        elif k == 1:
            e = '%s + %s.K' % (c, pt)
        elif k == 2:
            e = '(if %s.K > 0 then 1 else 2) + %s' % (pt, c)
        else:
            e = '(case %s.K mod 3 is when 0 => 1, when others => 2) * %s' % (pt, c)
        return self.wrap(ctx, ['%s := (%s) mod 1000;' % (tt, e)])

    def st_tgtname(self, ctx):
        """Target name of an assignment to a part of an optional."""
        if self.p(0.35):
            #  An element of a vector, indexed by an expression that may
            #  call a function (NukeIdx in a nuke program: evaluated once,
            #  before the source, RM 5.2.1(7/5); review 11)
            q = self.pick_path(ctx, ('ovec', 'vec'), mutable=True)
            if q:
                qt = self.use(ctx, q, deref=True)
                self.feat('target_name_index')
                return self.wrap(ctx, ['%s (%s) := (@ + %s) mod 1000;' % (
                    qt, self.idx_expr(ctx, qt), self.safe_int_call(ctx))])
        p = self.pick_path(ctx, ('oleaf', 'leaf'), mutable=True)
        if not p:
            return None
        pt = self.use(ctx, p, deref=True)
        self.feat('target_name_call')
        return self.wrap(ctx, ['%s.K := (@ + %s) mod 1000;' % (
            pt, self.safe_int_call(ctx))])

    def st_condcall(self, ctx):
        """A read in the left operand of a short circuit, a call in the
        right operand (sequenced: no interference, no Program_Error)."""
        p = self.pick_path(ctx, ('oleaf', 'leaf'))
        if not p:
            return None
        pt = self.use(ctx, p, deref=True)
        if ctx.nuke_ok and self.p(0.5):
            c = 'NukeB (%d)' % self.r.randint(1, len(self.nukes))
        else:
            c = 'Sz (GT) >= 0'
        self.feat('cond_then_call')
        op = self.ch(['and then', 'or else'])
        return self.wrap(ctx, ['if %s.K > 0 %s %s then' % (pt, op, c),
                               '   Tr ("%s");' % self.n('cc'), 'end if;'])

    def st_contract(self, ctx):
        """Calls of subprograms with contracts and predicates on optional
        objects (checked under -gnata)."""
        p = self.pick_path(ctx, ('oleaf',))
        if not p:
            return None
        pt = self.use(ctx, p)
        self.feat('contract_call')
        return self.wrap(ctx, ['Chk_Pre (%s);' % pt,
                               'Tr ("%s" & Img (Chk_Post (%s)));' % (
                                   self.n('ct'), pt)])

    def st_lib(self, ctx):
        """Statements on the optional object of the library package (multi-
        unit programs): reads with read-only calls, replacements, and in
        nuke programs reads with a call that replaces the object."""
        if not self.multi:
            return None
        L = self.lib
        k = self.r.randint(0, 7)
        self.feat('lib_' + str(k))
        ri = self.r.randint
        if k == 5:
            #  null or of a type of the library package, declared in the
            #  client, passed to it and compared with a value (step 3.4)
            return self.wrap(ctx, [
                'declare',
                '   P : null or %s.LPlain;' % L,
                'begin',
                '   if %s then' % self.cond(ctx),
                '      P := %s.LPlain\'(K => %d, S => "abc");' % (L, ri(0, 3)),
                '   end if;',
                '   Tr ("lp" & Boolean\'Image (%s.Same (P, %s.LPlain\'(K => %d, S => "abc")))'
                % (L, L, ri(0, 3)),
                '       & Img (%s.Len (%s.Name (%d))));' % (L, L, ri(0, 99)),
                'end;'])
        if k == 6:
            #  null or String of the library package, updated by it
            return self.wrap(ctx, [
                '%s.Grow (%s.GS, %d);' % (L, L, ri(0, 99)),
                'Tr ("lg" & Img (%s.Len (%s.GS)));' % (L, L)])
        if k == 7:
            #  null or String in the client, values from and to the
            #  library package: copies, equality, concatenation
            return self.wrap(ctx, [
                'declare',
                '   S : null or String := %s.Name (%d);' % (L, ri(0, 99)),
                '   T : null or String := S;',
                'begin',
                '   %s.Grow (T, %d);' % (L, ri(0, 99)),
                '   Tr ("ls" & Img (%s.Len (S)) & Img (%s.Len (T))'
                ' & Boolean\'Image (S = T));' % (L, L),
                '   if T /= null then',
                '      Tr ("lt" & T);',
                '   end if;',
                'end;'])
        if k == 0:
            return self.wrap(ctx, ['if %s.G /= null then' % L,
                                   '   %s.G.K := (%s.G.K + %s.Get) mod 1000;' % (L, L, L),
                                   'end if;'])
        if k == 1:
            return self.wrap(ctx, ['%s.Replace (%d);' % (L, self.r.randint(0, 99))])
        if k == 2:
            return self.wrap(ctx, ['Tr ("lb" & Img (%s.Bump (%s.G)));' % (L, L)])
        if k == 3 and ctx.nuke_ok:
            #  the call replaces the object whose component is read: the
            #  value read is a by-copy Integer (captured before the call) or
            #  the check reports the interference
            return self.wrap(ctx, ['if %s.G /= null then' % L,
                                   '   Tr ("ln" & Img (%s.G.K + %s.Replace_F (%d)));'
                                   % (L, L, self.r.randint(0, 99)),
                                   'end if;'])
        return self.wrap(ctx, ['%s.Kill;' % L, '%s.Replace (%d);' % (L, self.r.randint(0, 99))])

    def lib_units(self):
        """Spec and body of the library package (multi-unit programs)."""
        L = self.lib
        spec = ['package %s is' % L,
                '   type LRec is record',
                '      K : Integer := 0;',
                '      S : String (1 .. 4) := "lrec";',
                '   end record;',
                '   subtype OLRec is null or LRec;',
                '   G : OLRec := LRec\'(K => 1, others => <>);',
                '   procedure Kill;',
                '   procedure Replace (K : Integer);',
                '   function Replace_F (K : Integer) return Integer;',
                '   function Get return Integer;',
                '   function Bump (X : in out OLRec) return Integer;',
                '   --  null or of types of other units (step 3.4)',
                '   type LPlain is record',
                '      K : Integer := 0;',
                '      S : String (1 .. 3) := "lpl";',
                '   end record;',
                '   GS : null or String := "gs";',
                '   function Name (K : Integer) return null or String;',
                '   procedure Grow (S : in out null or String; K : Integer);',
                '   function Same (A : null or LPlain; B : LPlain) return Boolean;',
                '   function Len (S : null or String) return Integer;',
                'end %s;' % L]
        body = ['package body %s is' % L,
                '   procedure Kill is',
                '   begin',
                '      G := null;',
                '   end Kill;',
                '   procedure Replace (K : Integer) is',
                '   begin',
                '      G := LRec\'(K => K, S => "repl");',
                '   end Replace;',
                '   function Replace_F (K : Integer) return Integer is',
                '   begin',
                '      Replace (K);',
                '      return K;',
                '   end Replace_F;',
                '   function Get return Integer is (if G = null then -1 else G.K);',
                '   function Bump (X : in out OLRec) return Integer is',
                '   begin',
                '      if X = null then',
                '         return -1;',
                '      end if;',
                '      X.K := (X.K + 1) mod 1000;',
                '      return X.K;',
                '   end Bump;',
                '   function Name (K : Integer) return null or String is',
                '   begin',
                '      if K mod 3 = 0 then',
                '         return null;',
                '      end if;',
                '      return "n" & Integer\'Image (K mod 100);',
                '   end Name;',
                '   procedure Grow (S : in out null or String; K : Integer) is',
                '   begin',
                '      if S = null then',
                '         S := "g";',
                '      elsif S\'Length < 12 then',
                '         S := S & Character\'Val (97 + K mod 26);',
                '      else',
                '         S := S (S\'First .. S\'First + 1);',
                '      end if;',
                '   end Grow;',
                '   function Same (A : null or LPlain; B : LPlain) return Boolean is',
                '     (A = B);',
                '   function Len (S : null or String) return Integer is',
                '     (if S = null then -1 else S\'Length);',
                'end %s;' % L]
        return '\n'.join(spec) + '\n', '\n'.join(body) + '\n'

    def st_genopt(self, ctx):
        """Null or a formal type: the instances of G_Opt for Leaf, for
        Unbounded_String and (ctl) for the tagged controlled Pay.Ctl. Null
        or E in the instance for Leaf is OLeaf: values pass both ways."""
        if ctx.where != 'main':
            return None
        r = self.r
        k = r.randint(0, 7)
        if k == 0:
            self.feat('genopt_push_leaf')
            return self.wrap(ctx, ['GO_Leaf.Push (GOL, %s);'
                                   % self.value(ctx, 'leaf', 1)])
        if k == 1:
            self.feat('genopt_push_private')
            return self.wrap(ctx, [
                'GO_U.Push (GOU, Ada.Strings.Unbounded.To_Unbounded_String '
                '("%s"));' % self.ch(['u', 'vw', 'xyz', ''])])
        if k == 2:
            self.feat('genopt_rev')
            return self.wrap(ctx, ['GO_Leaf.Rev (GOL);', 'GO_U.Rev (GOU);']
                             + (['GO_C.Rev (GOC);'] if self.ctl else []))
        if k == 3:
            self.feat('genopt_image')
            return self.wrap(ctx, [
                'Tr ("go " & GO_Leaf.Image (GOL) & " " & GO_U.Image (GOU)'
                + (' & " " & GO_C.Image (GOC));' if self.ctl else ');')])
        if k == 4:
            t = self.pick_path(ctx, ('oleaf',), mutable=True, novar=True)
            if not t:
                return None
            self.feat('genopt_identity_out')
            return self.wrap(ctx, ['if GOL /= null then',
                                   '   %s := GOL.V;' % self.use(ctx, t),
                                   'end if;'])
        if k == 5:
            self.feat('genopt_identity_in')
            return self.wrap(ctx, ['if GOL /= null then',
                                   '   GOL.V := %s;' % self.value(ctx, 'oleaf', 1),
                                   'end if;'])
        if k == 6 and self.ctl:
            self.feat('genopt_push_tagged_ctl')
            return self.wrap(ctx, [
                'GO_C.Push (GOC, (Ada.Finalization.Controlled with Id => %d, '
                'Magic => 16#C0FFEE#));' % r.randint(1, 99)])
        self.feat('genopt_clear')
        return self.wrap(ctx, ['if GO_Leaf.Count (GOL) + GO_U.Count (GOU) > 6 then',
                               '   GOL := null;', '   GOU := null;',
                               'end if;'] + (['GOC := null;'] if self.ctl else []))

    def st_generic(self, ctx):
        """Instances of a generic whose body uses a global optional."""
        self.feat('generic_outside_optional')
        if ctx.nuke_ok and self.p(0.5):
            return self.wrap(ctx, ['Use_G2 ("%s");' % self.n('g')])
        return self.wrap(ctx, ['Use_G1 ("%s");' % self.n('g')])

    def st_swap(self, ctx):
        # Y := X; X := ...; with a temporary of an optional type
        ty = self.ch(OPTS)
        p = self.pick_path(ctx, (ty,), mutable=True)
        q = self.pick_path(ctx, (ty,), mutable=True)
        if not p or not q or p.text == q.text:
            return None
        if p.text.startswith(q.text) or q.text.startswith(p.text):
            if not self.allow_known:
                return None
        a, b = self.use(ctx, p), self.use(ctx, q)
        tmp = self.n('Tmp')
        self.feat('swap_block')
        return self.wrap(ctx, ['declare', '   %s : %s := %s;' % (tmp, ADA_T[ty], a),
                               'begin', '   %s := %s;' % (a, b),
                               '   %s := %s;' % (b, tmp), 'end;'])

    def move_source(self, ctx, tys):
        """A variable of an optional type of tys whose value is moved
        (attribute Move, AI22-0164-3), not a component of a variant (a
        mutable discriminant: rejected). Its root (and in a no-nuke program,
        if it is a global or a formal, every global and formal, which may
        denote it) is then avoided by the rest of the statement: a read of
        the moved object in the same statement would fail with the check on
        and read a null pointer with -gnatp."""
        p = self.pick_path(ctx, tys, mutable=True, novar=True)
        if not p:
            return None, None
        avoid = {p.root.name}
        if not self.nuke and (p.root.glob or p.root.kind == 'param'):
            avoid |= {v.name for v in ctx.roots
                      if v.glob or v.kind == 'param'}
        return p, avoid

    def st_move(self, ctx):
        """Attribute Move: into another object or component, a component of
        an aggregate, an actual of mode in, a declaration, a conditional
        expression, or the object itself."""
        r = self.r
        src, avoid = self.move_source(ctx, OPTS)
        if not src:
            return None
        ty = src.ty
        s = self.use(ctx, src) + "'Move"
        old = getattr(ctx, 'avoid_roots', None)
        ctx.avoid_roots = set(old or ()) | avoid
        ctx._cache = None
        try:
            k = r.randint(0, 7)
            if k == 7 and ty == 'ovec' and self.nuke:
                # a loop over the elements of the moved object that moves
                # it (into a local) at its first iteration: the block is
                # pinned by the loop, so the move raises Program_Error
                # before anything changes (the source keeps its block, the
                # local stays null); then moved into the local after the
                # loop and back. Only in nuke programs: the -gnatp and
                # suppressed builds, not compared there, make the move.
                nm = self.n('M')
                e = self.n('E')
                acc = self.n('S')
                self.feat('move_iterated')
                return self.wrap(ctx, [
                    'declare',
                    '   %s : OVec;' % nm,
                    '   %s : Integer := 0;' % acc,
                    'begin',
                    '   if %s /= null then' % s[:-5],
                    '      begin',
                    '         for %s of %s loop' % (e, s[:-5]),
                    '            if %s = null then' % nm,
                    '               %s := %s;' % (nm, s),
                    '            end if;',
                    '            %s := (%s + %s mod 1000) mod 1000;'
                    % (acc, acc, e),
                    '         end loop;',
                    '      exception',
                    '         when Program_Error =>',
                    '            Tr ("%sPE" & Boolean\'Image (%s = null)'
                    % (nm, s[:-5]),
                    '                & Boolean\'Image (%s = null));' % nm,
                    '      end;',
                    '      if %s = null then' % nm,
                    '         %s := %s;' % (nm, s),
                    '      end if;',
                    '      Tr ("%s" & Img (%s) & Boolean\'Image (%s = null));'
                    % (nm, acc, s[:-5]),
                    '      %s := %s\'Move;' % (s[:-5], nm),
                    '   end if;',
                    'end;'])
            if k == 0 and self.p(0.3):
                self.feat('move_self')
                return self.wrap(ctx, ['%s := %s;' % (s[:-5], s)])
            if k <= 1:
                t = self.pick_path(ctx, (ty,), mutable=True, novar=True)
                if not t:
                    return None
                self.feat('move_asg')
                return self.wrap(ctx, ['%s := %s;' % (self.use(ctx, t), s)])
            if k == 2 and ty in ('oleaf', 'onode'):
                t = self.pick_path(ctx, ('onode', 'node'), mutable=True,
                                   novar=True)
                if not t:
                    return None
                comps = {'K': self.int_expr(ctx, 1),
                         'L': self.value(ctx, 'oleaf', 2),
                         'Left': self.value(ctx, 'onode', 2),
                         'Right': self.ch(['null', 'Mk_Tree (1, 5)'])}
                comps['L' if ty == 'oleaf' else self.ch(['Left', 'Right'])] = s
                self.feat('move_aggregate')
                return self.wrap(ctx, ["%s := Node'(%s);" % (
                    self.use(ctx, t), ', '.join(
                        '%s => %s' % (c, comps[c])
                        for c in ('K', 'L', 'Left', 'Right')))])
            if k == 3:
                subs = [x for x in self.procs if x[0] != ctx.where
                        and self.callable_from(ctx, x[0])
                        and ('in', ty) in x[1]]
                if not subs:
                    return None
                name, params = self.ch(subs)
                used = set(avoid)
                acts = []
                moved = False
                for m, t in params:
                    if m == 'in' and t == ty and not moved:
                        acts.append(s)
                        moved = True
                        continue
                    a = self.actual(ctx, m, t, used, 1)
                    if a is None:
                        return None
                    acts.append(a)
                self.feat('move_actual')
                return self.wrap(ctx, ['%s (%s);' % (name, ', '.join(acts))])
            if k == 4:
                nm = self.n('M')
                self.feat('move_decl')
                return self.wrap(ctx, [
                    'declare',
                    '   %s : %s := %s;' % (nm, ADA_T[ty], s),
                    'begin',
                    '   Tr ("%s" & Boolean\'Image (%s = null));' % (nm, nm),
                    'end;'])
            if k == 5:
                t = self.pick_path(ctx, (ty,), mutable=True, novar=True)
                if not t:
                    return None
                tt = self.use(ctx, t)
                c = self.cond(ctx)
                self.feat('move_cond')
                if self.p(0.5):
                    e = '(if %s then %s else null)' % (c, s)
                else:
                    src2, avoid2 = self.move_source(ctx, (ty,))
                    if not src2 or src2.root.name == t.root.name:
                        return None
                    e = "(if %s then %s else %s'Move)" % (
                        c, s, self.use(ctx, src2))
                return self.wrap(ctx, ['%s := %s;' % (tt, e)])
            # a chain of moves through a temporary (rotation)
            t = self.pick_path(ctx, (ty,), mutable=True, novar=True)
            if not t:
                return None
            tt = self.use(ctx, t)
            nm = self.n('M')
            self.feat('move_rotate')
            return self.wrap(ctx, [
                'declare',
                '   %s : %s := %s;' % (nm, ADA_T[ty], s),
                'begin',
                '   %s := %s\'Move;' % (s[:-5], tt),
                '   %s := %s\'Move;' % (tt, nm),
                'end;'])
        finally:
            ctx.avoid_roots = old
            ctx._cache = None

    def st_call(self, ctx):
        subs = [s for s in self.procs if s[0] != ctx.where and
                self.callable_from(ctx, s[0])]
        if not subs:
            return None
        c = self.call_text(ctx, self.ch(subs))
        if c is None:
            return None
        return self.wrap(ctx, [c + ';'])

    def st_nuke(self, ctx):
        self.feat('nuke_stmt')
        return self.wrap(ctx, ['Nuke_%d;' % self.r.randint(1, len(self.nukes))])

    def st_hook(self, ctx):
        self.feat('ctl_hook_nuke')
        w = self.ch(['Adj', 'Fin'])
        return self.wrap(ctx, ['Pay.%s_Nuke := %d;' % (w, self.r.randint(0, 3))])

    def st_fault(self, ctx):
        self.feat('ctl_fault')
        w = self.ch(['Adj', 'Fin'])
        return self.wrap(ctx, ['Pay.%s_Fault := %d;' % (w, self.r.randint(0, 4))])

    def st_return(self, ctx):
        self.feat('early_return')
        c = self.cond(ctx)
        return self.wrap(ctx, ['if %s then' % c, '   Tr ("ret %s");' % ctx.where,
                               '   return;', 'end if;'])

    def body(self, ctx, n):
        out = []
        for _ in range(n):
            out += self.stmt(ctx)
        return out

    def st_if(self, ctx):
        self.feat('if_stmt')
        c = self.cond(ctx)
        g = ctx.guards
        ctx.guards = []
        sub = ctx.child()
        lines = ['if %s then' % c] + ind(self.body(sub, self.r.randint(1, 3)))
        if self.p(0.3):
            ctx.guards = []
            c2 = self.cond(sub)
            # guards of elsif condition are folded with 'and then' into it
            gg = sub.guards
            sub.guards = []
            if gg:
                c2 = ' and then '.join('(%s)' % x for x in gg) + \
                    ' and then (%s)' % c2
            lines += ['elsif %s then' % c2] + ind(self.body(sub, self.r.randint(1, 2)))
        if self.p(0.5):
            lines += ['else'] + ind(self.body(sub, self.r.randint(1, 2)))
        lines += ['end if;']
        ctx.guards = g
        return self.wrap(ctx, lines)

    def st_case(self, ctx):
        sub = ctx.child()
        if self.p(0.5):
            p = self.pick_path(ctx, ('vrec',))
            if p:
                self.feat('case_discr')
                t = self.use(ctx, p)
                g = ctx.guards
                ctx.guards = []
                lines = ['case %s.D is' % t]
                for kk in ('KA', 'KB', 'KC'):
                    lines += ['   when %s =>' % kk] + ind(ind(self.body(sub, self.r.randint(1, 2))))
                lines += ['end case;']
                ctx.guards = g
                return self.wrap(ctx, lines)
        self.feat('case_stmt')
        e = self.int_expr(ctx)
        g = ctx.guards
        ctx.guards = []
        lines = ['case (%s) mod 3 is' % e]
        for kk in ('0', '1', 'others'):
            lines += ['   when %s =>' % kk] + ind(ind(self.body(sub, self.r.randint(1, 2))))
        lines += ['end case;']
        ctx.guards = g
        return self.wrap(ctx, lines)

    def st_for(self, ctx):
        r = self.r
        v = self.n('I')
        sub = ctx.child()
        if self.p(0.4):
            p = self.pick_path(ctx, ('ovec', 'vec', 'arr'))
            if p:
                self.feat('for_range_attr')
                t = self.use(ctx, p, deref=True)
                g = ctx.guards
                ctx.guards = []
                sub.loopvars.append((v, 0, 99))
                rev = ' reverse' if self.p(0.3) else ''
                lines = ["for %s in%s %s'Range loop" % (v, rev, t)] + \
                    ind(self.body(sub, r.randint(1, 3))) + ['end loop;']
                ctx.guards = g
                return self.wrap(ctx, lines)
        lo, hi = 1, r.randint(1, 3)
        sub.loopvars.append((v, lo, hi))
        self.feat('for_range')
        lines = ['for %s in %d .. %d loop' % (v, lo, hi)] + \
            ind(self.body(sub, r.randint(1, 3)))
        if self.p(0.3):
            self.feat('exit_when')
            c = self.cond(sub)
            gg = sub.guards
            sub.guards = []
            if gg:
                c = ' and then '.join('(%s)' % x for x in gg) + ' and then (%s)' % c
            lines += ['   exit when %s;' % c]
        lines += ['end loop;']
        return self.wrap(ctx, lines)

    def st_for_of(self, ctx):
        p = self.pick_path(ctx, ('ovec', 'vec', 'arr', 'str'))
        if not p or '.Vv' in p.text or '.Ov' in p.text:
            return None
        self.feat('for_of_' + p.ty)
        t = self.use(ctx, p, deref=True)
        g = ctx.guards
        ctx.guards = []
        e = self.n('E')
        sub = ctx.child()
        sub.frozen.add(p.root.name)   # (no-nuke: the body must not interfere)
        body = []
        if p.ty in ('ovec', 'vec'):
            if p.mutable and (ctx.wglob or not p.root.glob) and self.p(0.5):
                body.append('%s := (%s + %s) mod 1000;' % (e, e, self.int_expr(sub)))
            else:
                body.append('Tr ("%s" & Img (%s));' % (self.n('e'), e))
        elif p.ty == 'arr':
            ev = Var(e, 'oleaf', mutable=p.mutable and (ctx.wglob or not p.root.glob),
                     glob=p.root.glob, kind='loopvar')
            sub.roots = sub.roots + [ev]
            sub._cache = None
            body.append('Tr ("%s " & Img_L (%s));' % (self.n('e'), e))
        else:
            body.append('Tr ("%s" & %s);' % (self.n('e'), e))
        if sub.guards:
            body = ['if %s then' % ' and then '.join('(%s)' % x for x in sub.guards)] + ind(body) + ['end if;']
            sub.guards = []
        body += self.body(sub, self.r.randint(0, 2))
        lines = ['for %s of %s%s loop' % (e, 'reverse ' if self.p(0.2) else '', t)] + \
            ind(body) + ['end loop;']
        ctx.guards = g
        return self.wrap(ctx, lines)

    def st_while(self, ctx):
        self.feat('while')
        c = self.n('W')
        sub = ctx.child()
        cond = self.cond(sub)
        gg = sub.guards
        sub.guards = []
        if gg:
            cond = ' and then '.join('(%s)' % x for x in gg) + ' and then (%s)' % cond
        lines = ['declare', '   %s : Natural := 0;' % c, 'begin',
                 '   while %s < %d and then (%s) loop' % (c, self.r.randint(1, 3), cond),
                 '      %s := %s + 1;' % (c, c)] + \
            ind(ind(self.body(sub, self.r.randint(1, 2)))) + \
            ['   end loop;', 'end;']
        return self.wrap(ctx, lines)

    def st_block(self, ctx):
        self.feat('block')
        r = self.r
        sub = ctx.child()
        decls = []
        nv = r.randint(0, 2)
        for _ in range(nv):
            ty = self.ch(['oleaf', 'onode', 'ovec', 'oholder', 'leaf', 'vrec',
                          'arr', 'int', 'node'])
            nm = self.n('B')
            init = ''
            if self.p(0.5):
                tmpc = Ctx(self, ctx.roots, ctx.where, ctx.nuke_ok, ctx.wglob,
                           ctx.in_func, ctx.ret_ty)
                tmpc.loopvars = ctx.loopvars
                v = self.value(tmpc, ty)
                if not tmpc.guards:
                    init = ' := ' + v
                    self.feat('decl_init')
            elif ty in ('leaf', 'node'):
                init = ''
            const = self.p(0.15) and init
            decls.append('   %s : %s%s%s;' % (nm, 'constant ' if const else '',
                                             ADA_T[ty], init))
            sub.roots = sub.roots + [Var(nm, ty, mutable=not const)]
        sub._cache = None
        body = self.body(sub, r.randint(1, 3))
        lines = ['declare'] + decls + ['begin'] + ind(body)
        if self.p(0.6):
            self.feat('handler')
            e = self.n('X')
            lines += ['exception',
                      '   when %s : Program_Error =>' % e,
                      '      Tr ("PE %s " & Exception_Message (%s));' % (e, e)]
            if self.p(0.5):
                lines += ['   when %s : Constraint_Error =>' % (e + 'c'),
                          '      Tr ("CE %s " & Exception_Message (%s));' % (e, e + 'c')]
            if self.p(0.3):
                lines += ['   when %so : others =>' % e,
                          '      Tr ("other %s " & Exception_Name (%so));' % (e, e)]
        lines += ['end;']
        return self.wrap(ctx, lines)


    VICTIM_KINDS = [('in out', 'int'), ('in', 'ustr'), ('in out', 'ustr'),
                    ('in', 'leaf'), ('in out', 'leaf'), ('in', 'oleaf'),
                    ('in out', 'oleaf'), ('in', 'onode'), ('in out', 'onode'),
                    ('in', 'vec'), ('in out', 'vec'), ('in', 'ovec'),
                    ('in out', 'ovec'), ('in', 'arr'), ('in', 'holder'),
                    ('in', 'oholder'), ('in', 'vrec'), ('in out', 'vrec'),
                    ('in', 'node')]
    USE_X = {
        'int': ['Tr ("x" & Img (X));', 'X := (X + 1) mod 1000;'],
        'ustr': ['Tr ("x" & X);', 'if X\'Length > 0 then X (X\'First) := \'v\'; end if;'],
        'leaf': ['Tr ("x" & Img (X.K) & X.S);', 'X.K := (X.K + 1) mod 1000;'],
        'oleaf': ['Tr ("x" & Img_L (X));', 'if X /= null then X.K := 1; X.S := "vvvv"; end if;'],
        'onode': ['Tr ("x" & Img_T (X));', 'if X /= null then X.K := 2; X.Left := null; end if;'],
        'node': ['Tr ("x" & Img (X.K) & Img_T (X.Left));', 'X.K := 3;'],
        'vec': ['for E of X loop Tr ("x" & Img (E)); end loop;', 'for E of X loop E := 4; end loop;'],
        'ovec': ['Tr ("x" & Img_V (X));', 'if X /= null and then X\'Length > 0 then X (X\'Last) := 5; end if;'],
        'arr': ['Tr ("x" & Img_A (X));', 'null;'],
        'holder': ['Tr ("x" & Img (X.Cnt) & X.S & Img_T (X.T) & Img_V (X.V));', 'null;'],
        'oholder': ['Tr ("x" & Img_H (X));', 'null;'],
        'vrec': ['Tr ("x" & Img_R (X));', 'X.K := 6;'],
    }

    def gen_victims(self):
        """Subprograms that release a global and then use their formal."""
        D = []
        r = self.r
        for i, (m, t) in enumerate(r.sample(self.VICTIM_KINDS, r.randint(3, 6))):
            k = r.randint(1, len(self.nukes))
            nm = 'V%d' % (i + 1)
            isf = m == 'in' and self.p(0.3)
            if isf:
                nm = 'VF%d' % (i + 1)
            self.victims.append((nm, m, t, isf, k))
            use = self.USE_X[t]
            body = ['Tr ("victim %s");' % nm, 'Nuke_%d;' % k, use[0]]
            if m != 'in':
                body += [use[1], use[0]]
            if isf:
                D += ['function %s (X : %s %s) return Integer is' % (nm, m, ADA_T[t]),
                      'begin'] + ind(body) + ['   return 1;', 'end %s;' % nm]
            else:
                D += ['procedure %s (X : %s %s) is' % (nm, m, ADA_T[t]),
                      'begin'] + ind(body) + ['end %s;' % nm]
        return D

    def pick_root_path(self, ctx, tys, roots, mutable=False):
        cands = [p for p in self.all_paths(ctx) if p.ty in tys
                 and p.root.name in roots and (p.mutable or not mutable)
                 and '.Vv' not in p.text and '.Ov' not in p.text]
        if not cands:
            return None
        w = [(1 + (3 if c.optpart else 0) + min(c.depth, 3)) /
             (1 + len(c.guards)) for c in cands]
        return self.r.choices(cands, weights=w)[0]

    def intf_cond_operand(self, ctx, k, roots):
        """Conditional expression whose condition/selector reads a part of
        an optional (index, discriminant, nested optional), as an operand
        of an expression whose other operand is a call whose result is
        captured before the statement and which releases/shrinks the
        optional (Character'Pos (NukeS (K) (2)), NukeC (K).Id)."""
        r = self.r
        self.feat('intf_cond_operand')
        cands = [p for p in self.all_paths(ctx)
                 if p.root.name in roots and p.optpart
                 and '.Vv' not in p.text and '.Ov' not in p.text
                 and (p.ty == 'int' or p.ty == 'vrec')]
        if not cands:
            return None
        # prefer vector elements and nested optionals
        w = [3 if (p.ty == 'int' and p.text.endswith(')')) else
             2 if p.ty == 'vrec' else 1 + p.text.count('.') for p in cands]
        p = r.choices(cands, weights=w)[0]
        a = self.use(ctx, p)
        if p.ty == 'vrec':
            self.feat('intf_cond_operand_discr')
            cond = self.ch(['(if %s.D = KB then 0 else 1)' % a,
                            '(case %s.D is when KA => 1, when KB => 2, when KC => 3)' % a])
        else:
            self.feat('intf_cond_operand_' + ('index' if a.endswith(')') else 'nested'))
            cond = self.ch(['(if %s = %d then 0 else 1)' % (a, r.randint(0, 9)),
                            '(case %s mod 3 is when 0 => 1, when 1 => 2, when others => 3)' % a])
        calls = ["Character'Pos (NukeS (%d) (2))" % k, 'NukeF (%d)' % k]
        if self.ctl:
            calls += ['NukeC (%d).Id' % k] * 2
        call = self.ch(calls)
        e = '%s + %s' % ((cond, call) if self.p(0.75) else (call, cond))
        form = r.randint(0, 2)
        if form == 0 and p.ty == 'int' and p.mutable:
            self.feat('intf_cond_operand_self_target')
            return self.wrap(ctx, ['%s := %s;' % (a, e)])
        if form == 1:
            q = self.pick_path(ctx, ('int',), mutable=True)
            if q:
                return self.wrap(ctx, ['%s := %s;' % (self.use(ctx, q), e)])
        self.feat('intf_cond_operand_decl')
        w = self.n('W')
        return self.wrap(ctx, ['declare', '   %s : constant Integer := %s;' % (w, e),
                               'begin', '   Tr ("w" & Img (%s));' % w, 'end;'])

    def st_interfere(self, ctx):
        r = self.r
        k = r.randint(1, len(self.nukes))
        roots = self.nuke_roots[k - 1]
        if self.p(0.15):
            roots = {v.name for v in self.globals}
        t = r.randint(0, 13)
        if t <= 2 and self.victims:
            nm, m, ty, isf, vk = self.ch(self.victims)
            roots = self.nuke_roots[vk - 1] if self.p(0.85) else roots
            tys = (ty,)
            if ty in OPT_OF:
                tys = (ty, OPT_OF[ty])
            if ty == 'ustr':
                tys = ('str',)
            p = self.pick_root_path(ctx, tys, roots, mutable=(m != 'in'))
            if not p:
                return None
            self.feat('intf_victim_' + ('func' if isf else 'proc'))
            a = self.use(ctx, p, deref=(p.ty != ty and ty not in OPTS))
            if ty == 'ustr' and self.p(0.4):
                a = '%s (2 .. 3)' % a
            if isf:
                return self.wrap(ctx, ['Tr ("vf" & Img (%s (%s)));' % (nm, a)])
            return self.wrap(ctx, ['%s (%s);' % (nm, a)])
        if t == 3:
            p = self.pick_root_path(ctx, ('ovec', 'vec', 'arr', 'str'), roots)
            if not p:
                return None
            self.feat('intf_for_of')
            a = self.use(ctx, p, deref=True)
            e = self.n('E')
            use = {'ovec': 'Tr ("e" & Img (%s));', 'vec': 'Tr ("e" & Img (%s));',
                   'arr': 'Tr ("e" & Img_L (%s));', 'str': 'Tr ("e" & %s);'}[p.ty] % e
            if p.ty in ('ovec', 'vec') and p.mutable and self.p(0.4):
                use = '%s := 9;' % e
            body = ['Nuke_%d;' % k, use] if self.p(0.6) else [use, 'Nuke_%d;' % k, use]
            return self.wrap(ctx, ['for %s of %s loop' % (e, a)] + ind(body) + ['end loop;'])
        if t == 4:
            p = self.pick_root_path(ctx, ('ovec', 'vec'), roots, mutable=True)
            if not p:
                return None
            self.feat('intf_index')
            a = self.use(ctx, p, deref=True)
            if self.p(0.5):
                return self.wrap(ctx, ['%s (NukeIdx (%d)) := 1;' % (a, k)])
            return self.wrap(ctx, ['Tr ("ix" & Img (%s (NukeIdx (%d))));' % (a, k)])
        if t == 5:
            p = self.pick_root_path(ctx, ('int',), roots, mutable=True)
            if not p:
                return None
            self.feat('intf_rhs_call')
            a = self.use(ctx, p)
            return self.wrap(ctx, ['%s := %s + NukeF (%d);' % (a, a, k)])
        if t == 6 and self.ctl:
            p = self.pick_root_path(ctx, ('oleaf', 'leaf', 'onode', 'node', 'oholder', 'holder', 'arr'), roots)
            if not p:
                return None
            self.feat('intf_adjust_hook')
            a = self.use(ctx, p)
            tmp = self.n('Cp')
            return self.wrap(ctx, ['Pay.Adj_Nuke := %d;' % r.randint(0, 2), 'declare',
                                   '   %s : %s := %s;' % (tmp, ADA_T[p.ty], a),
                                   'begin', '   Tr ("copied");', 'end;',
                                   'Pay.Adj_Nuke := -1;'])
        if t == 7:
            p = self.pick_root_path(ctx, ('ovec', 'vec'), roots, mutable=True)
            if not p:
                return None
            self.feat('intf_range_loop')
            a = self.use(ctx, p, deref=True)
            i = self.n('I')
            return self.wrap(ctx, ["for %s in %s'Range loop" % (i, a),
                                   '   Nuke_%d;' % k,
                                   '   %s (%s) := %s;' % (a, i, i), 'end loop;'])
        if t == 8:
            p = self.pick_root_path(ctx, ('oleaf', 'leaf'), roots, mutable=True)
            if not p:
                return None
            self.feat('intf_agg_rhs')
            a = self.use(ctx, p, deref=True)
            extra = ', others => <>' if self.ctl else ''
            return self.wrap(ctx, ["%s := Leaf'(K => NukeF (%d), S => %s.S%s);" % (a, k, a, extra)])
        if t >= 11:
            return self.intf_cond_operand(ctx, k, roots)
        if t == 10 and self.user_eq:
            ty = self.ch(['leaf', 'node', 'holder', 'arr'])
            p = self.pick_root_path(ctx, (ty, OPT_OF.get(ty, ty)), roots)
            q = self.pick_path(ctx, (p.ty,)) if p else None
            if not p or not q:
                return None
            self.feat('intf_user_eq_hook')
            a, b = self.use(ctx, p), self.use(ctx, q)
            return self.wrap(ctx, ['Eq_Nuke := %d;' % r.randint(0, 1),
                                   'Tr ("eq" & Boolean\'Image (%s = %s));' % (a, b),
                                   'Eq_Nuke := -1;'])
        if t == 9:
            p = self.pick_root_path(ctx, ('oleaf', 'leaf', 'onode', 'oholder', 'ovec'), roots)
            if not p:
                return None
            self.feat('intf_cond_call')
            a = self.use(ctx, p)
            f = {'oleaf': 'Img_L', 'leaf': 'Img_L', 'onode': 'Img_T', 'oholder': 'Img_H', 'ovec': 'Img_V'}[p.ty]
            return self.wrap(ctx, ['Tr ("cc" & %s (%s) & Boolean\'Image (NukeB (%d)) & %s (%s));' % (f, a, k, f, a)])
        return None

    # ------------------------------------------------------ subprograms
    PARAM_KINDS = [('in', 'int'), ('in out', 'int'), ('out', 'int'),
                   ('in', 'ustr'), ('in out', 'ustr'), ('in', 'leaf'),
                   ('in out', 'leaf'), ('in', 'oleaf'), ('in out', 'oleaf'),
                   ('in', 'onode'), ('in out', 'onode'), ('in', 'vec'),
                   ('in out', 'vec'), ('in out', 'ovec'), ('in', 'ovec'),
                   ('in', 'vrec'), ('in out', 'vrec'), ('in', 'holder'),
                   ('in out', 'oholder'), ('in', 'oholder'), ('in', 'arr'),
                   ('in out', 'arr'), ('out', 'oleaf'), ('in out', 'node')]

    def gen_subp(self, name, is_func, ret=None):
        r = self.r
        params = [self.ch(self.PARAM_KINDS) for _ in range(r.randint(1, 3))]
        if is_func:
            params = [('in', t) for m, t in params]
        pnames = ['A%d' % i for i in range(len(params))]
        roots = list(self.globals)
        if not self.nuke:
            roots = [Var(v.name, v.ty, mutable=False, glob=True, kind='global')
                     for v in self.globals]
        for nm, (m, t) in zip(pnames, params):
            roots.append(Var(nm, t, mutable=(m != 'in'), kind='param'))
        nlocals = r.randint(0, 2)
        locdecls = []
        for _ in range(nlocals):
            ty = self.ch(['oleaf', 'onode', 'ovec', 'int', 'leaf', 'vrec'])
            ln = self.n('L')
            #  A scalar local gets an initial value: a read of an
            #  uninitialised Integer is a bounded error whose value is
            #  whatever is on the stack (RM 13.9.1(9-11)), so it differs
            #  between the builds (false mismatch) and valgrind reports
            #  it (seeds 100140, 100557). The other local types have
            #  default initial values (null, record defaults).
            locdecls.append('   %s : %s%s;' % (ln, ADA_T[ty],
                                             ' := 0' if ty == 'int' else ''))
            roots.append(Var(ln, ty))
        ctx = Ctx(self, roots, name, self.nuke and self.p(0.6), self.nuke,
                  in_func=is_func, ret_ty=ret)
        if is_func:
            self.funcs.append((name, params, ret))
        else:
            self.procs.append((name, params))
        prof = '; '.join('%s : %s %s' % (nm, m, ADA_T[t])
                         for nm, (m, t) in zip(pnames, params))
        lines = []
        init = []
        for nm, (m, t) in zip(pnames, params):
            if m == 'out':
                init.append('%s := %s;' % (nm, '0' if t == 'int' else 'null'))
        body = init + ['Tr ("enter %s");' % name] + \
            self.body(ctx, r.randint(2, 3))
        if is_func:
            ext = self.p(0.3)
            if ext:
                self.feat('extended_return')
                rv = self.n('R')
                ctx.guards = []
                e = self.value(ctx, ret)
                g = ctx.guards
                ctx.guards = []
                # (a qualified conditional expression as the initial value
                # crashes gigi, also in stock GNAT: trans.cc:7240)
                rbody = self.body(ctx, r.randint(0, 2)) if ret in ('int', 'oleaf', 'onode') else []
                if g:
                    body += ['return %s : %s := %s do' % (rv, ADA_T[ret], self.default_value(ret)),
                             '   if %s then' % ' and then '.join('(%s)' % x for x in g),
                             '      %s := %s;' % (rv, e), '   end if;']
                else:
                    body += ['return %s : %s := %s do' % (rv, ADA_T[ret], e)]
                rctx = ctx.child()
                rctx.roots = rctx.roots + [Var(rv, ret)]
                rctx._cache = None
                rb = self.body(rctx, r.randint(0, 2)) + rbody
                body += ind(rb if rb else ['null;'])
                body += ['end return;']
            else:
                ctx.guards = []
                src = None
                if ret in OPTS and self.p(0.15):
                    src, _ = self.move_source(ctx, (ret,))
                if src:
                    self.feat('move_return')
                    e = self.use(ctx, src) + "'Move"
                else:
                    e = self.value(ctx, ret)
                g = ctx.guards
                ctx.guards = []
                if g:
                    body += ['if %s then' % ' and then '.join('(%s)' % x for x in g),
                             '   return %s;' % e, 'end if;']
                body += ['return %s;' % self.default_value(ret)]
        lines.append('%s %s%s%s is' % (
            'function' if is_func else 'procedure', name,
            ' (%s)' % prof if prof else '',
            ' return %s' % ADA_T[ret] if is_func else ''))
        lines += locdecls
        lines.append('begin')
        lines += ind(body)
        lines.append('exception')
        lines.append('   when E : Program_Error =>')
        lines.append('      Tr ("PE in %s: " & Exception_Message (E));' % name)
        if is_func:
            lines.append('      return %s;' % self.default_value(ret))
        lines.append('   when E : Constraint_Error =>')
        lines.append('      Tr ("CE in %s: " & Exception_Message (E));' % name)
        if is_func:
            lines.append('      return %s;' % self.default_value(ret))
        if self.ctl:
            lines.append('   when Pay.Boom =>')
            lines.append('      Tr ("Boom in %s");' % name)
            if is_func:
                lines.append('      return %s;' % self.default_value(ret))
        lines.append('end %s;' % name)
        return lines

    def default_value(self, ty):
        return {'int': '0', 'oleaf': 'null', 'onode': 'null', 'ovec': 'null',
                'leaf': "Leaf'(others => <>)", 'vec': "Vec'(1 .. 0 => 0)",
                'bool': 'False', 'node': "Node'(others => <>)"}[ty]

    # ---------------------------------------------------------- program
    def program(self):
        r = self.r
        S = []
        name = 'Fz_%d' % self.seed
        S += ['with Ada.Text_IO; use Ada.Text_IO;',
              'with Ada.Exceptions; use Ada.Exceptions;',
              'with Ada.Strings.Unbounded;']
        if self.ctl:
            S += ['with Ada.Finalization;']
        if self.multi:
            self.feat('multi_unit')
            S += ['with %s;' % self.lib,
                  'use type %s.OLRec;' % self.lib]
        S += ['procedure %s is' % name]
        D = []
        D += ['subtype Str4 is String (1 .. 4);',
              'procedure Tr (S : String) is',
              'begin',
              '   Put_Line (S);',
              'end Tr;',
              'function Img (I : Integer) return String is (Integer\'Image (I));',
              'function Img4 (I : Integer) return Str4 is',
              '   S : constant String := Integer\'Image (abs I mod 1000) & "    ";',
              'begin',
              '   return S (S\'First .. S\'First + 3);',
              'end Img4;',
              'Eq_Count : Natural := 0;', 'Eq_Nuke : Integer := -1;']
        if self.ctl:
            D += ['package Pay is',
                  '   Adj_Count, Fin_Count : Natural := 0;',
                  '   Adj_Fault, Fin_Fault : Integer := -1;',
                  '   Adj_Nuke, Fin_Nuke : Integer := -1;',
                  '   Boom : exception;',
                  '   type Ctl is new Ada.Finalization.Controlled with record',
                  '      Id    : Integer := 0;',
                  '      Magic : Integer := 16#C0FFEE#;',
                  '   end record;',
                  '   overriding procedure Adjust (C : in out Ctl);',
                  '   overriding procedure Finalize (C : in out Ctl);',
                  '   function "=" (A, B : Ctl) return Boolean;',
                  'end Pay;']
        D += ['type Vec is array (Positive range <>) of Integer;',
              'type Leaf is record',
              '   K : Integer := 0;',
              '   S : Str4 := "leaf";']
        if self.ctl:
            D += ['   P : Pay.Ctl;']
        D += ['end record;']
        if self.user_eq:
            self.feat('user_eq_leaf')
            D += ['function "=" (A, B : Leaf) return Boolean;']
        D += ['subtype OLeaf is null or Leaf;',
              'subtype OVec is null or Vec;',
              'type Node is record',
              '   K : Integer := 0;',
              '   L : OLeaf;',
              '   Left, Right : null or Node;',
              'end record;',
              'subtype Tree is null or Node;',
              'type Kind is (KA, KB, KC);',
              'type VRec (D : Kind := KA) is record',
              '   K : Integer := 0;',
              '   case D is',
              '      when KA => Ov : OLeaf;',
              '      when KB => Vv : OVec;',
              '      when KC => null;',
              '   end case;',
              'end record;',
              'type Arr is array (1 .. %d) of OLeaf;' % self.vec_items,
              'type Holder is record',
              '   Cnt   : Integer := 0;',
              '   Items : Arr;',
              '   V     : OVec;',
              '   T     : Tree;',
              '   R     : VRec;',
              '   S     : Str4 := "hold";',
              'end record;',
              'subtype OHolder is null or Holder;',
              'G  : OHolder;',
              'GT : Tree;',
              'GV : OVec;',
              'GL : OLeaf;',
              'GR : VRec;',
              'GH : Holder;',
              'GA : Arr;',
              'GN : Node;']
        if self.nuke:
            D += ['GSH : OHolder;  --  sinks of the moves of the nukes',
                  'GST : Tree;',
                  'GSL : OLeaf;',
                  'GSV : OVec;']
        # nuke helpers
        if self.nuke:
            acts = ['G := null;', 'G := Holder\'(others => <>);',
                    'if G /= null then G.T := null; end if;',
                    'if G /= null then G.V := Vec\'(1 .. 1 => 0); end if;',
                    'if G /= null then G.Items := (others => null); end if;',
                    'if G /= null then G.R := (D => KC, K => 0); end if;',
                    'if G /= null and then G.T /= null then G.T := G.T.Left; end if;',
                    'GT := null;', 'GT := Node\'(K => 99, others => <>);',
                    'if GT /= null then GT.Left := null; end if;',
                    'GV := null;', 'GV := Vec\'(1 .. 1 => -1);',
                    'GL := null;', 'GL := Leaf\'(K => -5, others => <>);',
                    'GR := (D => KC, K => -1);', 'GR := (D => KB, K => -2, Vv => null);',
                    'GH := Holder\'(others => <>);', 'GH.T := null;',
                    'GH.V := null;', 'GA := (others => null);', 'GA (1) := null;',
                    'GN.Left := null;', 'GN := Node\'(others => <>);',
                    # moves out of the globals (attribute Move) into sinks
                    # that the program does not otherwise use
                    'GSH := G\'Move;', 'GST := GT\'Move;',
                    'if G /= null then GST := G.T\'Move; end if;',
                    'if GT /= null then GST := GT.Left\'Move; end if;',
                    'GSL := GL\'Move;', 'GSV := GV\'Move;',
                    'GSL := GA (1)\'Move;', 'GST := GN.Left\'Move;']
            nn = r.randint(2, 5)
            for i in range(1, nn + 1):
                a = r.sample(acts, r.randint(1, 2))
                self.nukes.append('Nuke_%d' % i)
                rs = set()
                for x in a:
                    m = re.match(r'(?:if (\w+) /= null.*then )?(\w+)', x)
                    if m.group(2).startswith('GS'):
                        # (a move into a sink: the root is the source)
                        m = re.search(r"(\w+)(?:\.\w+|\s*\(\d+\))*'Move", x)
                        rs.add(m.group(1))
                    else:
                        rs.add(m.group(1) or m.group(2))
                self.nuke_roots.append(rs)
                D += ['procedure Nuke_%d is' % i, 'begin',
                      '   Tr ("nuke %d");' % i] + ind(a) + ['end Nuke_%d;' % i]
            D += ['procedure Nuke (N : Positive) is', 'begin', '   case N is']
            for i in range(1, nn + 1):
                D += ['      when %d => Nuke_%d;' % (i, i)]
            D += ['      when others => null;', '   end case;', 'end Nuke;']
            D += ['function NukeF (N : Positive) return Integer is',
                  'begin', '   Nuke (N);', '   return 1;', 'end NukeF;',
                  'function NukeB (N : Positive) return Boolean is',
                  'begin', '   Nuke (N);', '   return True;', 'end NukeB;',
                  'function NukeIdx (N : Positive) return Positive is',
                  'begin', '   Nuke (N);', '   return 1;', 'end NukeIdx;',
                  # results captured before the statement (String: indexed,
                  # controlled record: selected component)
                  'function NukeS (N : Positive) return String is',
                  'begin', '   Nuke (N);', '   return "abc";', 'end NukeS;']
            if self.ctl:
                D += ['function NukeC (N : Positive) return Pay.Ctl is',
                      'begin', '   Nuke (N);',
                      '   return (Ada.Finalization.Controlled with Id => 1, Magic => 16#C0FFEE#);',
                      'end NukeC;']
        # read-only helpers
        D += ['function Sz (T : Tree) return Natural is',
              '  (if T = null then 0 else 1 + Sz (T.Left) + Sz (T.Right));',
              'function Sum_V (V : OVec) return Integer is',
              '   S : Integer := 0;',
              'begin',
              '   if V = null then',
              '      return -1;',
              '   end if;',
              '   for E of V loop',
              '      S := (S + E) mod 10000;',
              '   end loop;',
              '   return S;',
              'end Sum_V;',
              'function Leaf_K (L : OLeaf) return Integer is',
              '  (if L = null then -1 else L.K);',
              'function Img_L (L : OLeaf) return String is',
              '  (if L = null then "-" else "<" & Img (L.K) & " " & L.S & ">");',
              'function Img_V (V : OVec) return String is',
              '  (if V = null then "-" else "[" & Img (V\'Length) & ":" & Img (Sum_V (V)) & "]");',
              'function Img_T (T : Tree) return String is',
              '  (if T = null then "." else "(" & Img_T (T.Left) & Img (T.K) & Img_L (T.L) & Img_T (T.Right) & ")");',
              'function Img_R (R : VRec) return String is',
              '  (Kind\'Image (R.D) & Img (R.K) & (case R.D is when KA => Img_L (R.Ov), when KB => Img_V (R.Vv), when KC => ""));',
              'function Img_A (A : Arr) return String is',
              '   (Img_L (A (1)) & Img_L (A (2)));',
              'function Img_H (H : OHolder) return String is',
              '  (if H = null then "nil" else "{" & Img (H.Cnt) & " " & Img_A (H.Items) & Img_V (H.V) & Img_T (H.T) & Img_R (H.R) & H.S & "}");',
              'function Mk_Vec (N : Natural; V : Integer) return Vec is',
              '   R : Vec (1 .. N);',
              'begin',
              '   for I in R\'Range loop',
              '      R (I) := (V + I) mod 1000;',
              '   end loop;',
              '   return R;',
              'end Mk_Vec;',
              'function Mk_Tree (D : Natural; K : Integer) return Tree is',
              '  (if D = 0 then null else',
              '   Node\'(K => K, L => (if D mod 3 = 0 then null else Leaf\'(K => K + D, S => "mktr", others => <>)),',
              '         Left => Mk_Tree (D - 1, K + 1), Right => (if D > 1 then Mk_Tree (D - 1, K + 2 * D) else null)));']
        if self.nuke:
            D += self.gen_victims()
        D += ['procedure Chk_Pre (L : OLeaf)',
              '  with Pre => L = null or else L.K > -1000;',
              'procedure Chk_Pre (L : OLeaf) is',
              'begin',
              '   null;',
              'end Chk_Pre;',
              'subtype Small_K is Integer with Dynamic_Predicate => Small_K > -10_000;',
              'function Chk_Post (L : OLeaf) return Small_K',
              '  with Post => Chk_Post\'Result = Leaf_K (L);',
              'function Chk_Post (L : OLeaf) return Small_K is (Leaf_K (L));',
              #  null or a formal type in a generic package, instantiated with
              #  a record type (controlled in ctl programs), a private type of
              #  another unit, and in ctl programs a tagged controlled type
              'generic',
              '   type E is private;',
              '   with function Img (X : E) return String;',
              'package G_Opt is',
              '   type Cell is record',
              '      V    : null or E;',
              '      Next : null or Cell;',
              '   end record;',
              '   subtype Opt_Cell is null or Cell;',
              '   procedure Push (L : in out null or Cell; X : E);',
              '   function Image (L : null or Cell) return String;',
              '   procedure Rev (L : in out null or Cell);',
              '   function Count (L : null or Cell) return Natural;',
              'end G_Opt;',
              'package body G_Opt is',
              '   procedure Push (L : in out null or Cell; X : E) is',
              '   begin',
              '      L := Cell\'(V => X, Next => L\'Move);',
              '   end Push;',
              '   function Image (L : null or Cell) return String is',
              '     (if L = null then "."',
              '      else (if L.V = null then "-" else Img (L.V)) & "," & Image (L.Next));',
              '   procedure Rev (L : in out null or Cell) is',
              '      R, T : null or Cell;',
              '   begin',
              '      while L /= null loop',
              '         T := L.Next\'Move;',
              '         L.Next := R\'Move;',
              '         R := L\'Move;',
              '         L := T\'Move;',
              '      end loop;',
              '      L := R\'Move;',
              '   end Rev;',
              '   function Count (L : null or Cell) return Natural is',
              '     (if L = null then 0 else 1 + Count (L.Next));',
              'end G_Opt;',
              'function Img_Leaf (X : Leaf) return String is (Img (X.K) & X.S);',
              'package GO_Leaf is new G_Opt (Leaf, Img_Leaf);',
              'function Img_U (X : Ada.Strings.Unbounded.Unbounded_String)',
              '  return String is (Ada.Strings.Unbounded.To_String (X));',
              'package GO_U is new G_Opt',
              '  (Ada.Strings.Unbounded.Unbounded_String, Img_U);',
              'use type GO_Leaf.Opt_Cell;',
              'use type GO_U.Opt_Cell;',
              'GOL : null or GO_Leaf.Cell;',
              'GOU : null or GO_U.Cell;']
        if self.ctl:
            D += ['function Img_C (X : Pay.Ctl) return String is (Img (X.Id));',
                  'package GO_C is new G_Opt (Pay.Ctl, Img_C);',
                  'use type GO_C.Opt_Cell;',
                  'GOC : null or GO_C.Cell;']
        D += ['generic',
              '   with function F return Integer;',
              'procedure G_Use (Tag : String);',
              'procedure G_Use (Tag : String) is',
              'begin',
              '   if GL /= null then',
              '      GL.K := (GL.K + F) mod 1000;',
              '   end if;',
              '   Tr (Tag & Img (Leaf_K (GL)));',
              'end G_Use;',
              'function GF1 return Integer is (1);',
              'procedure Use_G1 is new G_Use (GF1);']
        if self.nuke:
            D += ['function GF2 return Integer is (NukeF (1));',
                  'procedure Use_G2 is new G_Use (GF2);']
        if self.tasks:
            self.feat('tasks_protected')
            D += ['GTs, GHold : OLeaf;',
                  'protected Gate is',
                  '   procedure Put (V : Integer);',
                  '   function Get return Integer;',
                  '   procedure Drop;',
                  'end Gate;',
                  'protected body Gate is',
                  '   procedure Put (V : Integer) is',
                  '   begin',
                  '      GTs := Leaf\'(K => V, S => "gate", others => <>);',
                  '   end Put;',
                  '   function Get return Integer is (Leaf_K (GTs));',
                  '   procedure Drop is',
                  '   begin',
                  '      GTs := null;',
                  '   end Drop;',
                  'end Gate;',
                  'task type Wk (Nuke_It : Boolean) is',
                  '   entry Go;',
                  '   entry Done;',
                  'end Wk;',
                  'task body Wk is',
                  '   Mine : OLeaf := Leaf\'(K => 7, S => "mine", others => <>);',
                  'begin',
                  '   accept Go;',
                  '   begin',
                  '      for I in 1 .. 20 loop',
                  '         Gate.Put (I);',
                  '         Mine.K := (Mine.K + Gate.Get) mod 1000;',
                  '      end loop;',
                  '      if Nuke_It then',
                  '         Gate.Drop;',
                  '      end if;',
                  '   exception',
                  '      when E : others => Tr ("task: " & Exception_Name (E));',
                  '   end;',
                  '   accept Done;',
                  '   Tr ("task mine" & Img (Leaf_K (Mine)));',
                  'end Wk;',
                  'procedure Hold_Gate (S : in out Str4; Nuke_It : Boolean) is',
                  '   W : Wk (Nuke_It);',
                  'begin',
                  '   W.Go;',
                  '   W.Done;',
                  '   S (1) := \'H\';',
                  'end Hold_Gate;']
        if self.ctl:
            hook = 'null;'
            if self.nuke:
                hook = 'Nuke (%d);' % r.randint(1, len(self.nukes))
            D += ['package body Pay is',
                  '   procedure Adjust (C : in out Ctl) is',
                  '   begin',
                  '      Adj_Count := Adj_Count + 1;',
                  '      if C.Magic /= 16#C0FFEE# then',
                  '         Put_Line ("ADJUST of garbage" & C.Magic\'Image);',
                  '      end if;',
                  '      if Adj_Nuke = 0 then',
                  '         Adj_Nuke := -1;',
                  '         Put_Line ("adjust hook");',
                  '         %s' % hook,
                  '      elsif Adj_Nuke > 0 then',
                  '         Adj_Nuke := Adj_Nuke - 1;',
                  '      end if;',
                  '      if Adj_Fault = 0 then',
                  '         Adj_Fault := -1;',
                  '         raise Boom;',
                  '      elsif Adj_Fault > 0 then',
                  '         Adj_Fault := Adj_Fault - 1;',
                  '      end if;',
                  '   end Adjust;',
                  '   procedure Finalize (C : in out Ctl) is',
                  '   begin',
                  '      Fin_Count := Fin_Count + 1;',
                  '      if C.Magic = 16#F1F1# then',
                  '         Put_Line ("DOUBLE FINALIZE");',
                  '      elsif C.Magic /= 16#C0FFEE# then',
                  '         Put_Line ("FINALIZE of garbage" & C.Magic\'Image);',
                  '      end if;',
                  '      C.Magic := 16#F1F1#;',
                  '      if Fin_Nuke = 0 then',
                  '         Fin_Nuke := -1;',
                  '         Put_Line ("finalize hook");',
                  '         %s' % hook,
                  '      elsif Fin_Nuke > 0 then',
                  '         Fin_Nuke := Fin_Nuke - 1;',
                  '      end if;',
                  '      if Fin_Fault = 0 then',
                  '         Fin_Fault := -1;',
                  '         raise Boom;',
                  '      elsif Fin_Fault > 0 then',
                  '         Fin_Fault := Fin_Fault - 1;',
                  '      end if;',
                  '   end Finalize;',
                  '   function "=" (A, B : Ctl) return Boolean is',
                  '   begin',
                  '      Eq_Count := Eq_Count + 1;',
                  '      return A.Id = B.Id;',
                  '   end "=";',
                  'end Pay;']
            # NB: Adjust copies Magic from the source; a value finalized
            # then copied would show F1F1 in the copy.
        if self.user_eq:
            D += ['function "=" (A, B : Leaf) return Boolean is',
                  'begin',
                  '   Eq_Count := Eq_Count + 1;']
            if self.nuke:
                D += ['   if Eq_Nuke = 0 then',
                      '      Eq_Nuke := -1;',
                      '      Tr ("eq hook");',
                      '      Nuke (%d);' % r.randint(1, len(self.nukes)),
                      '   elsif Eq_Nuke > 0 then',
                      '      Eq_Nuke := Eq_Nuke - 1;',
                      '   end if;']
            D += [
                  '   return A.K = B.K and then A.S = B.S;',
                  'end "=";']
        # generated subprograms: functions then procedures (callable order)
        nf = r.randint(1, 2)
        for i in range(nf):
            ret = self.ch(['int', 'int', 'bool', 'oleaf', 'onode', 'leaf', 'vec', 'ovec'])
            D += self.gen_subp('F%d' % (i + 1), True, ret)
        np_ = r.randint(2, 3)
        for i in range(np_):
            D += self.gen_subp('P%d' % (i + 1), False)
        # main body
        mroots = list(self.globals) + [Var('LH', 'oholder'), Var('LT', 'onode'),
                                       Var('LV', 'ovec'), Var('LR', 'vrec'),
                                       Var('LN', 'node')]
        D += ['LH : OHolder;', 'LT : Tree;', 'LV : OVec;', 'LR : VRec;', 'LN : Node;']
        mctx = Ctx(self, mroots, 'main', self.nuke, True)
        B = []
        # initialise globals with values
        init = ['G := %s;' % ("Holder'(Cnt => 1, Items => (1 => Leaf'(K => 11, S => \"it01\", others => <>), others => null), "
                              "V => Mk_Vec (4, 3), T => Mk_Tree (3, 20), R => (D => KA, K => 5, Ov => Leaf'(K => 6, S => \"ovov\", others => <>)), S => \"gggg\")"),
                'GT := Mk_Tree (%d, 40);' % r.randint(2, 4),
                'GV := Mk_Vec (%d, 7);' % r.randint(0, 5),
                'GL := Leaf\'(K => 3, S => "glgl", others => <>);',
                'GR := (D => %s);' % self.ch(['KA, K => 1, Ov => GL', 'KB, K => 2, Vv => GV', 'KC, K => 3']),
                'GH := Holder\'(Cnt => 2, Items => (others => GL), V => GV, T => GT, R => GR, S => "hhhh");',
                'GA := (others => Leaf\'(K => 8, S => "gaga", others => <>));',
                'GN := Node\'(K => 1, L => GL, Left => GT, Right => Mk_Tree (2, 60));',
                'LH := G;', 'LT := Mk_Tree (%d, 70);' % r.randint(2, 4), 'LV := Mk_Vec (3, 1);',
                'LN := Node\'(K => 2, L => GL, Left => Mk_Tree (3, 80), Right => GT);',
                'LR := (D => %s);' % self.ch(['KA, K => 1, Ov => GL', 'KB, K => 2, Vv => LV', 'KC, K => 3'])]
        rs = []
        if self.ctl:
            rs = ['Pay.Adj_Nuke := -1; Pay.Fin_Nuke := -1; Pay.Adj_Fault := -1; Pay.Fin_Fault := -1;']
        rs.append('Eq_Nuke := -1;')
        D += ['procedure Reset_All is', 'begin'] + ind(rs + init) + ['end Reset_All;']
        B += ['Tr ("start");']
        nph = r.randint(4, 5)
        for ph in range(nph):
            mctx.guards = []
            body = self.body(mctx, r.randint(3, 5))
            B += ['begin', '   Reset_All;', 'exception', '   when E : others => Tr ("reset: " & Exception_Information (E));', 'end;']
            B += ['begin'] + ind(body) + [
                'exception',
                '   when E : Program_Error => Tr ("PE main %d: " & Exception_Message (E));' % ph,
                '   when E : Constraint_Error => Tr ("CE main %d: " & Exception_Message (E));' % ph]
            if self.ctl:
                B += ['   when Pay.Boom => Tr ("Boom main %d");' % ph]
            B += ['end;', 'begin',
                  '   Tr ("phase %d " & Img_H (G) & " " & Img_T (GT) & " " & Img_V (GV) & " " & Img_L (GL));' % ph,
                  '   Tr ("  " & Img_R (GR) & " " & Img_H (GH) & " " & Img_A (GA) & " " & Img_T (GN.Left));']
            if self.ctl:
                B += ['   Tr ("  ctl" & Pay.Adj_Count\'Image & Pay.Fin_Count\'Image & Eq_Count\'Image);']
            B += ['exception', '   when E : others => Tr ("checkpoint: " & Exception_Information (E));', 'end;']
        if self.tasks:
            #  (in a program without nuke helpers, the object held by the
            #  main task is not the one the task replaces: no interference)
            B += ['begin',
                  '   GTs := Leaf\'(K => 1, S => "gate", others => <>);',
                  '   GHold := Leaf\'(K => 2, S => "hold", others => <>);',
                  '   Hold_Gate (%s.S, %s);' % (('GTs', 'True') if self.nuke
                                              else ('GHold', 'False')),
                  '   Tr ("tasks " & Img_L (GTs) & Img_L (GHold));',
                  'exception',
                  '   when E : others => Tr ("tasks: " & Exception_Name (E));',
                  'end;',
                  'GTs := null;', 'GHold := null;']
        if self.ctl:
            B += ['Pay.Adj_Nuke := -1; Pay.Fin_Nuke := -1; Pay.Adj_Fault := -1; Pay.Fin_Fault := -1;']
        B += ['G := null; GT := null; GV := null; GL := null; LH := null; LT := null; LV := null;',
              'GH := Holder\'(others => <>); GA := (others => null); GR := (D => KC, K => 0);',
              'GN := Node\'(others => <>); LR := (D => KC, K => 0); LN := Node\'(others => <>);']
        if self.ctl:
            B += ['Tr ("end ctl" & Pay.Adj_Count\'Image & Pay.Fin_Count\'Image);']
        B += ['Tr ("end");']
        prog = S + ind(D) + ['begin'] + ind(B) + [
            'exception',
            '   when E : others => Tr ("UNHANDLED " & Exception_Information (E));',
            'end %s;' % name]
        return render(prog)


def ind(lines):
    return [('   ' + l) if isinstance(l, str) else l for l in lines]


def render(lines):
    out, spans, stack = [], [], []
    for l in lines:
        if isinstance(l, tuple):
            if l[0] == 'B':
                stack.append(len(out) + 1)
            else:
                spans.append((stack.pop(), len(out)))
        else:
            out.append(l)
    return '\n'.join(out) + '\n', spans


def main():
    seed = int(sys.argv[1])
    outdir = sys.argv[2]
    opts = sys.argv[3:]
    nuke = '--nuke' in opts or ('--no-nuke' not in opts and seed % 2 == 1)
    g = Gen(seed, nuke, allow_known='--allow-known' in opts)
    text, spans = g.program()
    base = '%s/fz_%d' % (outdir, seed)
    with open(base + '.adb', 'w') as f:
        f.write(text)
    units = []
    if g.multi:
        spec, body = g.lib_units()
        for ext, txt in (('ads', spec), ('adb', body)):
            fn = 'fz_%d_lib.%s' % (seed, ext)
            with open('%s/%s' % (outdir, fn), 'w') as f:
                f.write(txt)
            units.append(fn)
    with open(base + '.json', 'w') as f:
        json.dump({'seed': seed, 'nuke': nuke, 'ctl': g.ctl, 'units': units,
                   'user_eq': g.user_eq, 'spans': spans,
                   'features': sorted(g.features),
                   'lines': text.count('\n')}, f)


if __name__ == '__main__':
    main()
