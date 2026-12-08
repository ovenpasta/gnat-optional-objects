--  Membership tests of an optional object with several choices, among
--  them a subtype mark of the designated type (review 8 m03): X in R | null
--  is True, X in R | Y is X /= null or else X = Y.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Set_Membership_Multi is
   type R is record
      I : Integer := 0;
   end record;
   subtype R2 is R;
   X : null or R;
   Y : null or R := R'(I => 5);
   function Get return Boolean is (Y in R2 | null);
begin
   Put_Line (Boolean'Image (X in R | null));
   Put_Line (Boolean'Image (X in null | R));
   Put_Line (Boolean'Image (X in R | Y));
   Put_Line (Boolean'Image (X not in R | Y));
   Put_Line (Boolean'Image (Y in R2 | X));
   Put_Line (Boolean'Image (Y not in R | null));
   Put_Line (Boolean'Image (Get));
   X := Y;
   Put_Line (Boolean'Image (X in null | Y));
end Opt_R9_Set_Membership_Multi;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
