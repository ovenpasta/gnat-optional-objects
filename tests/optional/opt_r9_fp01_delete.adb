--  review 8 FP1: a call whose actuals read the optional object being changed
--  by the call (Delete_Root (T, T.Key + Offset (1))): the by-copy reads are
--  made before the call.
--  (source: tools/review8/a/fp01_delete.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Fp01_Delete is
   type Node is record
      Key : Integer;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;
   T : Tree;
   function Offset (I : Integer) return Integer is (I);
   procedure Delete_Root (T : in out Tree; K : Integer) is
   begin
      Put_Line ("deleting" & K'Image);
      T := T.Right;
   end Delete_Root;
begin
   T := Node'(Key => 1, Left => null, Right => Node'(Key => 2, Left => null, Right => null));
   Delete_Root (T, T.Key);
   T := Node'(Key => 1, Left => null, Right => Node'(Key => 2, Left => null, Right => null));
   Delete_Root (T, T.Key + Offset (1));
   Put_Line ("root now" & T.Key'Image);
end Opt_R9_Fp01_Delete;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: deleting 1
--  OUTPUT: deleting 2
--  OUTPUT: root now 2
