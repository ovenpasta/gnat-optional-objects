--  Review 3, finding 6: "=" on two optional arrays compares the values with
--  the primitive "=" of the array type, which may be user-defined, as a
--  comparison of two values of the array type does; the equality of an
--  enclosing record keeps the predefined equality of the array type for
--  its optional component (RM 4.5.2(24/3)).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Nat_Array_Eq is
   package P is
      type Arr is array (1 .. 3) of Integer;
      function "=" (A, B : Arr) return Boolean;   --  same first element
      type R is record
         V : null or Arr;
      end record;
   end P;

   package body P is
      function "=" (A, B : Arr) return Boolean is (A (1) = B (1));
   end P;

   use P;

   AX, AY : null or Arr;
   R1, R2 : R;
begin
   AX := Arr'(1, 2, 3);
   AY := Arr'(1, 5, 6);
   Put_Line ("values " & Boolean'Image (Arr'(1, 2, 3) = Arr'(1, 5, 6)));
   Put_Line ("AX = AY " & Boolean'Image (AX = AY));
   Put_Line ("AX /= AY " & Boolean'Image (AX /= AY));
   R1.V := AX;
   R2.V := AY;
   Put_Line ("R1 = R2 " & Boolean'Image (R1 = R2));
   AY := null;
   Put_Line ("AX = null " & Boolean'Image (AX = AY));
   AX := null;
   Put_Line ("null = null " & Boolean'Image (AX = AY));
end Opt_Nat_Array_Eq;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: values TRUE
--  OUTPUT: AX = AY TRUE
--  OUTPUT: AX /= AY FALSE
--  OUTPUT: R1 = R2 FALSE
--  OUTPUT: AX = null FALSE
--  OUTPUT: null = null TRUE
