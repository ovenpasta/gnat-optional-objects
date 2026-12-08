--  Interference check (pins), item 0: formerly a known false rejection of
--  the verifier. An aggregate with an others choice assigned to a component
--  whose subtype depends on a discriminant (review 3, finding 1): the bound
--  of the component is computed first, sizes the temporary aggregate, which
--  calls a function that releases the optional object; the assignment then
--  checks the length again. The verifier (lifetime rule, review 8) finds
--  that the accesses of the assignment rely only on the checks made after
--  the calls (the bound computed first sizes the temporary only), accepts
--  the construct, and the program gets Constraint_Error (access check).

with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fact_Agg_Reject is
   subtype Len is Natural range 0 .. 10;
   type Rec (L : Len := 3) is record
      S : String (1 .. L);
   end record;
   type Tree is record
      R : Rec;
   end record;
   X : null or Tree;
   function Nuke_C return Character is
   begin
      X := null;
      return 'z';
   end Nuke_C;
begin
   X := Tree'(R => (L => 3, S => "abc"));
   X.R.S := (others => Nuke_C);
   Put_Line ("no exception");
exception
   when E : Constraint_Error =>
      Put_Line ("CE: " & Exception_Message (E));
end Opt_Pin_Fact_Agg_Reject;

--  TEST: run -gnatX0
--  OUTPUT: CE: opt_pin_fact_agg_reject.adb:29 access check failed
--  VALGRIND

--  TEST: run -gnatX0 -O2
--  OUTPUT: CE: opt_pin_fact_agg_reject.adb:29 access check failed
--  VALGRIND
