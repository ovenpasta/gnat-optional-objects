--  FALSE POSITIVE (review 11, fuzz seed 4015296, reduced): GA (1).S, a
--  component of an aggregate that is the actual of F1, whose result is an
--  Integer, in a call of P2 whose in out actual GA releases GA (1). The
--  pin of the block of GA (1) was held during P2 (Elementary_Call_Of did
--  not look through the component association of the aggregate), so
--  A1 := (others => null) raised "optional object is in use". The value
--  of the component is copied into the aggregate, so the pin is now
--  removed when F1 returns. Expected: no exception. Case 2 (KNOWN FALSE
--  POSITIVE, kept to document it): F3 releases GA (1) itself while its
--  aggregate actual holds a copy; the pin is removed only when F3 returns
--  (not when the aggregate has been built), so F3 raises Program_Error.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Aggregate_Actual is
   subtype Str4 is String (1 .. 4);
   type Leaf is record
      K : Integer := 0;
      S : Str4 := "leaf";
   end record;
   subtype OLeaf is null or Leaf;
   type Arr is array (1 .. 2) of OLeaf;
   GA : Arr;
   function F1 (A0 : Leaf) return Integer is (A0.K + Character'Pos (A0.S (1)));
   function F3 (A0 : Leaf) return Integer is
   begin
      GA (1) := null;
      return Character'Pos (A0.S (2));
   end F3;
   procedure P2 (A1 : in out Arr; A2 : Integer) is
   begin
      A1 := (others => null);
      Put_Line ("P2" & A2'Image);
   end P2;
begin
   GA (1) := Leaf'(1, "abcd");
   P2 (GA, F1 (Leaf'(K => 1, S => GA (1).S)));
   GA (1) := Leaf'(1, "abcd");
   begin
      Put_Line ("F3" & F3 (Leaf'(K => 2, S => GA (1).S))'Image);
   exception
      when Program_Error => Put_Line ("F3 PE");
   end;
   Put_Line ("done " & Boolean'Image (GA (1) = null));
end Opt_Pin_Fp_Aggregate_Actual;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P2 98
--  OUTPUT: F3 PE
--  OUTPUT: done FALSE
--  TEST: run -gnatX0 -O2
--  OUTPUT: P2 98
--  OUTPUT: F3 PE
--  OUTPUT: done FALSE
