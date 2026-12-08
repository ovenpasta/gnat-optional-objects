--  Corpus 2 (tools/review7/c/src/d09_interp.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Tree-walking interpreter for a tiny imperative language: expressions
--  and statements are variant records with optional children, statement
--  sequences are optional lists; the environment is a global optional
--  association list updated while parts of the (global) program tree are
--  being executed by reference. Includes while loops, if, assignment,
--  print into a global output buffer, and a "procedure table" of bodies.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D09_Interp is

   type Op is (Lit, Var, Add, Sub, Mul, Less, Eq);

   type Expr (K : Op := Lit) is record
      case K is
         when Lit => Value : Integer;
         when Var => Name : Character;
         when Add | Sub | Mul | Less | Eq =>
            L, R : null or Expr;
      end case;
   end record;
   subtype Ex is null or Expr;

   type Stmt_Kind is (Assign, Print, If_S, While_S, Call);

   type Stmt;
   type Stmt_List is record
      First : null or Stmt;
      Rest  : null or Stmt_List;
   end record;

   type Stmt (K : Stmt_Kind := Print) is record
      case K is
         when Assign =>
            Target : Character;
            Source : Ex;
         when Print =>
            Arg : Ex;
         when If_S | While_S =>
            Cond      : Ex;
            Then_Part : null or Stmt_List;
            Else_Part : null or Stmt_List;   --  unused for While_S
         when Call =>
            Proc : Positive;
      end case;
   end record;
   subtype Block is null or Stmt_List;

   type Binding is record
      Name  : Character;
      Value : Integer;
      Next  : null or Binding;
   end record;

   Env     : null or Binding;
   Out_Buf : String (1 .. 2000);
   Out_Len : Natural := 0;
   Steps   : Natural := 0;

   type Proc_Table is array (1 .. 3) of Block;
   Procs : Proc_Table;
   Main  : Block;

   function Lookup (B : null or Binding; N : Character) return Integer is
     (if B = null then 0 elsif B.Name = N then B.Value else Lookup (B.Next, N));

   procedure Bind (B : in out null or Binding; N : Character; V : Integer) is
   begin
      if B = null then
         B := Binding'(N, V, null);
      elsif B.Name = N then
         B.Value := V;
      else
         Bind (B.Next, N, V);
      end if;
   end Bind;

   function Eval (E : Ex) return Integer is
   begin
      case E.K is
         when Lit => return E.Value;
         when Var => return Lookup (Env, E.Name);
         when Add => return Eval (E.L) + Eval (E.R);
         when Sub => return Eval (E.L) - Eval (E.R);
         when Mul => return Eval (E.L) * Eval (E.R);
         when Less => return Boolean'Pos (Eval (E.L) < Eval (E.R));
         when Eq => return Boolean'Pos (Eval (E.L) = Eval (E.R));
      end case;
   end Eval;

   procedure Emit (S : String) is
   begin
      Out_Buf (Out_Len + 1 .. Out_Len + S'Length) := S;
      Out_Len := Out_Len + S'Length;
   end Emit;

   procedure Exec (B : Block);

   procedure Exec (S : Stmt) is
   begin
      Steps := Steps + 1;
      case S.K is
         when Assign =>
            Bind (Env, S.Target, Eval (S.Source));
         when Print =>
            Emit (Eval (S.Arg)'Image);
         when If_S =>
            if Eval (S.Cond) /= 0 then
               Exec (S.Then_Part);
            else
               Exec (S.Else_Part);
            end if;
         when While_S =>
            while Eval (S.Cond) /= 0 loop
               Exec (S.Then_Part);
            end loop;
         when Call =>
            Exec (Procs (S.Proc));
      end case;
   end Exec;

   procedure Exec (B : Block) is
      Cur : Block := B;
   begin
      --  walk with a cursor copy (iterative) for long sequences
      while Cur /= null loop
         Exec (Cur.First);
         Cur := Cur.Rest;
      end loop;
   end Exec;

   --  builders
   function N (V : Integer) return Ex is (Expr'(Lit, V));
   function V (C : Character) return Ex is (Expr'(Var, C));
   function "+" (A, B : Ex) return Ex is (Expr'(Add, A, B));
   function "-" (A, B : Ex) return Ex is (Expr'(Sub, A, B));
   function "*" (A, B : Ex) return Ex is (Expr'(Mul, A, B));
   function "<" (A, B : Ex) return Ex is (Expr'(Less, A, B));
   function Same (A, B : Ex) return Ex is (Expr'(Eq, A, B));

   function Set (C : Character; E : Ex) return Stmt is (Stmt'(Assign, C, E));
   function Print (E : Ex) return Stmt is (Stmt'(Print, E));
   function Call (P : Positive) return Stmt is (Stmt'(Call, P));
   function Loop_While (C : Ex; B : Block) return Stmt is
     (Stmt'(While_S, C, B, null));
   function If_Then (C : Ex; T, E : Block) return Stmt is (Stmt'(If_S, C, T, E));

   function Seq (S : Stmt; Rest : Block := null) return Block is
     (Stmt_List'(S, Rest));

   procedure Append (B : in out Block; S : Stmt) is
   begin
      if B = null then
         B := Seq (S);
      else
         Append (B.Rest, S);
      end if;
   end Append;

   function Count (B : Block) return Natural is
     (if B = null then 0
      else 1 + (case B.First.K is
                  when If_S | While_S => Count (B.First.Then_Part) + Count (B.First.Else_Part),
                  when others => 0)
             + Count (B.Rest));

   procedure Reset is
   begin
      Env := null;
      Out_Len := 0;
      Steps := 0;
   end Reset;

begin
   --  proc 1: f := f * i; i := i + 1
   Procs (1) := Seq (Set ('f', V ('f') * V ('i')), Seq (Set ('i', V ('i') + N (1))));
   --  proc 2: print n; if n is even then n := n/2 (by subtraction) else n := 3n+1
   Procs (2) := Seq (Print (V ('n')));
   Append (Procs (2), Set ('h', N (0)));
   Append (Procs (2), Set ('m', V ('n')));
   Append (Procs (2), Loop_While (N (1) < V ('m'),
                                   Seq (Set ('m', V ('m') - N (2)),
                                        Seq (Set ('h', V ('h') + N (1))))));
   Append (Procs (2), If_Then (Same (V ('m'), N (0)),
                                Seq (Set ('n', V ('h'))),
                                Seq (Set ('n', N (3) * V ('n') + N (1)))));

   --  main 1: factorial of 10 using proc 1
   Main := Seq (Set ('f', N (1)), Seq (Set ('i', N (1))));
   Append (Main, Loop_While (V ('i') < N (11), Seq (Call (1))));
   Append (Main, Print (V ('f')));
   Exec (Main);
   Put_Line ("fact:" & Out_Buf (1 .. Out_Len) & " steps" & Steps'Image
             & " stmts" & Count (Main)'Image);

   --  main 2: Collatz from 27 until 1, using proc 2
   Reset;
   Main := Seq (Set ('n', N (27)),
                Seq (Loop_While (N (1) < V ('n'), Seq (Call (2)))));
   Exec (Main);
   Put_Line ("collatz length" & Natural'Image (Out_Len) & " steps" & Steps'Image
             & " final n" & Lookup (Env, 'n')'Image);
   Put_Line ("first part:" & Out_Buf (1 .. 30));

   --  self-modifying program: the loop body is replaced between runs
   Reset;
   Main := Seq (Set ('i', N (0)),
                Seq (Loop_While (V ('i') < N (5),
                                 Seq (Print (V ('i')),
                                      Seq (Set ('i', V ('i') + N (1)))))));
   Exec (Main);
   Main.Rest.First.Then_Part.First := Print (V ('i') * V ('i'));
   Exec (Main);
   Put_Line ("rewritten:" & Out_Buf (1 .. Out_Len));
   --  procedure table rotated (copies)
   declare
      Tmp : constant Block := Procs (1);
   begin
      Procs (1) := Procs (2);
      Procs (2) := Procs (3);
      Procs (3) := Tmp;
   end;
   Put_Line ("proc sizes" & Count (Procs (1))'Image & Count (Procs (2))'Image
             & Count (Procs (3))'Image);
   Main := null;
   Procs := (others => null);
   Env := null;
end Opt_Corpus2_D09_Interp;

--  No VALGRIND: valgrind reports "Conditional jump or move depends on uninitialised
--  value(s)" in the size function of a discriminated record at -O0,
--  with -gnatp as well (tools/review7/c/repro/b_uninit_discr.adb);
--  unrelated to the interference check.

--  TEST: run -gnatX0
--  OUTPUT: fact: 3628800 steps 34 stmts 5
--  OUTPUT: collatz length 442 steps 102177 final n 1
--  OUTPUT: first part: 27 82 41 124 62 31 94 47 142 
--  OUTPUT: rewritten: 0 1 2 3 4 0 1 4 9 16
--  OUTPUT: proc sizes 9 0 2

--  TEST: run -gnatX0 -O2
--  OUTPUT: fact: 3628800 steps 34 stmts 5
--  OUTPUT: collatz length 442 steps 102177 final n 1
--  OUTPUT: first part: 27 82 41 124 62 31 94 47 142 
--  OUTPUT: rewritten: 0 1 2 3 4 0 1 4 9 16
--  OUTPUT: proc sizes 9 0 2

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: fact: 3628800 steps 34 stmts 5
--  OUTPUT: collatz length 442 steps 102177 final n 1
--  OUTPUT: first part: 27 82 41 124 62 31 94 47 142 
--  OUTPUT: rewritten: 0 1 2 3 4 0 1 4 9 16
--  OUTPUT: proc sizes 9 0 2

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: fact: 3628800 steps 34 stmts 5
--  OUTPUT: collatz length 442 steps 102177 final n 1
--  OUTPUT: first part: 27 82 41 124 62 31 94 47 142 
--  OUTPUT: rewritten: 0 1 2 3 4 0 1 4 9 16
--  OUTPUT: proc sizes 9 0 2
