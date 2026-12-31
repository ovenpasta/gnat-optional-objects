--  The bounds of a constrained optional component may contain a named
--  parameter association with the name of a component

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Constr_Named_Bound is
   function F (N : Integer) return Integer is (N + 1);
   type Rec is record
      N : Integer;
      A : null or Integer range 1 .. F (N => 3);
   end record;
   X : Rec := (1, 4);
begin
   X.A := F (4);
   Put_Line ("FAIL");
exception
   when Constraint_Error => Put_Line ("OK");
end Opt_Constr_Named_Bound;

--  TEST: run -gnatX0
--  OUTPUT: OK
