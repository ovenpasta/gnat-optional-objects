--  'Valid_Scalars and suppressed checks for null or S: a value outside of S
--  is not valid, null is, whatever _v holds

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Unchecked_Conversion;
procedure Opt_Scalar_Sub_Valid is
   function Id (X : Integer) return Integer is (X);
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;
   type Rec is record
      N : null or Natural;
      E : null or Integer range 1 .. Id (10);
   end record;
   type Arr is array (1 .. 2) of null or Even;
   subtype Opt_Int is null or Integer;
   subtype Opt_Nat is null or Natural;
   function To_Nat is new Ada.Unchecked_Conversion (Opt_Int, Opt_Nat);

   Neg : null or Integer := Id (-1);
   Nul : null or Integer := null;
   X   : null or Natural;
   E   : null or Even;
   R   : Rec;
   A   : Arr;

   procedure Show (Name : String; B : Boolean) is
   begin
      Put_Line (Name & " " & B'Image);
   end Show;
begin
   Show ("null", X'Valid_Scalars and E'Valid_Scalars and R'Valid_Scalars
                 and A'Valid_Scalars);
   declare
      pragma Suppress (All_Checks);
   begin
      X := Neg;
      R.E := 11;
   end;
   Show ("X = -1", X = -1);
   Show ("X", X'Valid_Scalars);
   Show ("R", R'Valid_Scalars);
   X := Nul;
   Show ("X null", X'Valid_Scalars);
   X := 5;
   Show ("X 5", X'Valid_Scalars);
   R := (3, 4);
   Show ("R 3 4", R'Valid_Scalars);
   E := Id (3);
   A (2) := E;
   Show ("E 3", E'Valid_Scalars);
   Show ("A 3", A'Valid_Scalars);
end Opt_Scalar_Sub_Valid;

--  TEST: run -gnatX0
--  OUTPUT: null TRUE
--  OUTPUT: X = -1 TRUE
--  OUTPUT: X FALSE
--  OUTPUT: R FALSE
--  OUTPUT: X null TRUE
--  OUTPUT: X 5 TRUE
--  OUTPUT: R 3 4 TRUE
--  OUTPUT: E 3 FALSE
--  OUTPUT: A 3 FALSE

--  TEST: run -gnatX0 -O2
--  OUTPUT: null TRUE
--  OUTPUT: X = -1 TRUE
--  OUTPUT: X FALSE
--  OUTPUT: R FALSE
--  OUTPUT: X null TRUE
--  OUTPUT: X 5 TRUE
--  OUTPUT: R 3 4 TRUE
--  OUTPUT: E 3 FALSE
--  OUTPUT: A 3 FALSE

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT: null TRUE
--  OUTPUT: X = -1 TRUE
--  OUTPUT: X FALSE
--  OUTPUT: R FALSE
--  OUTPUT: X null TRUE
--  OUTPUT: X 5 TRUE
--  OUTPUT: R 3 4 TRUE
--  OUTPUT: E 3 FALSE
--  OUTPUT: A 3 FALSE

--  TEST: run -gnatX0 -gnatVa -O2
--  OUTPUT: null TRUE
--  OUTPUT: X = -1 TRUE
--  OUTPUT: X FALSE
--  OUTPUT: R FALSE
--  OUTPUT: X null TRUE
--  OUTPUT: X 5 TRUE
--  OUTPUT: R 3 4 TRUE
--  OUTPUT: E 3 FALSE
--  OUTPUT: A 3 FALSE
