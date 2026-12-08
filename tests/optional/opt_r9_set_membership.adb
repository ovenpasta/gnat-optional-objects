--  review 8 m01: membership tests of optional objects in subtypes of the
--  designated type.
--  (source: tools/review8/d/mem/m01.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Set_Membership is
   type Rec is record I : Integer := 0; end record;
   subtype Rec2 is Rec;
   type Arr is array (Positive range <>) of Integer;
   subtype Arr3 is Arr (1 .. 3);
   X : null or Rec;
   Y : null or Rec := Rec'(I => 5);
   A : null or Arr := Arr'(1 .. 3 => 0);
   procedure Show (B : Boolean; S : String) is begin Put_Line (S & " " & B'Image); end Show;
   function Pos (V : null or Rec) return Boolean is (V in Rec) with Post => Pos'Result = (V /= null);
begin
   Show (X in Rec, "X in Rec");
   Show (Y in Rec, "Y in Rec");
   Show (X not in Rec, "X not in Rec");
   Show (Y in Rec2, "Y in Rec2");
   Show ((if Y in Rec then True else False), "ifexpr");
   Show ((case Y in Rec is when True => True, when False => False), "caseexpr");
   Show (A in Arr, "A in Arr");
   Show (Pos (Y), "Pos (Y)");
   Show (Pos (X), "Pos (X)");
   Show (X in null, "X in null");
end Opt_R9_Set_Membership;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: X in Rec FALSE
--  OUTPUT: Y in Rec TRUE
--  OUTPUT: X not in Rec TRUE
--  OUTPUT: Y in Rec2 TRUE
--  OUTPUT: ifexpr TRUE
--  OUTPUT: caseexpr TRUE
--  OUTPUT: A in Arr TRUE
--  OUTPUT: Pos (Y) TRUE
--  OUTPUT: Pos (X) FALSE
--  OUTPUT: X in null TRUE
