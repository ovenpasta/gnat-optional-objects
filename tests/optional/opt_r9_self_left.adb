--  Review 8 FP4: P := P.Left and a composite call result whose actual reads
--  the target (LN := Node'(K => Leaf_K (LN.Right.Left.L), ...)): the pins of
--  the dereferences that share a slot are not removed while the call of
--  another one has not returned (no false Program_Error).

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_R9_Self_Left is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   type Node is record
      K : Integer := 0;
      L : OLeaf;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;
   function Leaf_K (L : OLeaf) return Integer is
     (if L = null then -1 else L.K);
   function Mk (K : Integer) return Tree is
     (Node'(K => K, L => Leaf'(K => K), Left => null, Right => null));
   function Id (T : Tree) return Tree is (T);
   LN : Node;
   P  : Tree;
begin
   LN := Node'(K => 1, L => null, Left => null,
               Right => Node'(K => 2, L => null, Left => Mk (3), Right => null));
   LN := Node'(K => Leaf_K (LN.Right.Left.L), L => null,
               Left => Mk (2), Right => Mk (1));
   Put_Line ("LN.K =" & LN.K'Image);
   P := Node'(K => 7, L => null, Left => Mk (8), Right => null);
   P := P.Left;
   Put_Line ("P.K =" & P.K'Image);
   P := Node'(K => 7, L => null, Left => Mk (9), Right => null);
   P := Id (P.Left);
   Put_Line ("P.K =" & P.K'Image);
exception
   when E : others => Put_Line ("exc " & Exception_Name (E));
end Opt_R9_Self_Left;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: LN.K = 3
--  OUTPUT: P.K = 8
--  OUTPUT: P.K = 9

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: LN.K = 3
--  OUTPUT: P.K = 8
--  OUTPUT: P.K = 9
