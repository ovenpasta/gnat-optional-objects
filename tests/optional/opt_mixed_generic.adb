--  Step 3.4: the operators with optional operands (mixed equality,
--  concatenation, relational operators) and the conversion of an optional
--  object, on global optional objects used in a generic body: the
--  rewritings are made again in each instance

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Mixed_Generic is
   type Rec is record
      A : Integer;
   end record;

   type Ids is array (Positive range <>) of Integer;
   type Ids2 is array (Positive range <>) of Integer;

   G : null or Rec;
   S : null or String := "ab";
   E : null or Ids := Ids'(1, 2);

   generic
      V : Rec;
   procedure Check;

   procedure Check is
      C : constant Ids2 := Ids2 (E);
   begin
      Put_Line (Boolean'Image (G = V) & Boolean'Image (V /= G) & " " & S
                & "!" & Boolean'Image (S < "b") & C'Length'Image);
   end Check;

   procedure C1 is new Check ((A => 1));
   procedure C2 is new Check ((A => 2));

begin
   C1;
   G := Rec'(A => 1);
   S := S & "c";
   E := E & 3;
   C1;
   C2;
end Opt_Mixed_Generic;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: FALSETRUE ab!TRUE 2
--  OUTPUT: TRUEFALSE abc!TRUE 3
--  OUTPUT: FALSETRUE abc!TRUE 3

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: FALSETRUE ab!TRUE 2
--  OUTPUT: TRUEFALSE abc!TRUE 3
--  OUTPUT: FALSETRUE abc!TRUE 3
