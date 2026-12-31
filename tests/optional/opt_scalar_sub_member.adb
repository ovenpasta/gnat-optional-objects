--  Membership tests of null or S in S: the range and the predicate of S are
--  tested, also for the subtype of the operand, because the value may have been
--  stored with checks suppressed or the predicate ignored. The operand is
--  evaluated once (the number after the result counts the calls). In a generic
--  body, a test accepted in the template is accepted in the instances.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Sub_Member is
   pragma Suppress (All_Checks);
   Calls : Natural := 0;
   function Id (X : Integer) return Integer is (X);
   subtype E is Integer with Dynamic_Predicate => E mod 2 = 0;
   subtype S is Integer range 1 .. 5;
   subtype P is S with Static_Predicate => P in 1 | 3;
   subtype Oe is null or E;
   subtype Os is null or S;
   subtype Op is null or P;
   pragma Assertion_Policy (Ignore);
   function Fe (X : Integer) return Oe is begin Calls := Calls + 1; return Id (X); end Fe;
   function Fs (X : Integer) return Os is begin Calls := Calls + 1; return Id (X); end Fs;
   function Fp (X : Integer) return Op is begin Calls := Calls + 1; return Id (X); end Fp;
   function Fn return Os is begin Calls := Calls + 1; return null; end Fn;
   type R is record A : Oe; B : Os; end record;
   Z : R := (Id (3), Id (9));
   V : Os := Id (9) with Volatile;
   procedure T (N : String; B, X : Boolean) is
   begin
      Put_Line (N & " " & B'Image & (if B = X then "" else "  WRONG") & Calls'Image);
      Calls := 0;
   end T;
   function Ef (X : Oe) return Boolean is (X in E);
   function En (X : Oe) return Boolean is (X in null | E);
   generic type Tt is range <>; Lo, Hi : Tt; package G is
      subtype Sg is Integer range Integer (Lo) .. Integer (Hi);
      function Q (X : null or Sg) return Boolean;
   end G;
   package body G is
      function Q (X : null or Sg) return Boolean is (X in Sg);
   end G;
   package Gi is new G (Integer, 1, 5);
   generic Gv : in out Os; function Gm return Boolean;
   function Gm return Boolean is (Gv in S);
   Oi_9 : null or Integer := Id (9);
   Os_4 : Os := Id (4);
   generic with function Gf return Os; function Gn return Boolean;
   function Gn return Boolean is (Gf in S);
   function Fi return null or Integer is (Oi_9);
   function Gm1 is new Gm (Z.B);
   function Gm2 is new Gm (Os_4);
   function Gn1 is new Gn (Fi);
   N : Natural := 0;
begin
   T ("Fe in E", Fe (3) in E, False);
   T ("Fe not in E", Fe (3) not in E, True);
   T ("Fe 4 in E", Fe (4) in E, True);
   T ("Fs in S", Fs (9) in S, False);
   T ("Fs 5 in S", Fs (5) in S, True);
   T ("Fp in P", Fp (2) in P, False);
   T ("Fp 3 in P", Fp (3) in P, True);
   T ("Fn in S", Fn in S, False);
   T ("Fn not in S", Fn not in S, True);
   T ("Fn in Os", Fn in Os, True);
   T ("Fs in Os", Fs (9) in Os, False);
   T ("Fs not in Os", Fs (9) not in Os, True);
   T ("Fe in Oe", Fe (3) in Oe, False);
   T ("V in S", V in S, False);
   T ("V in Os", V in Os, False);
   T ("Z.A set", Z.A in null | E, False);
   T ("Z.B set", Z.B in null | S, False);
   T ("Z.B not set", Z.B not in null | S, True);
   T ("Z.A", Z.A in E, False);
   T ("Z.B", Z.B in S, False);
   T ("Z.B Integer", Z.B in Integer, True);
   T ("Ef", Ef (Z.A), False);
   T ("En", En (Z.A), False);
   T ("Gi", Gi.Q (Z.B), False);
   T ("short", Z.B /= null and then Fs (9) in S, False);
   T ("Gm1", Gm1, False);
   T ("Gm2", Gm2, True);
   T ("Gn1", Gn1, False);
   while Fs (N + 1) in S loop N := N + 1; end loop;
   T ("loop", N = 5, True);
   declare
      B : constant Boolean := Fs (9) in S;
      C : constant Integer := (if Fe (3) in E then 1 else 0);
   begin T ("decl", B, False); T ("ifx", C = 1, False); end;
end Opt_Scalar_Sub_Member;

--  TEST: run -gnatX0
--  OUTPUT: Fe in E FALSE 1
--  OUTPUT: Fe not in E TRUE 1
--  OUTPUT: Fe 4 in E TRUE 1
--  OUTPUT: Fs in S FALSE 1
--  OUTPUT: Fs 5 in S TRUE 1
--  OUTPUT: Fp in P FALSE 1
--  OUTPUT: Fp 3 in P TRUE 1
--  OUTPUT: Fn in S FALSE 1
--  OUTPUT: Fn not in S TRUE 1
--  OUTPUT: Fn in Os TRUE 1
--  OUTPUT: Fs in Os FALSE 1
--  OUTPUT: Fs not in Os TRUE 1
--  OUTPUT: Fe in Oe FALSE 1
--  OUTPUT: V in S FALSE 0
--  OUTPUT: V in Os FALSE 0
--  OUTPUT: Z.A set FALSE 0
--  OUTPUT: Z.B set FALSE 0
--  OUTPUT: Z.B not set TRUE 0
--  OUTPUT: Z.A FALSE 0
--  OUTPUT: Z.B FALSE 0
--  OUTPUT: Z.B Integer TRUE 0
--  OUTPUT: Ef FALSE 0
--  OUTPUT: En FALSE 0
--  OUTPUT: Gi FALSE 0
--  OUTPUT: short FALSE 1
--  OUTPUT: Gm1 FALSE 0
--  OUTPUT: Gm2 TRUE 0
--  OUTPUT: Gn1 FALSE 0
--  OUTPUT: loop TRUE 6
--  OUTPUT: decl FALSE 2
--  OUTPUT: ifx FALSE 0

--  TEST: run -gnatX0 -O2
--  OUTPUT: Fe in E FALSE 1
--  OUTPUT: Fe not in E TRUE 1
--  OUTPUT: Fe 4 in E TRUE 1
--  OUTPUT: Fs in S FALSE 1
--  OUTPUT: Fs 5 in S TRUE 1
--  OUTPUT: Fp in P FALSE 1
--  OUTPUT: Fp 3 in P TRUE 1
--  OUTPUT: Fn in S FALSE 1
--  OUTPUT: Fn not in S TRUE 1
--  OUTPUT: Fn in Os TRUE 1
--  OUTPUT: Fs in Os FALSE 1
--  OUTPUT: Fs not in Os TRUE 1
--  OUTPUT: Fe in Oe FALSE 1
--  OUTPUT: V in S FALSE 0
--  OUTPUT: V in Os FALSE 0
--  OUTPUT: Z.A set FALSE 0
--  OUTPUT: Z.B set FALSE 0
--  OUTPUT: Z.B not set TRUE 0
--  OUTPUT: Z.A FALSE 0
--  OUTPUT: Z.B FALSE 0
--  OUTPUT: Z.B Integer TRUE 0
--  OUTPUT: Ef FALSE 0
--  OUTPUT: En FALSE 0
--  OUTPUT: Gi FALSE 0
--  OUTPUT: short FALSE 1
--  OUTPUT: Gm1 FALSE 0
--  OUTPUT: Gm2 TRUE 0
--  OUTPUT: Gn1 FALSE 0
--  OUTPUT: loop TRUE 6
--  OUTPUT: decl FALSE 2
--  OUTPUT: ifx FALSE 0

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT: Fe in E FALSE 1
--  OUTPUT: Fe not in E TRUE 1
--  OUTPUT: Fe 4 in E TRUE 1
--  OUTPUT: Fs in S FALSE 1
--  OUTPUT: Fs 5 in S TRUE 1
--  OUTPUT: Fp in P FALSE 1
--  OUTPUT: Fp 3 in P TRUE 1
--  OUTPUT: Fn in S FALSE 1
--  OUTPUT: Fn not in S TRUE 1
--  OUTPUT: Fn in Os TRUE 1
--  OUTPUT: Fs in Os FALSE 1
--  OUTPUT: Fs not in Os TRUE 1
--  OUTPUT: Fe in Oe FALSE 1
--  OUTPUT: V in S FALSE 0
--  OUTPUT: V in Os FALSE 0
--  OUTPUT: Z.A set FALSE 0
--  OUTPUT: Z.B set FALSE 0
--  OUTPUT: Z.B not set TRUE 0
--  OUTPUT: Z.A FALSE 0
--  OUTPUT: Z.B FALSE 0
--  OUTPUT: Z.B Integer TRUE 0
--  OUTPUT: Ef FALSE 0
--  OUTPUT: En FALSE 0
--  OUTPUT: Gi FALSE 0
--  OUTPUT: short FALSE 1
--  OUTPUT: Gm1 FALSE 0
--  OUTPUT: Gm2 TRUE 0
--  OUTPUT: Gn1 FALSE 0
--  OUTPUT: loop TRUE 6
--  OUTPUT: decl FALSE 2
--  OUTPUT: ifx FALSE 0
