--  Interference check, static rule (review5/s/r/r2.adb): a part of the value
--  of an optional object passed for an explicitly aliased formal of a
--  function whose result may designate it (an access discriminant) is
--  rejected unless the result is used at once: the pins cover the statement,
--  the result could be kept.

--  References escaping through aliased formals / Implicit_Dereference
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Aliased_Result is
   type Cell is record
      Count : aliased Integer := 0;
      Left  : null or Cell;
   end record;
   type Ref (E : not null access Integer) is null record
     with Implicit_Dereference => E;
   function Get (C : aliased in out Cell) return Ref is (E => C.Count'Access);
   X : null or Cell;
begin
   X := Cell'(Count => 1, Left => Cell'(Count => 2, Left => null));
   declare
      R : Ref := Get (X.Left);
   begin
      X.Left := null;
      R := 5;
      Put_Line ("done");
   end;
end Opt_Pin_Aliased_Result;

--  TEST: error -gnatX0
--  EXPECT: cannot be part of an optional object
--  ERRORS: 2
