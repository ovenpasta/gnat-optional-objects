--  Declare expressions with a constant of an optional type in a condition
--  (exit when, if): the constant is finalized at the end of the expression;
--  the finalization after the condition, which ran when the transient block
--  of the condition had been left, is removed (review 9 fuzz, ASan
--  stack-use-after-scope).

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Dexpr_Condition is
   type Node is record
      K : Integer := 0;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;
   function Sz (T : Tree) return Natural is
     (if T = null then 0 else 1 + Sz (T.Left) + Sz (T.Right));
   GT : Tree := Node'(K => 1, Left => null,
                      Right => Node'(K => 2, Left => null, Right => null));
begin
   for I in 1 .. 3 loop
      Put_Line (I'Image);
      exit when (GT /= null)
        and then ((declare C : constant Tree := GT.Right; begin Sz (C)) in 1 .. 4);
   end loop;
   if (declare C : constant Tree := GT.Right; begin Sz (C)) in 1 .. 4 then
      Put_Line ("in");
   end if;
end Opt_R9_Dexpr_Condition;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1
--  OUTPUT: in

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1
--  OUTPUT: in
