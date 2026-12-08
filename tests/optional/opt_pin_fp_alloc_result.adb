--  FALSE POSITIVE (review 11, gate run 1, fuzz seed 6100114, reduced):
--  P1 (GL, F1 (...GL.K..., ...)), F1 returning an array that is converted
--  to the optional formal of P1 (allocated, new Vec'(F1 (...))), P1
--  setting its out formal GL to null. The pin of the block of GL taken
--  for the read of GL.K was held during P1. Now: the pins of the actuals of
--  a call whose composite result is copied by the allocator are removed
--  after the allocation (case 2); the read of GL.K into a constant in the
--  actions of an if expression (an elementary copy) is followed by a pin
--  removal too, or needs no pin (cases 1, 3); the initialization
--  procedures of the optional wrappers (Holder'(others => <>)), which
--  only set their pointers to null, are not calls that may execute user
--  code. Expected: no exception.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Alloc_Result is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   type Vec is array (Positive range <>) of Integer;
   subtype OVec is null or Vec;
   type Holder is record
      L : OLeaf;
      V : OVec;
   end record;
   GL : OLeaf;
   B : Boolean := False;
   function F1 (A0 : Integer; A1 : Integer; A2 : null or Holder) return Vec is
     (1 => A0 + A1);
   procedure P1 (A0 : out OLeaf; A1 : in OVec) is
   begin
      A0 := null;
      Put_Line ("P1" & A1 (1)'Image);
   end P1;
begin
   GL := Leaf'(K => 3);
   P1 (GL, F1 ((if B then 3 else GL.K), 1, Holder'(others => <>)));
   GL := Leaf'(K => 4);
   P1 (GL, F1 (GL.K, 1, null));
   GL := Leaf'(K => 5);
   P1 (GL, F1 ((if B then 3 else GL.K), 1, null));
   Put_Line ("done " & Boolean'Image (GL = null));
end Opt_Pin_Fp_Alloc_Result;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P1 4
--  OUTPUT: P1 5
--  OUTPUT: P1 6
--  OUTPUT: done TRUE
--  TEST: run -gnatX0 -O2
--  OUTPUT: P1 4
--  OUTPUT: P1 5
--  OUTPUT: P1 6
--  OUTPUT: done TRUE
