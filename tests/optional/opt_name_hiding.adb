--  A subprogram hides an enumeration literal or another subprogram of an outer
--  declarative region, or an inherited one, that has the same profile apart
--  from null, whichever of them includes null (8.3, 6.3.1(15)).

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: done

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Name_Hiding is
   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   type K is range -100 .. 100;
   type E is (Red, Green);
   type R is record
      X : Integer;
   end record;

   function F (L : K) return K is (70);
   function G (L : null or K) return null or K is (70);
   function H (L : R) return R is (X => 70);

   procedure Q (L : K; N : out Integer) is
   begin
      N := 70;
   end Q;

   procedure Nested (V : K; W : R) is
      function F (L : null or K) return null or K is (71);
      function G (L : K) return K is (71);
      function H (L : null or R) return null or R is ((X => 71));
      function Red return null or E is (Green);

      procedure Q (L : null or K; N : out Integer) is
      begin
         N := 71;
      end Q;

      function Fr (L : null or K) return null or K renames F;
      C : E := Red;
      N : Integer;
      O : null or K := V;
   begin
      Check ("F", K'(F (V)) = 71);
      Check ("F null", K'(F (O)) = 71);
      Check ("G", G (V) = 71);
      Check ("H", R'(H (W)).X = 71);
      Check ("Red", C = Green);
      Check ("Fr", K'(Fr (V)) = 71);
      Q (V, N);
      Check ("Q", N = 71);
   end Nested;

   --  Overriding of inherited subprograms, in a package and elsewhere

   package A is
      type T is range 0 .. 99;
      type L is (Up, Down);
      function F (X : T) return T is (70);
      function G (X : null or T) return null or T is (70);
   end A;

   package B is
      type D is new A.T;
      overriding function F (X : null or D) return null or D is (71);
      overriding function G (X : D) return D is (71);
      type DL is new A.L;
      function Up return null or DL is (Down);
   end B;

   package C is
      type D is new B.D;
   end C;

   type D2 is new A.T;
   function G (X : D2) return D2 is (72);
   type D3 is new D2;

   --  In an instance

   generic
      type T is private;
   package Gen is
      function Go (X : T; Y : K) return Integer;
   end Gen;

   package body Gen is
      function P (X : T) return Integer is (70);
      function P (Y : K) return Integer is (80);

      function Go (X : T; Y : K) return Integer is
         function P (Y : null or K) return Integer is (1);
      begin
         return P (X) + P (Y);
      end Go;
   end Gen;

   package I1 is new Gen (R);

   use type B.D, B.DL, C.D;
   X1 : B.D := 1;
   X2 : C.D := 1;
   X3 : D3 := 1;
   X4 : B.DL;
begin
   Nested (1, (X => 1));

   X1 := B.F (X1);
   Check ("B.F", X1 = 71);
   Check ("B.G", B.G (X1) = 71);
   X4 := B.Up;
   Check ("B.Up", X4 = B.Down);
   X2 := C.F (X2);
   Check ("C.F", X2 = 71);
   Check ("C.G", C.G (X2) = 71);
   Check ("G D3", G (X3) = 72);

   declare
      use B;
   begin
      X1 := 1;
      X1 := F (X1);
      Check ("use F", X1 = 71);
      Check ("use G", G (X1) = 71);
      X4 := Up;
      Check ("use Up", X4 = Down);
   end;

   Check ("I1", I1.Go ((X => 1), 1) = 71);
   Put_Line ("done");
end Opt_Name_Hiding;
