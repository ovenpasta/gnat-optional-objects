--  Review 5, F2 (review5/s/r/r3.adb): 'Unchecked_Access of a component of a
--  qualified conditional expression is looked through.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Prefix_Access is
   type Cell is record
      Count : aliased Integer := 0;
      Left  : null or Cell;
   end record;
   X : null or Cell;
   Y : aliased Cell;
   C : Boolean := True;
   type IA is access constant Integer;
   A : IA;
begin
   X := Cell'(Count => 1, Left => Cell'(Count => 2, Left => null));
   A := Cell'(if C then X.Left else Y).Count'Unchecked_Access;
   X.Left := null;
   Put_Line (A.all'Image);
end Opt_Pin_Prefix_Access;

--  TEST: error -gnatX0
--  EXPECT: cannot take access of part of optional object
--  ERRORS: 1
