#!/usr/bin/env python3
#  gen-pin-coverage.py -- region coverage matrix of the interference check
#  (pins) of optional objects, as regression tests for tools/run-tests.sh.
#
#  Origin: the probe table below is a copy of the one of the review
#  generator tools/review7/a/cov/gen.py (258 probes; c_null_shared, which
#  is the same code as c_asg_agg_pos, is dropped automatically; the body
#  of c_accept_family_idx handles the Tasking_Error of its caller, see
#  there). Each probe: "a callee
#  releases the owner of a by-reference actual through a global (Cov_Pk.Kill,
#  KillO, KillH, KillF, ...) and then uses its actual", in one syntactic
#  context (statement, declaration, contract, tasking construct, ...). The
#  required behaviour is: Program_Error ("optional object is in use"), or
#  Constraint_Error (access check on a null optional), never an invalid
#  memory access; a construct that the compiler cannot protect must be
#  rejected with "optional object used in a construct where interference
#  cannot be checked (not yet supported)". A few probes have no
#  interference ("clean" below) and must run without exception.
#
#  Files written by "generate":
#    tests/optional/opt_cov_<probe>.adb     one test per probe (main unit
#                                           Opt_Cov_<Probe>; the "c_" prefix
#                                           of the review name is dropped)
#    tests/optional/support/cov_pk.ads/adb  common support (copy of the
#                                           review's Pk, renamed, which also
#                                           frees its junk at the end so
#                                           that the tests can be valgrind
#                                           leak-checked)
#    tests/optional/support/cov_lch.ads/adb last chance handler for the
#                                           probes that raise during library
#                                           elaboration (prints the
#                                           exception, exit status 0)
#    tests/optional/support/cov_*.ad[sb]    helper units of single probes
#                                           (review name c_* renamed cov_*)
#
#  The test directives (TEST/OUTPUT/VALGRIND...) are NOT computed by
#  "generate": they come from the expectation file
#  tools/gen-pin-coverage.expect.json, which "classify" writes by building
#  and running every probe with the installed compiler. Generation from the
#  table and the expectation file is deterministic.
#
#  Usage:
#    tools/gen-pin-coverage.py classify [-j N] [--mutate-suppress] [probe ...]
#        Build every probe (or the ones named, review names c_*) at -O0 and
#        -O2 (and -O2 -gnatn for the probes marked gnatn), run it twice and
#        under valgrind, and record the result in the expectation file
#        (only the probes named are updated). Prints the defects.
#        --mutate-suppress: also build every probe that raises at -O0 with
#        pragma Suppress (Interference_Check) and record its output: a probe
#        with the same output does not test the check (the test file says
#        so, and "report" marks it "[check not needed]").
#    tools/gen-pin-coverage.py generate
#        Write the test files from the table and the expectation file;
#        removes generated opt_cov_*.adb files of probes that are no longer
#        emitted.
#    tools/gen-pin-coverage.py report
#        Print the state of every probe from the expectation file.
#    tools/gen-pin-coverage.py emit <probe> <dir>
#        Write one probe and its support units into <dir> and print the
#        commands that build and run it (to reproduce a result by hand).
#
#  Classification of one probe at one optimization level ("classify"):
#    rejected   the build fails and every error line is the verifier error
#               "interference cannot be checked"           -> TEST: error
#    run        the program builds, exits with status 0, its output is the
#               same in two runs, contains "PE ok" or "CE ok" (or only "no
#               exception" for a probe marked clean), no "read after kill"
#               (except "read after kill N: <v>" with v /= -1, a read of a
#               by-copy Integer), no "JUNK", no "other", the Program_Error
#               is the one of the check ("optional object is in use",
#               possibly as "finalize/adjust raised exception"), the
#               Constraint_Error is an access check, and valgrind
#               reports no error and no leak (VALGRIND; VALGRIND-TASKING for
#               probes with tasks, protected objects, delay or select,
#               VALGRIND-ACCESS only for the probes that end in the last
#               chance handler, whose library-level objects are not
#               finalized)                                 -> TEST: run
#    The probe source the tests contain is exactly the one classified: the
#    directives are appended after the unit, so they do not move the line
#    numbers that appear in Constraint_Error messages.
#    defect     anything else (invalid access, read after kill, junk, no
#               exception where one is expected, other exception, bug box,
#               other compile error, timeout, leak, nondeterministic output,
#               state differs between levels): the probe is NOT emitted;
#               "classify" prints it and "report" lists it.
#
#  IMPORTANT: the expectation file is the reviewed reference. When the
#  compiler changes and "classify" changes an expectation (a probe moves
#  between states, an output line changes), the change must be reviewed
#  (git diff of tools/gen-pin-coverage.expect.json and of the tests) and
#  justified; do not blindly re-run classify + generate to make failing
#  tests pass: a test that fails may be a regression of the check.

import json, os, re, shutil, subprocess, sys, tempfile, textwrap
import concurrent.futures

ROOT = os.environ.get('GNAT_OPT_ROOT', os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TESTDIR = os.path.join(ROOT, 'tests', 'optional')
SUPPORT = os.path.join(TESTDIR, 'support')
EXPECT = os.path.join(ROOT, 'tools', 'gen-pin-coverage.expect.json')
INSTALL_BIN = os.path.join(ROOT, 'gcc', 'install', 'bin')
VALGRIND = '/usr/bin/valgrind'
ALLOW_LIST = os.path.join(ROOT, 'tools', 'valgrind-tasking-allow.txt')
GEN_MARK = '--  Generated by tools/gen-pin-coverage.py'
#  Probes whose first "read after kill" reads a copy made before the kill
#  (not the released storage), see classify_level
#  (c_dyn_pred_obj: V : PS := X.S; the predicate of PS is checked on the
#  copy V, which Use_SB reads after it has killed X: no interference)
COPY_READS = {'c_post_old', 'c_dyn_pred_obj'}

VERIFIER_ERR = 'interference cannot be checked'
#  continuation lines of the verifier error (the call found in the lifetime
#  of the reference, the possible fix, a reference shared by two constructs)
VERIFIER_CONT = ('may release or replace the object while the reference',
                 'possible fix: copy the value into a constant',
                 'the reference is shared by two constructs')

def verifier_line(l):
    return VERIFIER_ERR in l or any(c in l for c in VERIFIER_CONT)

#  Probes without interference (their review result was "clean"): they must
#  run without exception.
#  c_null_shared2: since review 8 (FP3) the by-copy reads X.S (2) and
#  X.S (3) are evaluated into constants before the call of KillC (one of
#  the orders that the RM allows for the actuals), so there is no
#  interference left; c_null_shared3 keeps the shared slot (by-reference
#  actuals).
CLEAN = {'c_atc_trigger_p', 'c_atc_trigger_ok', 'c_attr_prefix',
         'c_ctl_decl_arg', 'c_ctl_transient', 'c_null_shared2',
         'c_dyn_pred_obj'}

#  Probes whose program does not terminate when the check is suppressed by
#  -gnatp (RUN_EXTRA_SWITCHES=-gnatp): a task waits for the Program_Error
GNATP_HANG = {'c_accept_family_idx'}

TEMPLATE = '''\
{mark} from the probe table of
--  tools/review7/a/cov/gen.py (probe {pname}); do not edit, change the
--  generator and its reviewed expectations (see its header) instead.
--  Region coverage of the interference check: {comment}
{lch}with Cov_Pk; use Cov_Pk;
with Ada.Exceptions; use Ada.Exceptions;
{withs}procedure {Name} is
{prelude}begin
   Reset; Reset_Outer; Reset_H;
   declare
{decls}   begin
{body}   end;
   Report ("no exception");
exception
   when E : Program_Error => Report ("PE ok: " & Exception_Message (E));
   when E : Constraint_Error =>
      Report ("CE ok: " & Exception_Message (E));
   when E : others => Report ("other: " & Exception_Information (E));
end {Name};
'''

def ind(s, n):
    s = textwrap.dedent(s).strip('\n')
    if not s:
        return ''
    return '\n'.join((' ' * n + l) if l.strip() else '' for l in s.split('\n')) + '\n'

# ===================================================================
#  Probe table (copied from tools/review7/a/cov/gen.py).
# ===================================================================
P = []
def probe(name, comment, body='', decls='', prelude='', flags='', gnatn=False,
          units=None, withs='', raw=None):
    P.append(dict(name=name, comment=comment, body=body, decls=decls,
                  prelude=prelude, flags=flags, gnatn=gnatn, units=units or {},
                  withs=withs, raw=raw))

#  Helper: a task with entries taking by-reference strings
TASK_PRE = '''
task T is
   entry E (S : in out String);
   entry E0;
end T;
task body T is
begin
   select
      accept E (S : in out String) do
         Kill;
         S (S'First) := 'z';
         Report ("read after kill: " & S (S'First .. S'First + 3));
      end E;
   or
      accept E0;
   or
      terminate;
   end select;
exception
   when Program_Error => null;
end T;
'''

PROT_PRE = '''
protected P is
   procedure Q (S : in out String);
   function F (S : String) return Integer;
   entry E (S : in out String);
   entry E0;
   entry E1 (S : in out String);
   entry E2 (S : in out String);
   entry Fam (Boolean) (S : in out String);
   entry Bar;
private
   C : Integer := 0;
end P;
protected body P is
   procedure Q (S : in out String) is
   begin
      Kill;
      S (S'First) := 'z';
      Report ("read after kill: " & S (S'First .. S'First + 3));
   end Q;
   function F (S : String) return Integer is
   begin
      Kill;
      Report ("read after kill: " & S (S'First .. S'First + 3));
      return 1;
   end F;
   entry E (S : in out String) when True is
   begin
      Kill;
      S (S'First) := 'z';
      Report ("read after kill: " & S (S'First .. S'First + 3));
   end E;
   entry E0 when True is begin null; end E0;
   entry E1 (S : in out String) when True is
   begin
      requeue E2;
   end E1;
   entry E2 (S : in out String) when True is
   begin
      Kill;
      S (S'First) := 'z';
      Report ("read after kill: " & S (S'First .. S'First + 3));
   end E2;
   entry Fam (for B in Boolean) (S : in out String) when True is
   begin
      Kill;
      Report ("read after kill: " & S (S'First .. S'First + 3));
   end Fam;
   entry Bar when Use_SB (X.S) is begin null; end Bar;
end P;
'''

# ---------------------------------------------------------------- statements
probe('c_loop_body', 'statement in a loop body (template)',
      body='for I in 1 .. 1 loop\n   Touch (X.S);\nend loop;', gnatn=True)
probe('c_call', 'procedure call statement', body='Touch (X.S);', gnatn=True)
probe('c_asg_src', 'assignment, source calls user code on X.S',
      decls='V : Integer;', body='V := Use_S (X.S);', gnatn=True)
probe('c_asg_src_tgt', 'assignment X.S (1 .. 3) := Use_SS (X.S)',
      body='X.S (1 .. 3) := Use_SS (X.S);')
probe('c_asg_tgt_idx', 'assignment target X.S (I) with index calling Use_S (X.S)',
      body="X.S (Use_S (X.S) - 96) := 'q';")
probe('c_asg_tgt_idxk', 'assignment target X.S (KillF)',
      body="X.S (KillF) := 'q';")
probe('c_asg_slice_srck', 'assignment X.S (1 .. 3) := KillS',
      body='X.S (1 .. 3) := KillS;')
probe('c_asg_agg_in_place', 'assignment X.S := (others => KillC)',
      body='X.S := (others => KillC);')
probe('c_asg_agg_pos', 'assignment X.S (1 .. 3) := (KillC, X.S (2), X.S (3))',
      body='X.S (1 .. 3) := (KillC, X.S (2), X.S (3));')
probe('c_asg_target_name', 'assignment X.N := @ + KillF',
      body='X.N := @ + KillF;')
probe('c_asg_target_name_s', 'assignment X.S := @ (2 .. 64) & KillC',
      body='X.S := @ (2 .. 64) & KillC;')
probe('c_asg_target_name_call', 'assignment X.S (1 .. 3) := Use_SS (@)',
      body='X.S (1 .. 3) := Use_SS (@);')
probe('c_asg_whole', 'assignment X := (S => X.S, N => KillF)',
      body='X := (S => X.S, N => KillF);')
probe('c_asg_concat', 'object initialized by X.S & KillS',
      decls='V : constant String := X.S & KillS;',
      body='Report ("value: " & V (1 .. 4));')
probe('c_asg_eq', 'equality X.S = KillS & ... in assignment',
      decls='B : Boolean;', body="B := X.S = KillS & (4 .. 64 => 'a');\nReport (B'Image);")
probe('c_if_cond', 'if condition', body='if Use_SB (X.S) then null; end if;', gnatn=True)
probe('c_elsif_cond', 'elsif condition',
      body='if X = null then null; elsif Use_SB (X.S) then null; end if;')
probe('c_if_stmts', 'statement in if branch',
      body='if X.N = 7 then Touch (X.S); end if;')
probe('c_case_sel', 'case selector',
      body='case Use_S (X.S) is when others => null; end case;')
probe('c_case_alt', 'statement in case alternative',
      body='case X.N is when 7 => Touch (X.S); when others => null; end case;')
probe('c_while', 'while condition',
      body='while Use_SB (X.S) loop exit; end loop;', gnatn=True)
probe('c_for_hi', 'for loop range bound', body='for I in 1 .. Use_S (X.S) loop exit; end loop;',
      gnatn=True)
probe('c_for_rev', 'reverse for loop range bound',
      body='for I in reverse Use_S (X.S) .. 200 loop exit; end loop;')
probe('c_for_subtype', 'for loop over subtype indication with dynamic bound',
      body='for I in Integer range 1 .. Use_S (X.S) loop exit; end loop;')
probe('c_for_attr_range', 'for I in X.S\'Range with body touching X.S',
      body='for I in X.S\'Range loop\n   Touch (X.S);\n   exit;\nend loop;')
probe('c_for_of', 'for E of X.S, body kills',
      body="for E of X.S loop\n   Kill;\n   Report (\"read after kill: \" & E);\nend loop;", gnatn=True)
probe('c_for_of_rev', 'for E of reverse X.S, body kills',
      body="for E of reverse X.S loop\n   Kill;\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_for_of_asg', 'for E of X.S loop E := KillC',
      body="for E of X.S loop\n   E := KillC;\nend loop;")
probe('c_for_of_filter', 'for E of X.S when Id (E) (iterator filter kills)',
      body="for E of X.S when Id (E) loop\n   Report (\"read after kill: \" & E);\n   exit when X = null;\nend loop;", gnatn=True)
probe('c_for_range_filter', 'for I in 1 .. 2 when Use_SB (X.S)',
      body='for I in 1 .. 2 when Use_SB (X.S) loop\n   Report ("body");\nend loop;', gnatn=True)
probe('c_for_attr_filter', 'for I in X.S\'Range when Use_SB (X.S)',
      body='for I in X.S\'Range when Use_SB (X.S) loop\n   exit;\nend loop;')
probe('c_for_slice', 'for E of X.S (1 .. 10), body kills',
      body="for E of X.S (1 .. 10) loop\n   Kill;\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_for_of_outer', 'for E of Outer.Inner.S, body kills Outer',
      body="for E of Outer.Inner.S loop\n   KillO;\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_exit_when', 'exit when condition',
      body='loop\n   exit when Use_SB (X.S);\nend loop;')
probe('c_named_nested', 'named nested loops, statement and exit',
      body='''
L1 : for I in 1 .. 1 loop
   L2 : for J in 1 .. 1 loop
      exit L1 when not Use_SB (X.S);
   end loop L2;
end loop L1;''')
probe('c_nested_stmt', 'nested loops, statement in inner loop',
      body='for I in 1 .. 1 loop\n   while True loop\n      Touch (X.S);\n      exit;\n   end loop;\nend loop;')
probe('c_loop_in_block', 'loop in declare block',
      body='declare\n   K : Integer := 0;\nbegin\n   loop\n      Touch (X.S);\n      exit;\n   end loop;\nend;')
probe('c_loop_in_handler', 'loop in exception handler',
      body='''
begin
   raise Tasking_Error;
exception
   when Tasking_Error =>
      for I in 1 .. 1 loop
         Touch (X.S);
      end loop;
end;''')
probe('c_handler_stmt', 'statement in exception handler with choice parameter',
      body='''
begin
   raise Tasking_Error;
exception
   when Ex : others =>
      Touch (X.S);
end;''')
probe('c_return', 'simple return statement',
      prelude='function F return Integer is\nbegin\n   return Use_S (X.S);\nend F;\n',
      decls='V : Integer;', body='V := F;')
probe('c_return_str', 'return of String (secondary stack)',
      prelude='function F return String is\nbegin\n   return Use_SS (X.S);\nend F;\n',
      body='Report (F);')
probe('c_ext_return_init', 'extended return object initialization',
      prelude='function F return Integer is\nbegin\n   return R : Integer := Use_S (X.S) do\n      null;\n   end return;\nend F;\n',
      decls='V : Integer;', body='V := F;')
probe('c_ext_return_body', 'extended return body statement',
      prelude='function F return Integer is\nbegin\n   return R : Integer := 0 do\n      R := Use_S (X.S);\n   end return;\nend F;\n',
      decls='V : Integer;', body='V := F;')
probe('c_ext_return_str', 'extended return of String initialized from X.S, body kills',
      prelude='function F return String is\nbegin\n   return R : String := Use_SS (X.S) do\n      null;\n   end return;\nend F;\n',
      body='Report (F);')
probe('c_goto', 'statement after a label',
      body='goto L;\n<<L>> Touch (X.S);')
probe('c_raise_with', 'raise with message expression',
      body='raise Tasking_Error with Use_SS (X.S);')
probe('c_raise_expr', 'raise expression in an if expression',
      decls='V : Integer;',
      body='V := (if Use_SB (X.S) then 1 else raise Tasking_Error with Use_SS (X.S));')
probe('c_delay', 'delay statement expression',
      body='delay Duration (Use_S (X.S) - 97);')
probe('c_delay_until', 'delay until expression',
      withs='with Ada.Calendar; use Ada.Calendar;\n',
      body='delay until Clock + Duration (Use_S (X.S) - 97);')
probe('c_entry_call', 'task entry call, by-reference actual, accept body kills',
      prelude=TASK_PRE, body='T.E (X.S);')
probe('c_prot_proc', 'protected procedure call', prelude=PROT_PRE, body='P.Q (X.S);')
probe('c_prot_func', 'protected function call', prelude=PROT_PRE,
      decls='V : Integer;', body='V := P.F (X.S);')
probe('c_prot_entry', 'protected entry call', prelude=PROT_PRE, body='P.E (X.S);')
probe('c_prot_family', 'protected entry family call with index from optional',
      prelude=PROT_PRE, body="P.Fam (X.S (1) = 'a') (X.S);")
probe('c_requeue', 'requeue with by-reference parameter', prelude=PROT_PRE,
      body='P.E1 (X.S);')
probe('c_timed_call', 'timed entry call with by-reference actual', prelude=PROT_PRE,
      body='select\n   P.E (X.S);\nor\n   delay 1.0;\nend select;')
probe('c_cond_call', 'conditional entry call with by-reference actual', prelude=PROT_PRE,
      body='select\n   P.E (X.S);\nelse\n   null;\nend select;')
probe('c_timed_call_stmts', 'statements after the call of a timed entry call',
      prelude=PROT_PRE,
      body='select\n   P.E0;\n   Touch (X.S);\nor\n   delay 1.0;\nend select;')
probe('c_timed_call_delay', 'delay expression of a timed entry call',
      prelude=PROT_PRE,
      body='select\n   P.E0;\nor\n   delay Duration (Use_S (X.S) - 97);\nend select;')
probe('c_atc', 'asynchronous select, abortable part statement',
      body='select\n   delay 10.0;\nthen abort\n   Touch (X.S);\nend select;')
probe('c_atc_trigger', 'asynchronous select, triggering entry call with actual',
      prelude=PROT_PRE,
      body='select\n   P.E (X.S);\nthen abort\n   null;\nend select;')
probe('c_entry_barrier', 'entry barrier calling user code on X.S', prelude=PROT_PRE,
      body='P.Bar;')
probe('c_select_guard', 'select alternative guard',
      prelude='''
Done : Boolean := False with Atomic;
task TG is
   entry E;
end TG;
task body TG is
begin
   delay 0.2;
   select
      when Use_SB (X.S) =>
         accept E;
   or
      delay 0.5;
   end select;
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
   when others => Report ("other in task"); Done := True;
end TG;
''', body='while not Done loop delay 0.05; end loop;')
probe('c_accept_body', 'statements in accept body',
      prelude='''
task TA is
   entry E;
end TA;
task body TA is
begin
   accept E do
      Touch (X.S);
   end E;
exception
   when Program_Error => null;
end TA;
''', body='TA.E;')
probe('c_select_alt_stmts', 'statements after accept in select alternative',
      prelude='''
Done : Boolean := False with Atomic;
task TS is
   entry E;
end TS;
task body TS is
begin
   select
      accept E;
      Touch (X.S);
   or
      terminate;
   end select;
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
end TS;
''', body='TS.E;\nwhile not Done loop delay 0.05; end loop;')
probe('c_task_body', 'declaration in a block in a task body',
      prelude='''
Go : Boolean := False with Atomic;
Done : Boolean := False with Atomic;
task TB;
task body TB is
begin
   while not Go loop delay 0.01; end loop;
   declare
      V : Integer := Use_S (X.S);
   begin
      null;
   end;
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
   when others => Report ("other in task"); Done := True;
end TB;
''', body='Go := True;\nwhile not Done loop delay 0.05; end loop;')
probe('c_task_body_stmt', 'statement in task body',
      prelude='''
Go : Boolean := False with Atomic;
Done : Boolean := False with Atomic;
task TB;
task body TB is
begin
   while not Go loop delay 0.01; end loop;
   Touch (X.S);
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
end TB;
''', body='Go := True;\nwhile not Done loop delay 0.05; end loop;')

# ------------------------------------------------------------------ pragmas
probe('c_pragma_debug', 'pragma Debug', flags='-gnata', body='pragma Debug (Touch (X.S));')
probe('c_pragma_assert', 'pragma Assert', flags='-gnata', body='pragma Assert (Use_SB (X.S));')
probe('c_pragma_check', 'pragma Check', flags='-gnata',
      body='pragma Check (Assertion, Use_SB (X.S), Use_SS (X.S));')
probe('c_pragma_assert_msg', 'pragma Assert message', flags='-gnata',
      body='pragma Assert (X.N = 0, Use_SS (X.S));')
probe('c_pragma_assume', 'pragma Assume', flags='-gnata', body='pragma Assume (Use_SB (X.S));')
probe('c_pragma_loop_inv', 'pragma Loop_Invariant', flags='-gnata',
      body='for I in 1 .. 1 loop\n   pragma Loop_Invariant (Use_SB (X.S));\nend loop;')
probe('c_pragma_loop_var', 'pragma Loop_Variant', flags='-gnata',
      body='for I in 1 .. 2 loop\n   pragma Loop_Variant (Increases => Use_S (X.S) + I);\n   exit when X = null;\nend loop;')
probe('c_pragma_decl', 'pragma Assert in declarative part', flags='-gnata',
      decls='pragma Assert (Use_SB (X.S));')

# ------------------------------------------------------------- declarations
probe('c_decl_var', 'variable declaration initial expression',
      decls='V : Integer := Use_S (X.S);', gnatn=True)
probe('c_decl_const_str', 'constant String declaration',
      decls='C : constant String := Use_SS (X.S);')
probe('c_decl_in_stmts', 'declaration in nested block in statements',
      body='declare\n   V : Integer := Use_S (X.S);\nbegin\n   null;\nend;')
probe('c_decl_constraint', 'object declaration with dynamic constraint',
      decls='V : String (1 .. Use_S (X.S) - 90);')
probe('c_decl_anon_array', 'anonymous array object with dynamic bound',
      decls='V : array (1 .. Use_S (X.S) - 90) of Integer;')
probe('c_subtype', 'subtype with dynamic bound',
      decls='subtype ST is String (1 .. Use_S (X.S) - 90);')
probe('c_subtype_range', 'scalar subtype with dynamic range',
      decls='subtype SI is Integer range 1 .. Use_S (X.S);')
probe('c_array_type', 'array type with dynamic bound',
      decls='type AT1 is array (1 .. Use_S (X.S) - 90) of Integer;\nV : AT1;')
probe('c_array_type_idx', 'array type with dynamic index subtype',
      decls='type AT1 is array (Integer range 1 .. Use_S (X.S) - 90) of Integer;')
probe('c_derived_type', 'derived type with dynamic constraint',
      decls='type DT is new String (1 .. Use_S (X.S) - 90);')
probe('c_rec_comp_constraint', 'record type component with dynamic constraint',
      decls='type R3 is record\n   C : String (1 .. Use_S (X.S) - 90);\nend record;\nV : R3;')
probe('c_rec_comp_discr', 'record component with discriminant constraint (positional)',
      decls='type R4 (D : Integer) is record null; end record;\ntype R5 is record\n   C : R4 (Use_S (X.S));\nend record;\nV : R5;')
probe('c_rec_comp_discr_named', 'record component with named discriminant constraint',
      decls='type R4 (D : Integer) is record null; end record;\ntype R5 is record\n   C : R4 (D => Use_S (X.S));\nend record;\nV : R5;')
probe('c_comp_default', 'record component default',
      decls='type R2 is record\n   C : Integer := Use_S (X.S);\nend record;\nV : R2;', gnatn=True)
probe('c_comp_default_str', 'record component default of String type',
      decls='type R2 is record\n   C : String (1 .. 3) := Use_SS (X.S);\nend record;\nV : R2;')
probe('c_discr_default', 'discriminant default',
      decls='type R4 (D : Integer := Use_S (X.S)) is record null; end record;\nV : R4;')
probe('c_param_default', 'parameter default evaluated in caller',
      prelude='procedure Q (N : Integer := Use_S (X.S)) is\nbegin\n   null;\nend Q;\n',
      body='Q;', gnatn=True)
probe('c_param_default_fn', 'function parameter default evaluated in caller',
      prelude='function G (N : Integer := Use_S (X.S)) return Integer is (N);\n',
      decls='V : Integer;', body='V := G;')
probe('c_generic_actual', 'generic formal in object actual',
      prelude='generic\n   V : Integer;\npackage G is\n   W : Integer := V;\nend G;\n',
      decls='package I is new G (Use_S (X.S));')
probe('c_generic_actual_str', 'generic formal in object actual of type String',
      prelude='generic\n   V : String;\npackage G is\n   W : Integer := V\'Length;\nend G;\n',
      decls='package I is new G (Use_SS (X.S));')
probe('c_generic_inout', 'generic formal in out object X.S',
      prelude='generic\n   V : in out String;\npackage G is\n   procedure Q;\nend G;\npackage body G is\n   procedure Q is begin Kill; Report ("read after kill: " & V (1 .. 4)); end Q;\nend G;\n',
      decls='package I is new G (X.S);', body='I.Q;')
probe('c_generic_body', 'generic body using the outer optional (instance)',
      prelude='generic\nprocedure GP;\nprocedure GP is\nbegin\n   Touch (X.S);\nend GP;\nprocedure I is new GP;\n',
      body='I;')
probe('c_generic_body_loop', 'generic body loop over the outer optional (instance)',
      prelude='generic\n   with procedure K;\nprocedure GP;\nprocedure GP is\nbegin\n   for E of X.S loop\n      K;\n      Report ("read after kill: " & E);\n   end loop;\nend GP;\nprocedure I is new GP (Kill);\n',
      body='I;')
probe('c_generic_formal_subp', 'generic formal function called on X.S in instance',
      prelude='generic\n   with function F (S : String) return Integer;\npackage G is\n   W : Integer := F (X.S);\nend G;\n',
      decls='package I is new G (Use_S);')
probe('c_nested_pkg_spec', 'nested package spec declaration',
      decls='package N is\n   V : Integer := Use_S (X.S);\nend N;')
probe('c_nested_pkg_body', 'nested package body statements',
      decls='package N is\n   V : Integer := 0;\nend N;\npackage body N is\nbegin\n   Touch (X.S);\nend N;')
probe('c_nested_pkg_body_decl', 'nested package body declaration',
      decls='package N is\n   V : Integer := 0;\nend N;\npackage body N is\n   W : Integer := Use_S (X.S);\nend N;')
probe('c_task_discr', 'task discriminant',
      prelude='task type TT (D : Integer);\ntask body TT is begin null; end TT;\n',
      decls='T : TT (Use_S (X.S));')
probe('c_prot_comp_default', 'protected component default',
      prelude='protected type PT is\n   procedure Q;\nprivate\n   C : Integer := Use_S (X.S);\nend PT;\nprotected body PT is\n   procedure Q is begin null; end Q;\nend PT;\n',
      decls='V : PT;')
probe('c_task_entry_family_decl', 'task entry family with dynamic bound',
      decls='task TF is\n   entry E (1 .. Use_S (X.S) - 90);\nend TF;\ntask body TF is begin null; end TF;')
probe('c_prot_entry_family_decl', 'protected entry family with dynamic bound',
      decls='''
protected PF is
   entry E (1 .. Use_S (X.S) - 90);
end PF;
protected body PF is
   entry E (for I in 1 .. Use_S (X.S) - 90) when True is begin null; end E;
end PF;''')
probe('c_decl_declare_expr', 'declaration with declare expression',
      decls='V : Integer := (declare C : constant Integer := Use_S (X.S); begin C);')
probe('c_decl_declare_expr2', 'declare expression reading X.S after KillF',
      decls="B : Boolean := (declare C : constant Integer := KillF; begin X.S (1) = 'a');")

# ------------------------------------------------------ contracts / aspects
probe('c_pre', 'precondition', flags='-gnata',
      prelude='procedure Q with Pre => Use_SB (X.S);\nprocedure Q is begin null; end Q;\n',
      body='Q;')
probe('c_post', 'postcondition', flags='-gnata',
      prelude='procedure Q with Post => Use_SB (X.S);\nprocedure Q is begin null; end Q;\n',
      body='Q;')
probe('c_post_old', "postcondition with 'Old", flags='-gnata',
      prelude="procedure Q with Post => Use_SB (X.S'Old) and Use_SB (X.S);\nprocedure Q is begin null; end Q;\n",
      body='Q;')
probe('c_post_old_call', "'Old of a call on X.S", flags='-gnata',
      prelude="procedure Q with Post => Use_S (X.S)'Old > 0;\nprocedure Q is begin null; end Q;\n",
      body='Q;')
probe('c_post_result', "postcondition with 'Result", flags='-gnata',
      prelude="function F return Integer with Post => F'Result = Use_S (X.S);\nfunction F return Integer is (97);\n",
      decls='V : Integer;', body='V := F;')
probe('c_contract_cases', 'Contract_Cases', flags='-gnata',
      prelude='procedure Q with Contract_Cases => (Use_SB (X.S) => True);\nprocedure Q is begin null; end Q;\n',
      body='Q;')
probe('c_pre_param', 'precondition on by-reference parameter that is X.S', flags='-gnata',
      prelude='procedure Q (S : String) with Pre => Use_SB (S);\nprocedure Q (S : String) is begin null; end Q;\n',
      body='Q (X.S);')
probe('c_post_param', 'postcondition on in out parameter that is X.S', flags='-gnata',
      prelude="procedure Q (S : in out String) with Post => Use_SB (S);\nprocedure Q (S : in out String) is begin null; end Q;\n",
      body='Q (X.S);')
probe('c_null_proc_pre', 'null procedure with precondition', flags='-gnata',
      prelude='procedure NP with Pre => Use_SB (X.S);\nprocedure NP is null;\n',
      body='NP;')
probe('c_expr_func', 'expression function',
      prelude='function E return Integer is (Use_S (X.S));\n',
      decls='V : Integer;', body='V := E;', gnatn=True)
probe('c_expr_func_param', 'expression function with by-reference parameter X.S',
      prelude='function E (S : String) return Integer is (Use_S (S) + Character\'Pos (S (2)));\n',
      decls='V : Integer;', body='V := E (X.S);', gnatn=True)
probe('c_dyn_pred_actual', 'Dynamic_Predicate checked on actual X.S', flags='-gnata',
      prelude='subtype PS is String with Dynamic_Predicate => Use_SB (PS);\nprocedure Q (S : in out PS) is begin null; end Q;\n',
      body='Q (X.S);')
probe('c_dyn_pred_inout_int', 'Dynamic_Predicate on in out Integer actual X.N', flags='-gnata',
      prelude='subtype PI is Integer with Dynamic_Predicate => PI > KillF - 100;\nprocedure Q (N : in out PI) is begin N := N + 1; end Q;\n',
      body='Q (X.N);')
probe('c_dyn_pred_obj', 'Dynamic_Predicate on object declaration from X.S', flags='-gnata',
      prelude='subtype PS is String with Dynamic_Predicate => Use_SB (PS);\n',
      decls='V : PS := X.S;')
probe('c_dic', 'Default_Initial_Condition', flags='-gnata',
      units={'c_dic_p.ads': '''with Pk; use Pk;
package C_Dic_P is
   type D is private with Default_Initial_Condition => Use_SB (X.S);
private
   type D is record C : Integer := 0; end record;
end C_Dic_P;
'''}, withs='with C_Dic_P;\n', decls='V : C_Dic_P.D;')
probe('c_type_inv', 'Type_Invariant check on in out part of an optional', flags='-gnata',
      units={'c_inv_p.ads': '''package C_Inv_P is
   type T is private with Type_Invariant => Inv (T);
   function Inv (V : T) return Boolean;
   procedure Q (V : in out T);
   type H2 is record
      C : T;
   end record;
   Y : null or H2;
   procedure Reset_Y;
private
   type T is record
      S : String (1 .. 64) := (others => 'a');
      Armed : Boolean := False;
   end record;
end C_Inv_P;
''', 'c_inv_p.adb': '''with Pk;
package body C_Inv_P is
   function Inv (V : T) return Boolean is
   begin
      if V.Armed then
         Y := null;
         Pk.Kill;
         Pk.Report ("read after kill: " & V.S (1 .. 4));
      end if;
      return True;
   end Inv;
   procedure Q (V : in out T) is
   begin
      V.Armed := True;
   end Q;
   procedure Reset_Y is
   begin
      Y := (C => <>);
   end Reset_Y;
end C_Inv_P;
'''}, withs='with C_Inv_P; use C_Inv_P;\n', body='Reset_Y;\nQ (Y.C);')

# ---------------------------------------------------------- expressions
probe('c_iter_assoc', 'iterated component association',
      prelude='type IA is array (1 .. 3) of Integer;\n',
      decls='V : IA := (for I in 1 .. 3 => Use_S (X.S));')
probe('c_array_agg_of', 'array aggregate iterating over X.S, user code kills',
      decls="V : String := [for C of X.S => (if Id (C) then C else 'x')];",
      body='Report ("value: " & V (1 .. 4));')
probe('c_array_agg_filter', 'array aggregate with filter over X.S',
      prelude='type IA is array (Positive range <>) of Character;\n',
      decls="V : IA := [for C of X.S when Id (C) => C];",
      body='Report ("value: " & V (1) & V (2) & V (3) & V (4));')
probe('c_reduce_attr', "X.S'Reduce with user reducer that kills",
      prelude='function Fn (A : Integer; C : Character) return Integer is\nbegin\n   if Id (C) then return A + Character\'Pos (C); end if;\n   return A;\nend Fn;\n',
      decls="V : Integer := X.S'Reduce (Fn, 0);", body='Report ("value:" & V\'Image);')
probe('c_reduce_seq', "value-sequence 'Reduce over X.S",
      prelude='function Fn (A, C : Integer) return Integer is\nbegin\n   if Id (\'a\') then return A + C; end if;\n   return A;\nend Fn;\n',
      decls="V : Integer := [for C of X.S => Character'Pos (C)]'Reduce (Fn, 0);",
      body='Report ("value:" & V\'Image);')
probe('c_reduce_seq_filter', "value-sequence 'Reduce over X.S with filter",
      decls="V : Integer := [for C of X.S when Id (C) => Character'Pos (C)]'Reduce (\"+\", 0);",
      body='Report ("value:" & V\'Image);')
probe('c_quant_all', 'quantified expression over X.S',
      decls='B : Boolean := (for all C of X.S => Id (C));', body='Report (B\'Image);', gnatn=True)
probe('c_quant_some', 'quantified expression (some) over X.S in if condition',
      body="if (for some C of X.S => not Id (C) or else C = 'J') then Report (\"JUNK\"); end if;")
probe('c_quant_range', 'quantified expression over X.S\'Range',
      decls='B : Boolean := (for all I in X.S\'Range => Id (X.S (I)));')
probe('c_quant_filter', 'quantified expression over X.S with filter',
      decls="B : Boolean := (for all C of X.S when Id (C) => C /= 'J');", body='Report (B\'Image);')
probe('c_if_expr_cond', 'if expression: X.S read after KillB',
      decls='C : Character;', body="C := (if KillB then X.S (1) else 'b');")
probe('c_if_expr_byref', 'if expression yielding X.S passed by reference',
      decls='V : Integer; B : Boolean := True; O : String (1 .. 64) := (others => \'o\');',
      body='V := Use_S ((if B then X.S else O));', gnatn=True)
probe('c_case_expr_byref', 'case expression yielding X.S passed by reference',
      decls='V : Integer; K : Integer := 1; O : String (1 .. 64) := (others => \'o\');',
      body='V := Use_S ((case K is when 1 => X.S, when others => O));')
probe('c_declare_expr_byref', 'declare expression yielding X.S passed by reference',
      decls='V : Integer;', body='V := Use_S ((declare begin X.S));')
probe('c_qualified_byref', 'qualified expression of X.S passed by reference',
      decls='V : Integer;', body="V := Use_S (String'(X.S));")
probe('c_conversion_inout', 'view conversion of X.S as in out actual',
      prelude='type S2 is new String;\nprocedure Q (S : in out S2) is begin Touch (String (S)); end Q;\n',
      body='Q (S2 (X.S));')
probe('c_slice_actual', 'slice of X.S as in out actual', body='Touch (X.S (1 .. 10));')
probe('c_slice_bound_kill', 'slice of X.S with bound calling KillF as actual',
      decls='V : Integer;', body='V := Use_S (X.S (KillF .. 10));')
probe('c_index_kill_actual', 'X.S (KillF) as in out Character actual',
      prelude='procedure QC (C : in out Character) is begin C := \'q\'; end QC;\n',
      body='QC (X.S (KillF));')
probe('c_inout_int', 'X.N as in out Integer actual (by copy)', body='Touch_N (X.N);')
probe('c_nested_opt', 'nested optional Outer.Inner.S, callee releases Outer',
      decls='V : Integer;', body='V := Use_SO (Outer.Inner.S);', gnatn=True)
probe('c_implicit_release', 'H.Inner.S, callee assigns H (implicit release, detach expected)',
      decls='V : Integer;', body='V := Use_SH (H.Inner.S);\nReport ("value:" & V\'Image);')
probe('c_implicit_loop', 'for E of H.Inner.S, body assigns H (detach expected)',
      body="for E of H.Inner.S loop\n   KillH;\n   Report (\"after KillH: \" & E);\n   exit;\nend loop;")
probe('c_interp', 'string interpolation with X.S and KillF',
      body='Report (f"{X.S (1 .. 3)} {KillF} {X.S (1 .. 3)}");')
probe('c_interp_call', 'string interpolation with call on X.S',
      body='Report (f"{Use_S (X.S)}");')
probe('c_short_circuit', 'and then: X.S read after KillB',
      decls='B : Boolean;', body="B := KillB and then X.S (1) = 'a';")
probe('c_membership', 'membership test with user code',
      decls='B : Boolean;', body="B := X.S (1) in KillC | 'b';")
probe('c_attr_prefix', "attribute with X.S prefix and user code argument",
      decls='B : Boolean;', body="B := X.S'Length = KillF;")
probe('c_image_call', "'Image of a call on X.S",
      body="Report (Integer'Image (Use_S (X.S)));")

# --------------------------------------------- controlled / finalization
CTL = {'c_ctl_p.ads': '''with Ada.Finalization;
package C_Ctl_P is
   type Ctl is new Ada.Finalization.Controlled with record
      Armed : Boolean := False;
   end record;
   overriding procedure Finalize (C : in out Ctl);
   function Make return Ctl;
   function Use2 (S : String; C : Ctl) return Integer;
end C_Ctl_P;
''', 'c_ctl_p.adb': '''with Pk;
package body C_Ctl_P is
   overriding procedure Finalize (C : in out Ctl) is
   begin
      if C.Armed then
         C.Armed := False;
         Pk.Kill;
      end if;
   end Finalize;
   function Make return Ctl is
   begin
      return (Ada.Finalization.Controlled with Armed => True);
   end Make;
   function Use2 (S : String; C : Ctl) return Integer is
   begin
      Pk.Report ("in Use2: " & S (S'First .. S'First + 3));
      return 1;
   end Use2;
end C_Ctl_P;
'''}
probe('c_ctl_transient', 'transient controlled finalized at end of statement',
      units=CTL, withs='with C_Ctl_P; use C_Ctl_P;\n',
      decls='V : Integer;', body='V := Use2 (X.S, Make);\nReport ("X null: " & Boolean\'Image (X = null));')
probe('c_ctl_in_loop', 'for E of X.S, transient controlled in body finalized (kills)',
      units=CTL, withs='with C_Ctl_P; use C_Ctl_P;\n',
      decls='V : Integer;',
      body="for E of X.S loop\n   V := Use2 (\"abcd\", Make);\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_ctl_block_end', 'for E of X.S, block-local controlled finalized at block end',
      units=CTL, withs='with C_Ctl_P; use C_Ctl_P;\n',
      body="for E of X.S loop\n   declare\n      L : Ctl := Make;\n   begin\n      null;\n   end;\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_ctl_decl_arg', 'Touch (X.S) where a controlled temporary of another actual is finalized',
      units=CTL, withs='with C_Ctl_P; use C_Ctl_P;\n',
      prelude='procedure Q2 (S : in out String; N : Integer) is\nbegin\n   Report ("in Q2: " & S (1 .. 4));\nend Q2;\n',
      body='Q2 (X.S, Use2 ("abcd", Make));\nReport ("X null: " & Boolean\'Image (X = null));')

# ------------------------------------------------ library-level elaboration
probe('c_lib_spec', 'library package spec declaration',
      units={'c_lib_spec_p.ads': '''with Pk; use Pk;
package C_Lib_Spec_P is
   D0 : constant Boolean := Reset_B;
   V  : Integer := Use_S (X.S);
end C_Lib_Spec_P;
'''}, withs='with C_Lib_Spec_P;\n', body='null;')
probe('c_lib_body_stmt', 'library package body statements',
      units={'c_lib_body_p.ads': 'package C_Lib_Body_P is\n   pragma Elaborate_Body;\nend C_Lib_Body_P;\n',
             'c_lib_body_p.adb': '''with Pk; use Pk;
package body C_Lib_Body_P is
begin
   Reset;
   Touch (X.S);
   Report ("no exception");
exception
   when Program_Error => Report ("PE ok");
end C_Lib_Body_P;
'''}, withs='with C_Lib_Body_P;\n', body='null;')
probe('c_lib_body_decl', 'library package body declaration',
      units={'c_lib_bdecl_p.ads': 'package C_Lib_Bdecl_P is\n   pragma Elaborate_Body;\nend C_Lib_Bdecl_P;\n',
             'c_lib_bdecl_p.adb': '''with Pk; use Pk;
package body C_Lib_Bdecl_P is
   D0 : constant Boolean := Reset_B;
   V  : Integer := Use_S (X.S);
end C_Lib_Bdecl_P;
'''}, withs='with C_Lib_Bdecl_P;\n', body='null;')
probe('c_lib_subtype', 'library-level subtype with dynamic bound',
      units={'c_lib_sub_p.ads': '''with Pk; use Pk;
package C_Lib_Sub_P is
   D0 : constant Boolean := Reset_B;
   subtype ST is String (1 .. Use_S (X.S) - 90);
end C_Lib_Sub_P;
'''}, withs='with C_Lib_Sub_P;\n', body='null;')
probe('c_lib_array_type', 'library-level array type with dynamic bound',
      units={'c_lib_arr_p.ads': '''with Pk; use Pk;
package C_Lib_Arr_P is
   D0 : constant Boolean := Reset_B;
   type AT1 is array (1 .. Use_S (X.S) - 90) of Integer;
end C_Lib_Arr_P;
'''}, withs='with C_Lib_Arr_P;\n', body='null;')
probe('c_lib_inst', 'library-level instantiation with actual on X.S',
      units={'c_lib_g.ads': 'generic\n   V : Integer;\npackage C_Lib_G is\n   W : Integer := V;\nend C_Lib_G;\n',
             'c_lib_inst_p.ads': 'with Pk; use Pk;\npackage C_Lib_Inst_P is\n   D0 : constant Boolean := Reset_B;\nend C_Lib_Inst_P;\n',
             'c_lib_inst_i.ads': 'with Pk; use Pk; with C_Lib_G; with C_Lib_Inst_P;\npackage C_Lib_Inst_I is new C_Lib_G (Use_S (X.S));\n'},
      withs='with C_Lib_Inst_I;\n', body='null;')


# ------------------------------------------------------------- batch 2
probe('c_requeue_family_idx', 'requeue to entry family with index calling user code on X.S',
      prelude='''
protected PR is
   entry E1;
   entry Fam (Boolean);
end PR;
protected body PR is
   entry E1 when True is
   begin
      requeue Fam (Use_SB (X.S));
   end E1;
   entry Fam (for B in Boolean) when True is begin null; end Fam;
end PR;
''', body='PR.E1;')
probe('c_accept_family_idx', 'accept statement family index calling user code on X.S',
      prelude='''
Done : Boolean := False with Atomic;
task TF is
   entry F (Integer range 0 .. 200);
end TF;
task body TF is
begin
   delay 0.2;
   accept F (Use_S (X.S) - 97);
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
   when E : others => Report ("other in task: " & Exception_Information (E)); Done := True;
end TF;
''',
      #  Adapted (not in the review's table): when the family index raises
      #  Program_Error in TF, TF completes and the queued call of the main
      #  subprogram raises Tasking_Error (RM 9.5.3(21)), which is expected.
      body='begin\n   select\n      TF.F (0);\n   or\n      delay 2.0;\n   end select;\nexception\n   when Tasking_Error => Report ("Tasking_Error (caller)");\nend;\nwhile not Done loop delay 0.05; end loop;')
probe('c_select_accept_family_idx', 'selective accept: accept family index calling user code on X.S',
      prelude='''
Done : Boolean := False with Atomic;
task TF is
   entry F (Integer range 0 .. 200);
end TF;
task body TF is
begin
   delay 0.2;
   select
      accept F (Use_S (X.S) - 97);
   or
      delay 1.0;
   end select;
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
   when E : others => Report ("other in task: " & Exception_Information (E)); Done := True;
end TF;
''', body='while not Done loop delay 0.05; end loop;')
probe('c_select_delay_alt', 'selective accept delay alternative expression',
      prelude='''
Done : Boolean := False with Atomic;
task TD is
   entry E;
end TD;
task body TD is
begin
   delay 0.2;
   select
      accept E;
   or
      delay Duration (Use_S (X.S) - 97);
   end select;
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
   when others => Report ("other in task"); Done := True;
end TD;
''', body='while not Done loop delay 0.05; end loop;')
probe('c_entry_family_call_idx', 'entry family call with index calling user code on X.S',
      prelude=PROT_PRE, decls="O : String (1 .. 64) := (others => 'o');",
      body='P.Fam (Use_SB (X.S)) (O);')
probe('c_abort_idx', 'abort statement with index calling user code on X.S',
      prelude='task type TT is\n   entry E;\nend TT;\ntask body TT is begin select accept E; or terminate; end select; end TT;\nTA : array (0 .. 2) of TT;\n',
      body='abort TA (Use_S (X.S) mod 3);')
probe('c_agg_box_default', 'aggregate with <> using a component default on X.S',
      decls='type R2 is record\n   C : Integer := Use_S (X.S);\n   D : Integer := 0;\nend record;\nV : R2 := (C => <>, D => 1);')
probe('c_agg_others_box', 'array aggregate (others => <>) of record with default on X.S',
      decls='type R2 is record\n   C : Integer := Use_S (X.S);\nend record;\ntype RA is array (1 .. 2) of R2;\nV : RA := (others => <>);')
probe('c_delta_rec', 'record delta aggregate with base X.all-like copy and KillF',
      decls='V : Rec;', body='V := (Rec\'(S => X.S, N => X.N) with delta N => KillF);\nReport ("value: " & V.S (1 .. 4));')
probe('c_delta_arr', 'array delta aggregate (X.S with delta 1 => KillC)',
      decls='V : String (1 .. 64);', body="V := (X.S with delta 1 => KillC);\nReport (\"value: \" & V (1 .. 4));")
probe('c_delta_inplace', 'in-place array delta aggregate X.S := (X.S with delta 1 => KillC)',
      body="X.S := (X.S with delta 1 => KillC);")
probe('c_delta_inplace_rec', 'in-place delta aggregate X := (X with delta N => KillF)',
      body="X := (X with delta N => KillF);")
probe('c_pred_failure', 'Predicate_Failure message expression', flags='-gnata',
      prelude="subtype PI is Integer with Dynamic_Predicate => PI > 100, Predicate_Failure => Use_SS (X.S);\n",
      decls='V : Integer := Integer\'Value ("5");', body='declare\n   W : PI := V;\nbegin\n   null;\nend;')
probe('c_vec_iter', 'for E of Y.V (Vectors) body kills Y',
      withs='with Ada.Containers.Vectors;\n',
      prelude='''
package IV is new Ada.Containers.Vectors (Positive, Integer);
type RV is record
   V : IV.Vector;
end record;
Y : null or RV;
''', body='''
Y := (V => IV.To_Vector (5, 3));
for E of Y.V loop
   Y := null;
   Kill;
   Report ("read after kill N:" & E'Image);
end loop;''')
probe('c_vec_ref', 'Y.V (1) reference (generalized indexing) as in out actual, callee kills Y',
      withs='with Ada.Containers.Vectors;\n',
      prelude='''
package IV is new Ada.Containers.Vectors (Positive, Integer);
type RV is record
   V : IV.Vector;
end record;
Y : null or RV;
procedure TI (N : in out Integer) is
begin
   Y := null;
   Kill;
   N := N + 1;
   Report ("read after kill N:" & N'Image);
end TI;
''', body='''
Y := (V => IV.To_Vector (5, 3));
TI (Y.V (1));''')
probe('c_vec_cursor_loop', 'for C in Y.V.Iterate loop, body kills Y',
      withs='with Ada.Containers.Vectors;\n',
      prelude='''
package IV is new Ada.Containers.Vectors (Positive, Integer);
use IV;
type RV is record
   V : IV.Vector;
end record;
Y : null or RV;
''', body='''
Y := (V => IV.To_Vector (5, 3));
for C in Y.V.Iterate loop
   Y := null;
   Kill;
   Report ("read after kill N:" & Element (C)'Image);
end loop;''')
probe('c_iterable_aspect', 'user Iterable aspect over a part of X, First/Next kill',
      units={'c_itb_p.ads': '''package C_Itb_P is
   type Bag is record
      A : String (1 .. 64) := (others => 'a');
   end record
     with Iterable => (First => First, Next => Next, Has_Element => Has_Element,
                       Element => Element);
   function First (B : Bag) return Positive;
   function Next (B : Bag; C : Positive) return Positive;
   function Has_Element (B : Bag; C : Positive) return Boolean;
   function Element (B : Bag; C : Positive) return Character;
   type HB is record
      B : Bag;
   end record;
   Y : null or HB;
end C_Itb_P;
''', 'c_itb_p.adb': '''with Pk;
package body C_Itb_P is
   function First (B : Bag) return Positive is (1);
   function Next (B : Bag; C : Positive) return Positive is
   begin
      Y := null;
      Pk.Kill;
      Pk.Report ("read after kill: " & B.A (1 .. 4));
      return C + 1;
   end Next;
   function Has_Element (B : Bag; C : Positive) return Boolean is (C <= 3);
   function Element (B : Bag; C : Positive) return Character is (B.A (C));
end C_Itb_P;
'''}, withs='with C_Itb_P; use C_Itb_P;\n',
      body='Y := (B => <>);\nfor E of Y.B loop\n   null;\nend loop;')
probe('c_user_agg', 'container aggregate of a user type (Add_Unnamed kills) iterating X.S',
      units={'c_uag_p.ads': '''package C_Uag_P is
   type Box is record
      Count : Natural := 0;
      Last  : Character := ' ';
   end record
     with Aggregate => (Empty => Empty, Add_Unnamed => Add);
   function Empty return Box is ((0, ' '));
   procedure Add (B : in out Box; C : Character);
end C_Uag_P;
''', 'c_uag_p.adb': '''with Pk;
package body C_Uag_P is
   procedure Add (B : in out Box; C : Character) is
   begin
      if B.Count = 0 then Pk.Kill; end if;
      B.Count := B.Count + 1;
      B.Last := C;
   end Add;
end C_Uag_P;
'''}, withs='with C_Uag_P; use C_Uag_P;\n',
      decls='V : Box := [for C of X.S => C];', body="Report (\"last: \" & V.Last);\nif V.Last = 'J' then Report (\"JUNK\"); end if;")
probe('c_for_of_call', 'for E of Use_SS (X.S) (iterator name is a call)',
      body="for E of Use_SS (X.S) loop\n   null;\nend loop;")
probe('c_case_stmt_in_loop_of', 'case statement inside for E of X.S, alternative kills',
      body="for E of X.S loop\n   case E is\n      when 'a' => Kill;\n      when others => null;\n   end case;\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_return_in_loop_of', 'return from function inside for E of X.S after kill',
      prelude="function F return Character is\nbegin\n   for E of X.S loop\n      Kill;\n      return E;\n   end loop;\n   return ' ';\nend F;\n",
      decls='C : Character;', body="C := F;\nReport (\"read after kill: \" & C);")
probe('c_ext_return_loop_of', 'extended return body: for E of X.S kills',
      prelude="function F return Integer is\nbegin\n   return R : Integer := 0 do\n      for E of X.S loop\n         Kill;\n         R := Character'Pos (E);\n         Report (\"read after kill: \" & E);\n      end loop;\n   end return;\nend F;\n",
      decls='V : Integer;', body='V := F;')
probe('c_while_cond_byref', 'while condition reading X.S after a call in the condition',
      body="while KillB and then X.S (1) = 'a' loop\n   exit;\nend loop;")
probe('c_exit_when_in_of', 'exit when with user code inside for E of X.S',
      body="for E of X.S loop\n   exit when KillB and then E = 'J';\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_declare_expr_loop', 'declare expression in a for E of X.S body',
      decls='V : Integer := 0;',
      body="for E of X.S loop\n   V := (declare K : constant Integer := KillF; begin K + Character'Pos (E));\n   Report (\"read after kill: \" & E);\nend loop;")
probe('c_quant_in_loop_cond', 'quantified expression as while condition',
      body="while (for all C of X.S => Id (C) and then C /= 'J') loop\n   exit;\nend loop;")
probe('c_quant_in_exit', 'quantified expression in exit when',
      body="loop\n   exit when (for some C of X.S => not Id (C) or else C = 'J');\n   exit;\nend loop;")
probe('c_quant_in_pragma', 'quantified expression in pragma Assert', flags='-gnata',
      body="pragma Assert (for all C of X.S => Id (C) and then C /= 'J');")
probe('c_quant_in_case', 'quantified expression in case selector',
      body="case (for all C of X.S => Id (C) and then C /= 'J') is\n   when True => null;\n   when False => Report (\"JUNK\");\nend case;")
probe('c_quant_in_return', 'quantified expression in return / expression function',
      prelude="function F return Boolean is (for all C of X.S => Id (C) and then C /= 'J');\n",
      decls='B : Boolean;', body="B := F;\nif not B then Report (\"JUNK\"); end if;")
probe('c_quant_in_elsif', 'quantified expression in elsif condition',
      body="if X = null then null;\nelsif (for all C of X.S => Id (C) and then C /= 'J') then null;\nelse Report (\"JUNK\");\nend if;")
probe('c_quant_param_default', 'quantified expression in parameter default',
      prelude="procedure Q (B : Boolean := (for all C of X.S => Id (C) and then C /= 'J')) is\nbegin\n   if not B then Report (\"JUNK\"); end if;\nend Q;\n",
      body='Q;')
probe('c_quant_comp_default', 'quantified expression in record component default',
      decls="type R2 is record\n   B : Boolean := (for all C of X.S => Id (C) and then C /= 'J');\nend record;\nV : R2;",
      body='if not V.B then Report ("JUNK"); end if;')
probe('c_quant_in_entry_barrier', 'quantified expression in entry barrier',
      prelude='''
protected PB is
   entry E;
end PB;
protected body PB is
   entry E when (for all C of X.S => Id (C) and then C /= 'J') is begin null; end E;
end PB;
''', body='select\n   PB.E;\nor\n   delay 1.0;\n   Report ("JUNK (barrier false)");\nend select;')
probe('c_quant_in_guard', 'quantified expression in select guard',
      prelude='''
Done : Boolean := False with Atomic;
task TG is
   entry E;
end TG;
task body TG is
begin
   delay 0.2;
   select
      when (for all C of X.S => Id (C) and then C /= 'J') =>
         accept E;
   or
      delay 0.1;
   end select;
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
   when others => Report ("other in task"); Done := True;
end TG;
''', body='while not Done loop delay 0.05; end loop;')
probe('c_quant_in_pre', 'quantified expression in precondition', flags='-gnata',
      prelude="procedure Q with Pre => (for all C of X.S => Id (C) and then C /= 'J');\nprocedure Q is begin null; end Q;\n",
      body='Q;')
probe('c_quant_in_post', 'quantified expression in postcondition', flags='-gnata',
      prelude="procedure Q with Post => (for all C of X.S => Id (C) and then C /= 'J');\nprocedure Q is begin null; end Q;\n",
      body='Q;')
probe('c_quant_in_subtype', 'quantified expression in dynamic predicate', flags='-gnata',
      prelude="subtype PI is Integer with Dynamic_Predicate => (for all C of X.S => Id (C) and then C /= 'J');\n",
      decls='V : PI := 3;')
probe('c_quant_in_for_range', 'quantified expression in for loop range bound',
      body="for I in 1 .. Boolean'Pos (for all C of X.S => Id (C) and then C /= 'J') loop\n   null;\nend loop;")
probe('c_quant_in_array_type', 'quantified expression in array type bound',
      decls="type AT1 is array (1 .. Boolean'Pos (for all C of X.S => Id (C) and then C /= 'J')) of Integer;")
probe('c_quant_in_raise', 'quantified expression in raise with message',
      body="raise Tasking_Error with Boolean'Image (for all C of X.S => Id (C) and then C /= 'J');")
probe('c_quant_in_delay', 'quantified expression in delay',
      body="delay Duration (Boolean'Pos (for all C of X.S => Id (C) and then C /= 'J')) * 0.0;")
probe('c_quant_in_lib', 'quantified expression in library-level declaration',
      units={'c_qlib_p.ads': '''with Pk; use Pk;
package C_Qlib_P is
   D0 : constant Boolean := Reset_B;
   B  : Boolean := (for all C of X.S => Id (C) and then C /= 'J');
end C_Qlib_P;
'''}, withs='with C_Qlib_P;\n', body='if not C_Qlib_P.B then Report ("JUNK"); end if;')
probe('c_reduce_in_cond', "'Reduce over X.S in if condition",
      prelude='function Fn (A : Integer; C : Character) return Integer is\nbegin\n   if Id (C) then return A + Character\'Pos (C); end if;\n   return A;\nend Fn;\n',
      body="if X.S'Reduce (Fn, 0) /= Integer'(97 * 64) then Report (\"JUNK\"); end if;")
probe('c_agg_of_in_call', 'array aggregate over X.S as actual',
      prelude="procedure Q (S : String) is\nbegin\n   if S (S'Last) = 'J' then Report (\"JUNK\"); end if;\nend Q;\n",
      body="Q ([for C of X.S => (if Id (C) then C else 'x')]);")
probe('c_agg_of_in_cond', 'array aggregate over X.S in if condition',
      body="if String'[for C of X.S => (if Id (C) then C else 'x')] /= (1 .. 64 => 'a') then Report (\"JUNK\"); end if;")
probe('c_agg_of_in_return', 'array aggregate over X.S in return',
      prelude="function F return String is\nbegin\n   return [for C of X.S => (if Id (C) then C else 'x')];\nend F;\n",
      body="if F (64) = 'J' then Report (\"JUNK\"); end if;")
probe('c_agg_of_in_comp_default', 'array aggregate over X.S as component default',
      decls="type R2 is record\n   C : String (1 .. 64) := [for C of X.S => (if Id (C) then C else 'x')];\nend record;\nV : R2;",
      body="if V.C (64) = 'J' then Report (\"JUNK\"); end if;")
probe('c_agg_iter_range_in_cond', 'iterated component association reading X.S in a condition',
      prelude="type IA is array (1 .. 3) of Integer;\n", body="if IA'(for I in 1 .. 3 => Use_S (X.S)) /= (1 .. 3 => 97) then null; end if;")

# ------------------------------------------------------------- batch 3
HND = "begin\n   raise Tasking_Error;\nexception\n   when Ex : Tasking_Error =>\n%s\nend;"
def hnd(stmts):
    return HND % textwrap.indent(textwrap.dedent(stmts).strip('\n'), '      ')
probe('c_hnd_choice_call', 'handler with choice parameter: procedure call', body=hnd('Touch (X.S);'), gnatn=True)
probe('c_hnd_nochoice_call', 'handler without choice parameter: procedure call',
      body="begin\n   raise Tasking_Error;\nexception\n   when Tasking_Error =>\n      Touch (X.S);\nend;")
probe('c_hnd_choice_if', 'handler with choice parameter: if condition',
      body=hnd('if Use_SB (X.S) then null; end if;'))
probe('c_hnd_choice_asg', 'handler with choice parameter: assignment',
      decls='V : Integer;', body=hnd('V := Use_S (X.S);'))
probe('c_hnd_choice_while', 'handler with choice parameter: while condition',
      body=hnd('while Use_SB (X.S) loop exit; end loop;'))
probe('c_hnd_choice_case', 'handler with choice parameter: case selector',
      body=hnd('case Use_S (X.S) is when others => null; end case;'))
probe('c_hnd_choice_return', 'handler with choice parameter: return statement',
      prelude="function F return Integer is\nbegin\n   raise Tasking_Error;\nexception\n   when Ex : others =>\n      return Use_S (X.S);\nend F;\n",
      decls='V : Integer;', body='V := F;')
probe('c_hnd_choice_raise', 'handler with choice parameter: raise with message',
      body=hnd('raise Tasking_Error with Use_SS (X.S);'))
probe('c_hnd_choice_pragma', 'handler with choice parameter: pragma Assert', flags='-gnata',
      body=hnd('pragma Assert (Use_SB (X.S));'))
probe('c_hnd_choice_block_decl', 'handler with choice parameter: declaration in nested block',
      body=hnd('declare\n   V : Integer := Use_S (X.S);\nbegin\n   null;\nend;'))
probe('c_hnd_choice_nested_stmt', 'handler with choice parameter: statement in nested if',
      body=hnd('if X.N = 7 then\n   Touch (X.S);\nend if;'))
probe('c_hnd_choice_loop', 'handler with choice parameter: statement in loop',
      body=hnd('for I in 1 .. 1 loop\n   Touch (X.S);\nend loop;'))
probe('c_hnd_choice_for_of', 'handler with choice parameter: for E of X.S, body kills',
      body=hnd('for E of X.S loop\n   Kill;\n   Report ("read after kill: " & E);\nend loop;'))
probe('c_hnd_choice_task', 'task body handler with choice parameter',
      prelude='''
Done : Boolean := False with Atomic;
task TH;
task body TH is
begin
   delay 0.2;
   begin
      raise Tasking_Error;
   exception
      when Ex : others =>
         Touch (X.S);
   end;
   Done := True;
exception
   when E : Program_Error => Report ("PE ok (task): " & Exception_Message (E)); Done := True;
end TH;
''', body='while not Done loop delay 0.05; end loop;')
probe('c_hnd_choice_pkg', 'library package body handler with choice parameter',
      units={'c_hnd_pkg_p.ads': 'package C_Hnd_Pkg_P is\n   pragma Elaborate_Body;\nend C_Hnd_Pkg_P;\n',
             'c_hnd_pkg_p.adb': '''with Pk; use Pk;
package body C_Hnd_Pkg_P is
begin
   Reset;
   begin
      raise Tasking_Error;
   exception
      when Ex : others =>
         Touch (X.S);
   end;
   Report ("no exception");
exception
   when Program_Error => Report ("PE ok");
end C_Hnd_Pkg_P;
'''}, withs='with C_Hnd_Pkg_P;\n', body='null;')
probe('c_hnd_choice_accept', 'accept body handler with choice parameter',
      prelude='''
task TA is
   entry E;
end TA;
task body TA is
begin
   accept E do
      begin
         raise Tasking_Error;
      exception
         when Ex : others =>
            Touch (X.S);
      end;
   end E;
exception
   when Program_Error => null;
end TA;
''', body='TA.E;')
probe('c_hnd_choice_main', 'handler with choice parameter of the subprogram body itself',
      prelude="procedure Q is\nbegin\n   raise Tasking_Error;\nexception\n   when Ex : Tasking_Error =>\n      Touch (X.S);\nend Q;\n",
      body='Q;')

probe('c_dexpr_stmt', 'declare expression in assignment (declaration calls user code on X.S)',
      decls='V : Integer;', body='V := (declare C : constant Integer := Use_S (X.S); begin C);', gnatn=True)
probe('c_dexpr_body_call', 'declare expression body expression calls user code on X.S',
      decls='V : Integer;', body='V := (declare C : constant Integer := 1; begin C + Use_S (X.S));')
probe('c_dexpr_if', 'declare expression in if condition',
      body='if (declare C : constant Boolean := Use_SB (X.S); begin C) then null; end if;')
probe('c_dexpr_actual', 'declare expression as actual of a call',
      prelude='procedure Q (N : Integer) is begin null; end Q;\n',
      body='Q ((declare C : constant Integer := Use_S (X.S); begin C));')
probe('c_dexpr_return', 'declare expression in expression function',
      prelude='function F return Integer is (declare C : constant Integer := Use_S (X.S); begin C);\n',
      decls='V : Integer;', body='V := F;')
probe('c_dexpr_byref_actual', 'declare expression yielding X.S as in out-like by-ref actual',
      body='Report (Use_SS ((declare begin X.S)));')
probe('c_dexpr_rename', 'declare expression with renaming of X.S',
      decls='V : Integer;', body='V := (declare R : String renames X.S; begin Use_S (R));')
probe('c_dexpr_loop_cond', 'declare expression in while condition',
      body='while (declare C : constant Boolean := Use_SB (X.S); begin C) loop exit; end loop;')

probe('c_null_repin', 'loop dereference in region after a kill (repin slot null check)',
      decls='B : Boolean;', body="B := KillB and then (for all I in 1 .. 3 => X.S (I) = 'a');")
#  (c_null_repin2 had "B := (for all ...) and KillB;" first too: its order
#  of evaluation, arbitrary, changes with -gnatVa, which captures the left
#  operand first; the statement kept raises with both orders)
probe('c_null_repin2', 'loop dereference after call in same region (non-short-circuit)',
      decls='B : Boolean;', body="B := KillB and (for all I in 1 .. 3 => X.S (I) = 'a');")
probe('c_null_shared', 'shared slot: X.S (1 .. 3) := (KillC, X.S (2), X.S (3)) (null check)',
      body='X.S (1 .. 3) := (KillC, X.S (2), X.S (3));')
probe('c_null_shared2', 'shared slot: Q (KillC, X.S (2), X.S (3))',
      prelude="procedure Q (A, B, C : Character) is begin Report (\"in Q: \" & A & B & C); end Q;\n",
      body='Q (KillC, X.S (2), X.S (3));')
probe('c_null_shared3', 'shared slot, by-reference actuals: Q (KillC, X.S (2 .. 2), X.S (3 .. 3))',
      prelude="procedure Q (A : Character; B, C : String) is begin Report (\"in Q: \" & A & B & C); end Q;\n",
      body='Q (KillC, X.S (2 .. 2), X.S (3 .. 3));')
probe('c_null_shared_big', 'shared slot, null base + 4 MiB offset: silent read of program memory',
      prelude="type Big is record\n   Pad : String (1 .. 16#401000#);\n   T : String (1 .. 4) := \"abcd\";\nend record;\nY : null or Big;\nfunction KillY return Character is begin Y := null; return 'a'; end KillY;\n",
      decls="R : String (1 .. 3);",
      body="Y := (Pad => <>, T => \"abcd\");\nR := (KillY, Y.T (2), Y.T (3));\nReport (\"JUNK read from null+offset:\" & Character'Pos (R (2))'Image & Character'Pos (R (3))'Image);")
probe('c_null_shared_big_w', 'shared slot, null base + 4 MiB offset: write (target)',
      prelude="type Big is record\n   Pad : String (1 .. 16#401000#);\n   T : String (1 .. 4) := \"abcd\";\nend record;\nY : null or Big;\nfunction KillY return Character is begin Y := null; return 'a'; end KillY;\n",
      body="Y := (Pad => <>, T => \"abcd\");\nY.T (1 .. 3) := (KillY, Y.T (2), Y.T (3));")
probe('c_for_lo_attr', "for I in X.S'First .. Use_S (X.S)",
      body="for I in X.S'First .. Use_S (X.S) loop exit; end loop;")
probe('c_for_in_handler_range', 'for loop bound in a handler',
      body=hnd('for I in 1 .. Use_S (X.S) loop exit; end loop;'))
probe('c_for_nested_range', 'nested for loop bound',
      body='for J in 1 .. 1 loop\n   for I in 1 .. Use_S (X.S) loop exit; end loop;\nend loop;')
probe('c_generic_actual_proc', 'generic subprogram instantiation with actual on X.S',
      prelude='generic\n   V : Integer;\nprocedure GP;\nprocedure GP is begin Report ("V =" & V\'Image); end GP;\n',
      decls='procedure I is new GP (Use_S (X.S));', body='I;')
probe('c_generic_actual_bool', 'generic formal Boolean in object actual',
      prelude='generic\n   V : Boolean;\npackage G is\n   W : Boolean := V;\nend G;\n',
      decls='package I is new G (Use_SB (X.S));')
probe('c_generic_actual_char', 'generic formal Character actual X.S (Use_S (X.S) - 96)',
      prelude='generic\n   V : Character;\npackage G is\n   W : Character := V;\nend G;\n',
      decls='package I is new G (X.S (Use_S (X.S) - 96));')
probe('c_generic_actual_lib', 'library-level generic actual on X.S (scalar)',
      units={'c_lib_g2.ads': 'generic\n   V : Integer;\npackage C_Lib_G2 is\n   W : Integer := V;\nend C_Lib_G2;\n',
             'c_lib_inst2_i.ads': 'with Pk; use Pk; with C_Lib_G2; with C_Lib_Inst_P;\npackage C_Lib_Inst2_I is new C_Lib_G2 (Use_S (X.S));\n',
             'c_lib_inst_p.ads': 'with Pk; use Pk;\npackage C_Lib_Inst_P is\n   D0 : constant Boolean := Reset_B;\nend C_Lib_Inst_P;\n'},
      withs='with C_Lib_Inst2_I;\n', body='null;')
probe('c_rec_variant_constraint', 'record type with array component bound from user code on X.S (in subprogram)',
      prelude='function L return Integer is (Use_S (X.S) - 90);\n',
      decls='type R3 is record\n   C : String (1 .. Use_S (X.S) - 90);\n   D : String (1 .. 2);\nend record;')
probe('c_array_comp_constraint', 'array type of constrained component with dynamic bound',
      decls='type A3 is array (1 .. 2) of String (1 .. Use_S (X.S) - 90);')
probe('c_access_free_type', 'subtype in object declaration via anonymous record? (type decl dynamic digits n/a) - private type full view with dynamic bound',
      decls='package PP is\n   type T is private;\nprivate\n   type T is array (1 .. Use_S (X.S) - 90) of Integer;\nend PP;')
probe('c_task_type_family', 'task type entry family with dynamic bound',
      decls='task type TT is\n   entry E (1 .. Use_S (X.S) - 90);\nend TT;\ntask body TT is begin null; end TT;')
probe('c_prot_family_spec_only', 'protected entry family with dynamic bound (spec), static-conforming body via subtype',
      decls='subtype FI is Integer range 1 .. 2;\nprotected PF is\n   entry E (FI range 1 .. Use_S (X.S) - 95);\nend PF;\nprotected body PF is\n   entry E (for I in FI range 1 .. Use_S (X.S) - 95) when True is begin null; end E;\nend PF;')

# ------------------------------------------------------------- batch 4
probe('c_derived_discr', 'derived type with discriminant constraint from user code on X.S',
      decls='type R4 (D : Integer) is record null; end record;\ntype D2 is new R4 (Use_S (X.S));')
probe('c_for_of_slice_kill', 'for E of X.S (1 .. KillF + 2)',
      body="for E of X.S (1 .. KillF + 2) loop\n   Report (\"read after kill: \" & E);\nend loop;")
#  (review 9: c_atc_trigger_p called an entry without actual; it now
#  passes X.S to an entry that only reads it, with -gnatp and, in
#  c_atc_trigger_ok, with the check on)
PROT_READ_PRE = '''
protected PR is
   entry ER (S : in out String);
end PR;
protected body PR is
   entry ER (S : in out String) when True is
   begin
      Report ("in ER: " & S (S'First .. S'First + 2));
   end ER;
end PR;
'''
probe('c_atc_trigger_p', 'ATC triggering entry call with optional part actual (-gnatp: no pins)', flags='-gnatp',
      prelude=PROT_READ_PRE, body='select\n   PR.ER (X.S);\nthen abort\n   null;\nend select;')
probe('c_atc_trigger_ok', 'ATC triggering entry call with optional part actual, no interference',
      prelude=PROT_READ_PRE, body='select\n   PR.ER (X.S);\nthen abort\n   null;\nend select;')

# ===================================================================
#  End of the probe table. Support units.
# ===================================================================

COV_PK_ADS = '''\
{mark}; do not edit.
--  Common support of the opt_cov_* region coverage probes (copy of the
--  review's tools/review7/a/cov/src/pk.ads, renamed).
--  X is a global optional whose component S is passed by reference; Kill
--  releases X and reuses its memory with junk ('J', -1).
package Cov_Pk is
   type Rec is record
      S : String (1 .. 64) := (others => 'a');
      N : Integer := 7;
   end record;
   X : null or Rec;
   procedure Reset;                         --  X := fresh value
   function Reset_B return Boolean;         --  Reset; return True
   procedure Kill;                          --  X := null, reuse the memory
   function KillF return Integer;           --  Kill; return 1
   function KillB return Boolean;           --  Kill; return True
   function KillC return Character;         --  Kill; return 'a'
   function KillS return String;            --  Kill; return "abc"
   function Use_S (S : String) return Integer;  --  Kill; then read S
   function Use_SB (S : String) return Boolean; --  Kill; then read S; True
   function Use_SS (S : String) return String;  --  Kill; then read S; copy
   procedure Touch (S : in out String);     --  Kill; then write and read S
   procedure Touch_N (N : in out Integer);  --  Kill; then N := N + 1
   function Id (C : Character) return Boolean;  --  Kill on 1st call; True

   --  Nested optional: Outer.Inner.S; KillO releases Outer
   type Holder is record
      Inner : null or Rec;
      M     : Integer := 0;
   end record;
   Outer : null or Holder;
   procedure Reset_Outer;
   procedure KillO;
   function Use_SO (S : String) return Integer;  --  KillO; then read S

   --  H is a plain (non-optional) holder: KillH assigns H as a whole, which
   --  releases H.Inner implicitly (finalization of the old value)
   H : Holder;
   procedure Reset_H;
   procedure KillH;
   function Use_SH (S : String) return Integer;  --  KillH; then read S

   Calls : Natural := 0;
   procedure Report (Msg : String);
end Cov_Pk;
'''

COV_PK_ADB = '''\
{mark}; do not edit.
--  Unlike the review's Pk, the junk blocks are freed (the previous ones
--  after the new ones are allocated, so that the new ones still reuse the
--  memory just released, and all of them at the end of the program) so
--  that the probes can be checked by valgrind for leaks.
with Ada.Finalization;
with Ada.Text_IO;
with Ada.Unchecked_Deallocation;
package body Cov_Pk is
   type Junk_Rec is record
      S : String (1 .. 64) := (others => 'J');
      N : Integer := -1;
   end record;
   type Junk_Ptr is access Junk_Rec;
   Keep : array (1 .. 8) of Junk_Ptr;
   type Junk_Big is record
      Inner : Junk_Rec;
      Pad   : Junk_Rec;
   end record;
   type Big_Ptr is access Junk_Big;
   Keep2 : array (1 .. 8) of Big_Ptr;

   procedure Free is new Ada.Unchecked_Deallocation (Junk_Rec, Junk_Ptr);
   procedure Free is new Ada.Unchecked_Deallocation (Junk_Big, Big_Ptr);

   procedure Junk is
      New_Keep  : array (1 .. 8) of Junk_Ptr;
      New_Keep2 : array (1 .. 8) of Big_Ptr;
   begin
      for K of New_Keep loop K := new Junk_Rec; end loop;
      for K of New_Keep2 loop K := new Junk_Big; end loop;
      for I in Keep'Range loop
         Free (Keep (I));
         Keep (I) := New_Keep (I);
      end loop;
      for I in Keep2'Range loop
         Free (Keep2 (I));
         Keep2 (I) := New_Keep2 (I);
      end loop;
   end Junk;

   type Cleanup is new Ada.Finalization.Limited_Controlled with null record;
   overriding procedure Finalize (C : in out Cleanup);
   overriding procedure Finalize (C : in out Cleanup) is
   begin
      for K of Keep loop Free (K); end loop;
      for K of Keep2 loop Free (K); end loop;
   end Finalize;
   The_Cleanup : Cleanup;

   procedure Report (Msg : String) is
   begin
      Ada.Text_IO.Put_Line (Msg);
   end Report;

   procedure Reset is begin X := (S => (others => 'a'), N => 7); end Reset;
   function Reset_B return Boolean is begin Reset; return True; end Reset_B;
   procedure Kill is
   begin
      X := null;
      Junk;
   end Kill;
   function KillF return Integer is begin Kill; return 1; end KillF;
   function KillB return Boolean is begin Kill; return True; end KillB;
   function KillC return Character is begin Kill; return 'a'; end KillC;
   function KillS return String is begin Kill; return "abc"; end KillS;
   function Use_S (S : String) return Integer is
   begin
      Kill;
      Report ("read after kill: " & S (S'First .. S'First + 3));
      return Character'Pos (S (S'First + 1));
   end Use_S;
   function Use_SB (S : String) return Boolean is
   begin
      Kill;
      Report ("read after kill: " & S (S'First .. S'First + 3));
      return S (S'First + 1) /= 'Q';
   end Use_SB;
   function Use_SS (S : String) return String is
   begin
      Kill;
      Report ("read after kill: " & S (S'First .. S'First + 3));
      return S (S'First .. S'First + 2);
   end Use_SS;
   procedure Touch (S : in out String) is
   begin
      Kill;
      S (S'First) := 'z';
      Report ("read after kill: " & S (S'First .. S'First + 3));
   end Touch;
   procedure Touch_N (N : in out Integer) is
   begin
      Kill;
      N := N + 1;
      Report ("read after kill N:" & N'Image);
   end Touch_N;
   function Id (C : Character) return Boolean is
   begin
      Calls := Calls + 1;
      if Calls = 1 then
         Kill;
      end if;
      return True;
   end Id;

   procedure Reset_Outer is
   begin
      Outer := (Inner => (S => (others => 'a'), N => 7), M => 0);
   end Reset_Outer;
   procedure KillO is
   begin
      Outer := null;
      Junk;
   end KillO;
   function Use_SO (S : String) return Integer is
   begin
      KillO;
      Report ("read after kill: " & S (S'First .. S'First + 3));
      return Character'Pos (S (S'First + 1));
   end Use_SO;

   procedure Reset_H is
   begin
      H := (Inner => (S => (others => 'a'), N => 7), M => 0);
   end Reset_H;
   procedure KillH is
   begin
      H := (Inner => null, M => 1);
      Junk;
   end KillH;
   function Use_SH (S : String) return Integer is
   begin
      KillH;
      Report ("read after kill: " & S (S'First .. S'First + 3));
      return Character'Pos (S (S'First + 1));
   end Use_SH;
end Cov_Pk;
'''

COV_LCH_ADS = '''\
{mark}; do not edit.
--  Last chance handler of the opt_cov_* probes whose exception is raised
--  during the elaboration of a library unit (where no handler of the main
--  subprogram can catch it): prints the exception like the main subprogram
--  of a probe does and ends the program with exit status 0 (1 for an
--  exception other than Program_Error and Constraint_Error). Library-level
--  objects are not finalized then, hence VALGRIND-ACCESS for such probes.
with Ada.Exceptions; use Ada.Exceptions;
package Cov_Lch is
   procedure Last_Chance (E : Exception_Occurrence);
   pragma Export (C, Last_Chance, "__gnat_last_chance_handler");
   pragma No_Return (Last_Chance);
end Cov_Lch;
'''

COV_LCH_ADB = '''\
{mark}; do not edit.
with Cov_Pk;
package body Cov_Lch is
   procedure C_Exit (Status : Integer);
   pragma Import (C, C_Exit, "exit");
   pragma No_Return (C_Exit);
   procedure Last_Chance (E : Exception_Occurrence) is
   begin
      if Exception_Identity (E) = Program_Error'Identity then
         Cov_Pk.Report ("PE ok (unhandled): " & Exception_Message (E));
         C_Exit (0);
      elsif Exception_Identity (E) = Constraint_Error'Identity then
         Cov_Pk.Report ("CE ok (unhandled): " & Exception_Message (E));
         C_Exit (0);
      else
         Cov_Pk.Report ("other (unhandled): " & Exception_Name (E) & ": "
                        & Exception_Message (E));
         C_Exit (1);
      end if;
   end Last_Chance;
end Cov_Lch;
'''

COMMON_UNITS = {'cov_pk.ads': COV_PK_ADS, 'cov_pk.adb': COV_PK_ADB,
                'cov_lch.ads': COV_LCH_ADS, 'cov_lch.adb': COV_LCH_ADB}


# ===================================================================
#  Source generation
# ===================================================================

def test_name(pname):
    """c_foo -> opt_cov_foo"""
    assert pname.startswith('c_')
    return 'opt_cov_' + pname[2:]

def unit_name(fname):
    return '_'.join(w.capitalize() for w in fname.split('_'))

def helper_map():
    """Map of the helper unit names (lower case, without extension) of the
    review (c_*) to their names here (cov_*)."""
    names = set()
    for p in P:
        for f in p['units']:
            names.add(f.rsplit('.', 1)[0])
    return {n: 'cov_' + n[2:] for n in names}

def rename(txt, hmap):
    txt = re.sub(r'\bPk\b', 'Cov_Pk', txt)
    for old in sorted(hmap, key=len, reverse=True):
        def rep(m):
            s = m.group(0)
            return ('Cov' if s[0] == 'C' else 'cov') + s[1:]
        txt = re.sub(r'\b' + old + r'\b', rep, txt, flags=re.I)
    return txt

def dedup():
    """Drop the probes identical to an earlier one (same code)."""
    seen = {}
    kept, dropped = [], []
    for p in P:
        key = (p['body'], p['decls'], p['prelude'], p['flags'], p['withs'],
               tuple(sorted(p['units'].items())))
        if key in seen:
            dropped.append((p['name'], seen[key]))
        else:
            seen[key] = p['name']
            kept.append(p)
    return kept, dropped

PROBES, DROPPED = dedup()
PROBE_BY_NAME = {p['name']: p for p in PROBES}
HMAP = helper_map()

def probe_units(p):
    """{support file name: text} of the helper units of probe p."""
    return {HMAP[f.rsplit('.', 1)[0]] + '.' + f.rsplit('.', 1)[1]:
            rename(t, HMAP) for f, t in p['units'].items()}

def all_helper_units():
    out = {}
    for p in PROBES:
        for f, t in probe_units(p).items():
            if f in out and out[f] != t:
                sys.exit('helper unit %s defined differently by two probes' % f)
            out[f] = t
    for f, t in COMMON_UNITS.items():
        out[f] = t.format(mark=GEN_MARK)
    return out

def is_tasking(p):
    txt = ' '.join([p['prelude'], p['decls'], p['body']] + list(p['units'].values()))
    return re.search(r'\b(task|protected|delay|select)\b', txt, re.I) is not None

def with_files(p):
    files = ['cov_pk.ads', 'cov_pk.adb']
    if p['units']:
        files += ['cov_lch.ads', 'cov_lch.adb']
    files += sorted(probe_units(p))
    return files

def source(p):
    """Text of the probe's main unit, without the test directives (which are
    appended at the end, so that line numbers do not depend on them)."""
    name = test_name(p['name'])
    return TEMPLATE.format(
        mark=GEN_MARK, pname=p['name'],
        comment=p['comment'],
        lch='with Cov_Lch;\n' if p['units'] else '',
        withs=rename(p['withs'], HMAP), Name=unit_name(name),
        prelude=ind(rename(p['prelude'], HMAP), 3),
        decls=ind(rename(p['decls'], HMAP), 6),
        body=ind(rename(p['body'], HMAP), 6) or '         null;\n')

def levels(p):
    lv = ['O0', 'O2']
    if p['gnatn']:
        lv.append('N2')
    return lv

LEVEL_SWITCHES = {'O0': '', 'O2': '-O2', 'N2': '-O2 -gnatn'}

def switches(p, lv):
    sw = '-gnatX0'
    if LEVEL_SWITCHES[lv]:
        sw += ' ' + LEVEL_SWITCHES[lv]
    if p['flags']:
        sw += ' ' + p['flags']
    return sw


# ===================================================================
#  Classification (runs the installed compiler)
# ===================================================================

def run(cmd, cwd, timeout):
    env = dict(os.environ)
    env['PATH'] = INSTALL_BIN + ':' + env.get('PATH', '')
    try:
        r = subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=timeout)
        return r.returncode, r.stdout.decode('latin-1')
    except subprocess.TimeoutExpired as e:
        return 'timeout', (e.stdout or b'').decode('latin-1')

def check_reachable(vg_out):
    """Same as check_reachable of tools/run-tests.sh: every still reachable
    block has a frame matching the allow list."""
    pats = [l.rstrip('\n') for l in open(ALLOW_LIST)
            if l.strip() and not l.startswith('#')]
    bad = 0
    inrec = ok = False
    for line in vg_out.split('\n'):
        if ' are still reachable in loss record ' in line:
            inrec, ok = True, False
            continue
        if inrec and re.search(r'== *$', line):
            if not ok:
                bad += 1
            inrec = False
            continue
        if inrec and any(re.search(pt, line) for pt in pats):
            ok = True
    if inrec and not ok:
        bad += 1
    return bad == 0

def classify_level(p, lv, work):
    """Result dict of probe p at level lv."""
    name = test_name(p['name'])
    d = os.path.join(work, name + '.' + lv)
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d)
    open(os.path.join(d, name + '.adb'), 'w').write(source(p))
    units = all_helper_units()
    for f in with_files(p):
        open(os.path.join(d, f), 'w').write(units[f])
    sw = switches(p, lv).split()
    st, out = run(['gnatmake', '-q'] + sw + [name + '.adb'], d, 600)
    if 'GNAT BUG DETECTED' in out or 'internal compiler error' in out:
        m = re.search(r'\| (.*Error.*|.*error.*) \|', out)
        return dict(state='defect', symptom='bug box: ' + (m.group(1).strip() if m else '?'))
    if st == 'timeout':
        return dict(state='defect', symptom='compiler timeout')
    if st != 0:
        errs = [l for l in out.split('\n') if 'error:' in l]
        if errs and all(verifier_line(l) for l in errs):
            #  the run-tests "error" case compiles the main unit only
            st2, out2 = run(['gcc', '-c'] + sw + [name + '.adb'], d, 600)
            if st2 == 0 or VERIFIER_ERR not in out2:
                return dict(state='defect', symptom='rejected in a helper unit '
                            'only (not testable as an error case): ' + errs[0])
            return dict(state='rejected', errors=len(errs),
                        message=[l for l in out2.split('\n') if 'error:' in l][0])
        return dict(state='defect', symptom='compile error: ' +
                    ' / '.join((errs or out.strip().split('\n'))[:3]))
    exe = './' + name
    outs = []
    for i in range(2):
        st, o = run([exe], d, 120)
        if st == 'timeout':
            return dict(state='defect', symptom='run timeout')
        outs.append((st, o))
    st, o = outs[0]
    lines = o.split('\n')
    if lines and lines[-1] == '':
        lines.pop()
    res = dict(state='run', output=lines)
    if outs[0] != outs[1]:
        return dict(state='defect', symptom='output differs between two runs',
                    output=lines)
    if st != 0:
        return dict(state='defect', symptom='exit status %s' % st, output=lines)
    pe = any(l.startswith('PE ok') for l in lines)
    ce = any(l.startswith('CE ok') for l in lines)
    #  "read after kill N: <v>" is printed by Touch_N and the vector probes
    #  from a by-copy Integer (a local copy, not the released storage): it
    #  is a defect only if the value is the junk -1. Any other "read after
    #  kill" is a read of the released storage.
    #  The probes of COPY_READS first read a copy made before the kill (the
    #  value of X.S'Old): one "read after kill" line of a copy is allowed.
    kills = [l for l in lines
             if 'read after kill' in l and not re.match(r'read after kill N: *-?\d+$', l)
             or re.match(r'read after kill N: *-1$', l)]
    if p['name'] in COPY_READS and len(kills) == 1 and kills[0] == lines[0] \
       and 'JUNK' not in kills[0]:
        kills = []
    if kills:
        return dict(state='defect', symptom='read after kill (no exception before '
                    'the read)', output=lines)
    if any('JUNK' in l for l in lines):
        return dict(state='defect', symptom='junk read', output=lines)
    #  the exception must come from the check: Program_Error of the pins
    #  (possibly wrapped by finalization; the library probes print no
    #  message), Constraint_Error of an access check (null optional)
    for l in lines:
        if l.startswith('PE ok') and ': ' in l and not (
                'optional object is in use' in l
                or 'finalize/adjust raised exception' in l):
            return dict(state='defect', symptom='Program_Error not raised by the '
                        'check: ' + l, output=lines)
        if l.startswith('CE ok') and 'access check failed' not in l:
            return dict(state='defect', symptom='Constraint_Error not raised by an '
                        'access check (probe artifact?): ' + l, output=lines)
    if any(l.startswith('other') for l in lines):
        return dict(state='defect', symptom='other exception', output=lines)
    if not (pe or ce):
        if p['name'] not in CLEAN:
            return dict(state='defect', symptom='no exception where Program_Error '
                        'or Constraint_Error is expected', output=lines)
    elif p['name'] in CLEAN:
        return dict(state='defect', symptom='exception in a probe without '
                    'interference', output=lines)
    res['kind'] = 'PE' if pe else 'CE' if ce else 'clean'
    #  valgrind, like run-tests.sh
    st, vg = run([VALGRIND, '--leak-check=full', '--show-leak-kinds=all',
                  '--num-callers=50', exe], d, 900)
    if st == 'timeout':
        return dict(state='defect', symptom='valgrind timeout', output=lines)
    if 'ERROR SUMMARY: 0 errors' not in vg and not re.search(
            r'Invalid|uninitialised|Mismatched|overlap|Illegal', vg):
        m = re.search(r'in use at exit: ([^\n]*)', vg)
        return dict(state='defect', symptom='valgrind: leak (in use at exit: %s)'
                    % (m.group(1) if m else '?'), output=lines)
    if 'ERROR SUMMARY: 0 errors' not in vg:
        m = re.search(r'== (Invalid \w+[^\n]*|Conditional jump[^\n]*|'
                      r'Use of uninitialised[^\n]*)', vg)
        return dict(state='defect', symptom='valgrind: ' + (m.group(1) if m else
                    'errors'), output=lines)
    lch = any('(unhandled)' in l for l in lines)
    if 'in use at exit: 0 bytes in 0 blocks' in vg:
        res['valgrind'] = 'VALGRIND-TASKING' if is_tasking(p) else 'VALGRIND'
    elif is_tasking(p) and not re.search(
            r'(definitely|indirectly|possibly) lost: [1-9]', vg) \
            and check_reachable(vg):
        res['valgrind'] = 'VALGRIND-TASKING'
    elif lch:
        res['valgrind'] = 'VALGRIND-ACCESS'
    else:
        m = re.search(r'in use at exit: ([^\n]*)', vg)
        return dict(state='defect', symptom='valgrind: leak (in use at exit: %s)'
                    % (m.group(1) if m else '?'), output=lines)
    return res

MUTATE = False   # classify --mutate-suppress

def mutation(p, work):
    """Output of probe p at -O0 with the interference check suppressed
    (pragma Suppress (Interference_Check) in a configuration file): a probe
    whose outcome is the same does not test the check (its exception comes
    from an access check or from the program itself)."""
    name = test_name(p['name'])
    d = os.path.join(work, name + '.mut')
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d)
    open(os.path.join(d, name + '.adb'), 'w').write(source(p))
    open(os.path.join(d, 'supp.adc'), 'w').write(
        'pragma Suppress (Interference_Check);\n')
    units = all_helper_units()
    for f in with_files(p):
        open(os.path.join(d, f), 'w').write(units[f])
    sw = switches(p, 'O0').split() + ['-gnatec=supp.adc']
    st, out = run(['gnatmake', '-q'] + sw + [name + '.adb'], d, 600)
    if st != 0:
        return ['(build failed)']
    st, o = run(['./' + name], d, 120)
    if st == 'timeout':
        return ['(timeout)']
    return o.rstrip('\n').split('\n')

def classify_probe(p, work):
    r = {lv: classify_level(p, lv, work) for lv in levels(p)}
    if MUTATE and r['O0']['state'] == 'run' and r['O0'].get('kind') != 'clean':
        m = mutation(p, work)
        for x in r.values():
            x['suppressed'] = m
    states = {x['state'] for x in r.values()}
    if 'rejected' in states and states != {'rejected'}:
        for lv, x in r.items():
            if x['state'] != 'rejected' and x['state'] != 'defect':
                r[lv] = dict(state='defect', symptom='rejected at some levels '
                             'only (here: %s/%s)' % (x['state'], x.get('kind')),
                             output=x.get('output'))
    return r

def load_expect():
    if os.path.exists(EXPECT):
        return json.load(open(EXPECT))
    return {}

def save_expect(e):
    with open(EXPECT, 'w') as f:
        json.dump(e, f, indent=1, sort_keys=True)
        f.write('\n')

def classify(args):
    global MUTATE
    jobs = 6
    if args[:1] == ['-j']:
        jobs = int(args[1])
        args = args[2:]
    if args[:1] == ['--mutate-suppress']:
        MUTATE = True
        args = args[1:]
    names = args or [p['name'] for p in PROBES]
    for n in names:
        if n not in PROBE_BY_NAME:
            sys.exit('unknown probe ' + n)
    work = tempfile.mkdtemp(prefix='gen-pin-coverage.')
    e = load_expect()
    with concurrent.futures.ThreadPoolExecutor(jobs) as ex:
        futs = {ex.submit(classify_probe, PROBE_BY_NAME[n], work): n for n in names}
        for f in concurrent.futures.as_completed(futs):
            n = futs[f]
            e[n] = f.result()
            print(n, ' '.join('%s=%s' % (lv, x['state'] + ('/' + x['kind'] if 'kind' in x else '')
                                         + (' (' + x['symptom'] + ')' if 'symptom' in x else ''))
                              for lv, x in sorted(e[n].items())), flush=True)
    save_expect(e)
    shutil.rmtree(work, ignore_errors=True)


# ===================================================================
#  Generation
# ===================================================================

def probe_state(r):
    states = {x['state'] for x in r.values()}
    if 'defect' in states:
        return 'defect'
    if states == {'rejected'}:
        return 'rejected'
    return 'run'

def directives(p, r):
    lines = ['']
    st = probe_state(r)
    wl = ' '.join('support/' + f for f in with_files(p))
    if st == 'rejected':
        lines += ['--  Rejected by the compiler (the construct cannot be protected).',
                  '',
                  '--  TEST: error ' + switches(p, 'O0'),
                  '--  WITH: ' + wl,
                  '--  EXPECT: ' + VERIFIER_ERR]
        return '\n'.join(lines) + '\n'
    kinds = sorted({x['kind'] for x in r.values()})
    desc = {'PE': 'Program_Error', 'CE': 'Constraint_Error',
            'clean': 'no exception (no interference)'}
    access = any(x.get('valgrind') == 'VALGRIND-ACCESS' for x in r.values())
    lines.append('--  Expected: ' + ' or '.join(desc[k] for k in kinds)
                 + (', no invalid access.' if access else ', valgrind-clean.'))
    m = r['O0'].get('suppressed')
    if m is not None:
        if m == r['O0']['output']:
            lines += ['--  Mutation check: the same output with the interference '
                      'check',
                      '--  suppressed: this probe does not test the check (the '
                      'exception',
                      '--  comes from an access check or from the program).']
        else:
            lines += ['--  Mutation check: with the interference check '
                      'suppressed, the',
                      '--  output starts with: ' + (m[0] if m else '(nothing)')]
    if access:
        lines += ['--  VALGRIND-ACCESS: the exception is raised during library',
                  '--  elaboration and ends the program in the last chance handler',
                  '--  (support/cov_lch.adb), so library-level objects (Cov_Pk.X, ...)',
                  '--  are not finalized: the leaks are expected, invalid accesses',
                  '--  are still checked.']
    for lv in levels(p):
        x = r[lv]
        lines += ['', '--  TEST: run ' + switches(p, lv)]
        if p['name'] in GNATP_HANG:
            lines.append('--  SKIP-WITH: -gnatp the program waits for the '
                         'Program_Error of the check, which -gnatp suppresses')
        lines += ['--  WITH: ' + wl, '--  ' + x['valgrind']]
        lines += ['--  OUTPUT: ' + l if l else '--  OUTPUT:' for l in x['output']]
    return '\n'.join(lines) + '\n'

def put(path, txt):
    if os.path.exists(path) and open(path).read() == txt:
        return
    with open(path, 'w') as f:
        f.write(txt)

def generate():
    e = load_expect()
    units = all_helper_units()
    os.makedirs(SUPPORT, exist_ok=True)
    needed = set()
    emitted = set()
    for p in PROBES:
        r = e.get(p['name'])
        if r is None or set(r) != set(levels(p)) or probe_state(r) == 'defect':
            continue
        name = test_name(p['name'])
        put(os.path.join(TESTDIR, name + '.adb'), source(p) + directives(p, r))
        emitted.add(name + '.adb')
        needed.update(with_files(p))
    for f in sorted(needed):
        put(os.path.join(SUPPORT, f), units[f])
    #  remove stale generated files
    for f in os.listdir(TESTDIR):
        if f.startswith('opt_cov_') and f.endswith('.adb') and f not in emitted:
            path = os.path.join(TESTDIR, f)
            if open(path).read().startswith(GEN_MARK):
                os.remove(path)
    for f in os.listdir(SUPPORT):
        if f.startswith('cov_') and f not in needed:
            path = os.path.join(SUPPORT, f)
            if GEN_MARK in open(path).read() or f in units:
                os.remove(path)
    print('%d test files, %d support files' % (len(emitted), len(needed)))

def report():
    e = load_expect()
    count = {}
    for p in PROBES:
        r = e.get(p['name'])
        if r is None:
            print('%-30s not classified' % p['name'])
            continue
        st = probe_state(r)
        count[st] = count.get(st, 0) + 1
        if 'suppressed' in r.get('O0', {}):
            info0 = (' [check not needed]' if r['O0']['suppressed'] ==
                     r['O0'].get('output') else ' [check needed]')
        else:
            info0 = ''
        info = info0 + ' '.join('%s=%s' % (lv, x.get('kind', x['state'])
                                   + ('/' + x['valgrind'] if 'valgrind' in x else '')
                                   + (' [' + x['symptom'] + ']' if 'symptom' in x else ''))
                        for lv, x in sorted(r.items()))
        print('%-30s %-8s %s' % (p['name'], st, info))
    print('dropped duplicates:', ', '.join('%s (= %s)' % d for d in DROPPED))
    print(count)

def emit(pname, d):
    """Write probe pname (main unit without directives, and the support
    units it needs) into directory d, to reproduce a result by hand."""
    p = PROBE_BY_NAME[pname]
    os.makedirs(d, exist_ok=True)
    name = test_name(pname)
    open(os.path.join(d, name + '.adb'), 'w').write(source(p))
    units = all_helper_units()
    for f in with_files(p):
        open(os.path.join(d, f), 'w').write(units[f])
    for lv in levels(p):
        print('cd %s && gnatmake -q -f %s %s.adb && ./%s' % (d, switches(p, lv), name, name))

if __name__ == '__main__':
    cmd = sys.argv[1] if len(sys.argv) > 1 else ''
    if cmd == 'classify':
        classify(sys.argv[2:])
    elif cmd == 'generate':
        generate()
    elif cmd == 'report':
        report()
    elif cmd == 'emit' and len(sys.argv) == 4:
        emit(sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__ or 'usage: gen-pin-coverage.py classify|generate|report')
