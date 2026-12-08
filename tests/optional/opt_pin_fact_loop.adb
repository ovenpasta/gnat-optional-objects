--  Interference check (pins), item 0: the bounds of a loop over a part of an
--  optional object are copied when the loop starts; the indexed components
--  in the loop are checked against the bounds of the block where they are
--  evaluated (the verifier relies on this: a bound used only as the range
--  of a loop parameter specification is not a fact that an access to the
--  block relies upon). A callee replaces the object with a shorter one:
--  Constraint_Error, no invalid access.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fact_Loop is
   type Vec is array (Positive range <>) of Integer;
   X : null or Vec := Vec'(1 .. 8 => 0);

   procedure Kill is
   begin
      X := Vec'(1 .. 1 => 0);
   end Kill;
begin
   for I in X'Range loop
      Kill;
      X (I) := 5;
   end loop;
   Put_Line ("no exception");
exception
   when Constraint_Error => Put_Line ("CE ok");
end Opt_Pin_Fact_Loop;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: CE ok

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: CE ok
