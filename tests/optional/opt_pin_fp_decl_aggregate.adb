--  FALSE POSITIVE (review 10, fuzz seed 1001866, reduced): the source of an
--  assignment to a plain record is an aggregate with a call and a part of
--  the target. The aggregate is built in place in a temporary declared by
--  the expander, whose component assignments are actions to be inserted
--  after the declaration; the unpins of the region of the declaration were
--  put before them (Store_After_Actions_In_Scope inserts at the front), so
--  the pins taken by GH.T.Left.Left were held until the end of the
--  statement, and the replacement of GH.T raised "optional object is in
--  use". Expected: no exception.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Decl_Aggregate is
   type Node is record
      K    : Integer := 0;
      Left : null or Node;
   end record;
   subtype Tree is null or Node;
   type Holder is record
      Cnt : Integer := 0;
      T   : Tree;
   end record;
   GH : Holder;
   function F return Integer is (5);
begin
   GH := Holder'(Cnt => 1,
                 T   => Node'(K => 1,
                              Left => Node'(K => 2,
                                            Left => Node'(K => 3,
                                                          Left => null))));
   GH := Holder'(Cnt => F, T => GH.T.Left.Left);
   Put_Line (GH.Cnt'Image & GH.T.K'Image);
end Opt_Pin_Fp_Decl_Aggregate;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  5 3
--  TEST: run -gnatX0 -O2
--  OUTPUT:  5 3
