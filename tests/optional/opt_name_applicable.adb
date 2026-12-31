--  Two use-visible subprograms with the same profile apart from null are only
--  ambiguous if both accept the call: the names of their formals and their
--  default expressions may differ, and null is only a value of null or T

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Name_Applicable is
   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   type K is range 0 .. 99;
   type R is record
      X : Integer;
   end record;

   package P is
      function F (X : K) return Integer is (1);
      function L (X : R) return Integer is (1);
      function M (A : K; B : K := 3; C : K := 4) return K is (B);
      function N (X : K := 7) return K is (X);
      procedure Q (X : K; Y : out Integer);
   end P;

   package body P is
      procedure Q (X : K; Y : out Integer) is
      begin
         Y := 1;
      end Q;
   end P;

   package Z is
      function F (V : null or K) return Integer is (2);
      function L (V : null or R) return Integer is (2);
      function M (A : null or K; B, C : K) return K is (77);
      function N (X : null or K) return K is (78);
      procedure Q (X : null or K; Z : out Integer);
   end Z;

   package body Z is
      procedure Q (X : null or K; Z : out Integer) is
      begin
         Z := 2;
      end Q;
   end Z;

   use P, Z;

   I : Integer;
   V : constant null or K := 5;
   W : constant R := (X => 1);
   A : K := N;
   B : null or K := N;
begin
   Check ("F (X => 1)", F (X => 1) = 1);
   Check ("F (V => 1)", F (V => 1) = 2);
   Check ("F (X => V)", F (X => V) = 1);
   Check ("F (null)", F (null) = 2);
   Check ("L (X => W)", L (X => W) = 1);
   Check ("L (V => W)", L (V => W) = 2);
   Check ("L (null)", L (null) = 2);
   Check ("M (1)", M (1) = 3);
   Check ("M (1, C => 9)", M (1, C => 9) = 3);
   Check ("M (C => 9, A => 1)", M (C => 9, A => 1) = 3);
   Check ("N", A = 7 and then N = 7 and then N + 1 = 8);
   Check ("N optional", K'(B) = 7);
   Q (1, Y => I);
   Check ("Q (1, Y => I)", I = 1);
   Q (Z => I, X => V);
   Check ("Q (Z => I, X => V)", I = 2);
   Q (null, I);
   Check ("Q (null, I)", I = 2);
   Put_Line ("done");
end Opt_Name_Applicable;
