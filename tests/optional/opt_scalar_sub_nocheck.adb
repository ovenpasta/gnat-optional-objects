--  No range check for null or S under -gnatp and pragma Suppress

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Sub_Nocheck is
   pragma Suppress (Range_Check);
   function Id (X : Integer) return Integer is (X);
   type Rec is record
      C : null or Integer range 1 .. 10;
   end record;
   function F (X : null or Integer) return null or Natural is (X);
   procedure P (X : null or Natural) is
   begin
      Put_Line (Boolean'Image (X = -1));
   end P;
   procedure Q (X : in out null or Integer) is
   begin
      X := -1;
   end Q;
   Neg : null or Integer := Id (-1);
   X   : null or Natural := Neg;
   R   : Rec := (C => Neg);
begin
   Put_Line (Boolean'Image (X = Neg and then R.C = -1 and then F (Neg) = X));
   P (Neg);
   X := 3;
   Q (X);
   P (X);
   P (null);
end Opt_Scalar_Sub_Nocheck;

--  TEST: run -gnatX0
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -O2 -gnatp
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -gnata
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE
