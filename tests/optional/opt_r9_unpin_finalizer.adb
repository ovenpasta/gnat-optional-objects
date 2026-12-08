--  A pinned dereference in a condition of an if statement whose transient
--  block is finalized (unpinned) before the elsif part (review 9: the
--  verifier takes the finalizer of a block into account): accepted.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Unpin_Finalizer is
   type Node is record
      K : Integer := 0;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;
   function Height (T : Tree) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Height (T.Left), Height (T.Right)));
   Rotations : Natural := 0;
   procedure Rot (T : in out Tree) is
   begin
      Rotations := Rotations + 1;
      T := T.Left;
   end Rot;
   procedure Balance (T : in out Tree) is
   begin
      if T = null then
         return;
      end if;
      Balance (T.Left);
      Balance (T.Right);
      if Height (T.Left) > Height (T.Right) + 1 then
         Rot (T);
      elsif Height (T.Right) > Height (T.Left) + 1 then
         T := T.Right;
      end if;
   end Balance;
   T : Tree := Node'(K => 1, Left => Node'(K => 2, Left => Node'(K => 3, Left => null, Right => null), Right => null), Right => null);
begin
   Balance (T);
   Put_Line (Rotations'Image & Height (T)'Image);
end Opt_R9_Unpin_Finalizer;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 2

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 2
