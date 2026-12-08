--  FALSE POSITIVE (review 10, fuzz seed 2002696, reduced): F2 (LN.Left.L)
--  in a component of an aggregate actual of P2, whose out actual is
--  LN.Left.L. The pin of the block of LN.Left.L taken for the actual of F2
--  (which returns an optional value, a copy that cannot designate the
--  actual) was held during P2, so A1 := null raised "optional object is in
--  use". The pins of such a call are now removed after the assignment of
--  its result to the component of the aggregate. Expected: no exception.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Composite_Result_Copy is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   type Node is record
      L : OLeaf;
      Left : null or Node;
   end record;
   LN : Node;
   function F2 (A1 : in Leaf) return OLeaf is
   begin
      Put_Line ("enter F2");
      return A1;
   end F2;
   procedure P2 (A0 : in Node; A1 : out OLeaf) is
   begin
      A1 := null;
      Put_Line ("enter P2");
   end P2;
begin
   LN := Node'(L => null, Left => Node'(L => Leaf'(K => 1), Left => null));
   P2 (Node'(L => F2 (LN.Left.L), Left => null), LN.Left.L);
   Put_Line ("done");
end Opt_Pin_Fp_Composite_Result_Copy;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: enter F2
--  OUTPUT: enter P2
--  OUTPUT: done
--  TEST: run -gnatX0 -O2
--  OUTPUT: enter F2
--  OUTPUT: enter P2
--  OUTPUT: done
