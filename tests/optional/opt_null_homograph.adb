--  Subprograms that differ from another one, or from a predefined operator,
--  only by a null inclusion, where they are not bypassed: no error.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_null_homograph_p.ads support/opt_null_homograph_p.adb support/opt_null_homograph_q.ads
--  VALGRIND
--  OUTPUT: TRUE 70 TRUE
--  OUTPUT:  71 TRUE TRUE TRUE 70
--  OUTPUT: FALSE 71 70 71 3
--  OUTPUT: same region: 1 2
--  OUTPUT: nearer: 1 TRUE 72
--  OUTPUT: use: TRUE 4 5
--  OUTPUT: tagged: 1
--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  WITH: support/opt_null_homograph_p.ads support/opt_null_homograph_p.adb support/opt_null_homograph_q.ads
--  VALGRIND
--  OUTPUT: TRUE 70 TRUE
--  OUTPUT:  71 TRUE TRUE TRUE 70
--  OUTPUT: FALSE 71 70 71 3
--  OUTPUT: same region: 1 2
--  OUTPUT: nearer: 1 TRUE 72
--  OUTPUT: use: TRUE 4 5
--  OUTPUT: tagged: 1

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Null_Homograph_P;
with Opt_Null_Homograph_Q;
procedure Opt_Null_Homograph is
   use Opt_Null_Homograph_P;

   function B (X : Boolean) return String is (' ' & X'Image);
   function I (X : Integer) return String is (X'Image);

   procedure Later is
      X     : T := A1;
      Early : constant Boolean := X < A2;
      V     : R := (A => 1);

      --  Resolved before "<" and F are declared, analyzed again after it

      function Ef return Boolean is (X < A2);
      Fe : constant Integer := F (V);

      function "<" (L, R : null or T) return Boolean is (False);
      function F (L : null or R) return Integer is (71);
      function "&" (L, R : null or T) return T is (T'(9, 9, 9));

      package Inst is new G (T);

      Y : S (1 .. 2) := (1, 2);
      O : null or T := A1;
      W : null or R := V;
   begin
      Put_Line (Early'Image & I (Fe) & B (Ef));
      Put_Line (I (D) & B (E (A1, A2)) & B (Inst.L (A1, A2))
                & B (Inst.M (A1, A2)) & I (Inst.N (V)));
      Q (X (1 .. 0));
      Y := (2, 3);

      --  The user-defined ones are chosen for optional actuals, the others by
      --  an expanded name

      Put_Line (Boolean'Image (O < O) & I (F (W))
                & I (Opt_Null_Homograph_P.F (V))
                & I (Opt_Null_Homograph_Q.F (V)) & I (T'(O & O)'Length));
   end Later;

   --  In the same region, the type of the actual decides

   package Same is
      function H (L : R) return Integer;
      function H (L : null or R) return Integer;
   end Same;

   package body Same is
      function H (L : R) return Integer is (1);
      function H (L : null or R) return Integer is (2);
   end Same;

   procedure Same_Region is
      use Same;
      V : R := (A => 1);
      W : null or R := V;
   begin
      Put_Line ("same region:" & I (H (V)) & I (H (W)));
   end Same_Region;

   --  The one without null is nearer, or the profiles differ by more

   procedure Nearer is
      function H (L : null or R) return Integer is (2);
      function "<" (L : null or T; R : T) return Integer is (3);
      function F (L : null or R; M : Integer) return Integer is (4);
      V : R := (A => 1);
   begin
      declare
         function H (L : R) return Integer is (1);
         function F (L : R) return Integer is (72);
      begin
         Put_Line ("nearer:" & I (H (V)) & B (A1 < A2) & I (F (V)));
      end;
   end Nearer;

   --  "<" is private in Q, the actuals of K are named or omitted

   procedure Used is
      package N is
         function K (L : R; N : Integer := 4) return Integer is (N);
      end N;
      use Opt_Null_Homograph_Q, N;
      V : R := (A => 1);
   begin
      Put_Line ("use:" & B (A1 < A2) & I (K (V)) & I (K (V, N => 5)));
   end Used;

   package Tagged_Types is
      type Tg is tagged null record;
      function H (L : Tg) return Integer is (1);
   end Tagged_Types;

   procedure Test_Tagged is
      use Tagged_Types;
      function H (L : null or Tg) return Integer is (2);
      V : Tg;
   begin
      Put_Line ("tagged:" & I (Tagged_Types.H (V)));
   end Test_Tagged;
begin
   Later;
   Same_Region;
   Nearer;
   Used;
   Test_Tagged;
end Opt_Null_Homograph;
