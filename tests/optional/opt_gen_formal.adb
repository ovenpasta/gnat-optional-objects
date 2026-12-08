--  Null inclusions of formal types and of types of the template in generic
--  units: a generic package and its generic child unit, a generic unit with
--  a formal package, formal array and derived types, a generic nested in a
--  generic and instantiated inside it, generic subprograms (bodies), and a
--  controlled payload counting its copies and finalizations: moves through
--  the instances copy nothing, and every value is finalized exactly once.

with Ada.Text_IO;       use Ada.Text_IO;
with Opt_Ctl;           use Opt_Ctl;
with Opt_Gf_Gen;
with Opt_Gf_Gen.Child;
with Opt_Gf_Fp;

procedure Opt_Gen_Formal is
   type Arr is array (Positive range <>) of Integer;
   type R is record
      A : Integer;
      C : Opt_Ctl.C;
   end record;
   type R0 is record
      A : Integer;
   end record;
   type DR is new R0;
   --  (Not derived from R: an untagged derived type of a record type with a
   --  controlled component finalizes it twice, also with the unpatched
   --  compiler: stock GNAT 16.1 defect, see Deep_Finalize of DR)

   function Mk (I : Integer) return R is
   begin
      return X : R do
         X.A := I;
         X.C.Id := I;
      end return;
   end Mk;

   generic
      type FA is array (Positive range <>) of Integer;
      type FD is new R0;
   package GA is
      X : null or FA;
      Y : null or FD;
      function Sum return Integer;
   end GA;

   package body GA is
      function Sum return Integer is
         S : Integer := 0;
      begin
         if X /= null then
            for V of X loop
               S := S + V;
            end loop;
         end if;
         return S + (if Y = null then 0 else Y.A);
      end Sum;
   end GA;

   --  A generic nested in a generic, instantiated inside it

   generic
      type E (<>) is private;
   package Outer is
      generic
         type F is private;
      package Inner is
         type Pair is record
            A : null or E;
            B : null or F;
         end record;
      end Inner;
      type Box is record
         I : Integer;
      end record;
      package Self is new Inner (Box);
      function Wrap (X : E) return Self.Pair;
      function Has_B (P : Self.Pair) return Boolean is (P.B /= null);
   end Outer;

   package body Outer is
      function Wrap (X : E) return Self.Pair is
         P : Self.Pair;
         O : null or E := X;
      begin
         P.A := O'Move;
         return P;
      end Wrap;
   end Outer;

   generic
      type E is private;
   procedure Swap (A, B : in out E);

   procedure Swap (A, B : in out E) is
      T : null or E := A;
      U : null or E := B;
   begin
      A := U'Move;
      B := T'Move;
   end Swap;

   package IA is new GA (Arr, DR);
   package PR is new Opt_Gf_Gen (R);
   package PC is new PR.Child;
   package PF is new Opt_Gf_Fp (PR);
   package OS is new Outer (String);
   procedure Swap_R is new Swap (R);

   N    : null or PR.Node;
   Z    : null or Arr := (1, 2, 3);
   D    : null or DR := DR'(A => 5);
   Adj0 : Natural;
   S1   : R := Mk (7);
   S2   : R := Mk (8);
begin
   IA.X := Z;
   IA.Y := D;
   Put_Line ("sum" & IA.Sum'Image);

   N := PC.Cons (Mk (1), PF.Two (Mk (2)));
   for I in 3 .. 6 loop
      N := PC.Cons (Mk (I), N);
   end loop;
   Put_Line ("len" & PR.Len (N)'Image & " live" & Live'Image);

   Adj0 := Adj_Count;
   N := PR.Rev (N);
   Put_Line ("reversed, first" & N.V.A'Image & ", copies"
             & Natural'Image (Adj_Count - Adj0));

   PC.Last := N.V;
   PF.Keep := PC.Last'Move;
   Put_Line ("keep" & PF.Keep.A'Image & Boolean'Image (PC.Last = null));

   declare
      P : constant OS.Self.Pair := OS.Wrap ("hello");
   begin
      Put_Line (String'(P.A) & Boolean'Image (OS.Has_B (P)));
   end;

   Swap_R (S1, S2);
   Put_Line ("swapped" & S1.A'Image & S2.A'Image);

   N := null;
   PF.Keep := null;
   D := null;
   IA.Y := null;
   Put_Line ("live" & Live'Image & " errors" & Errors'Image);
end Opt_Gen_Formal;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gf_gen.ads support/opt_gf_gen.adb support/opt_gf_gen-child.ads support/opt_gf_fp.ads
--  VALGRIND
--  OUTPUT: sum 11
--  OUTPUT: len 7 live 9
--  OUTPUT: reversed, first 2, copies 0
--  OUTPUT: keep 2TRUE
--  OUTPUT: helloFALSE
--  OUTPUT: swapped 8 7
--  OUTPUT: live 2 errors 0
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gf_gen.ads support/opt_gf_gen.adb support/opt_gf_gen-child.ads support/opt_gf_fp.ads
--  VALGRIND
--  OUTPUT: sum 11
--  OUTPUT: len 7 live 9
--  OUTPUT: reversed, first 2, copies 0
--  OUTPUT: keep 2TRUE
--  OUTPUT: helloFALSE
--  OUTPUT: swapped 8 7
--  OUTPUT: live 2 errors 0
--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gf_gen.ads support/opt_gf_gen.adb support/opt_gf_gen-child.ads support/opt_gf_fp.ads
--  VALGRIND
--  OUTPUT: sum 11
--  OUTPUT: len 7 live 9
--  OUTPUT: reversed, first 2, copies 0
--  OUTPUT: keep 2TRUE
--  OUTPUT: helloFALSE
--  OUTPUT: swapped 8 7
--  OUTPUT: live 2 errors 0
--  TEST: run -gnatX0 -gnatp -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gf_gen.ads support/opt_gf_gen.adb support/opt_gf_gen-child.ads support/opt_gf_fp.ads
--  VALGRIND
--  OUTPUT: sum 11
--  OUTPUT: len 7 live 9
--  OUTPUT: reversed, first 2, copies 0
--  OUTPUT: keep 2TRUE
--  OUTPUT: helloFALSE
--  OUTPUT: swapped 8 7
--  OUTPUT: live 2 errors 0
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gf_gen.ads support/opt_gf_gen.adb support/opt_gf_gen-child.ads support/opt_gf_fp.ads
--  EXPECT-LINE: rejected: 0
