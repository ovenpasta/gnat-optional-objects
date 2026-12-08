--  Review 3 (d09.adb): when one interpretation of a call needs the implicit
--  conversion of an actual between T and "null or T" and the other one
--  does not, the latter is preferred, in both directions.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Nat_Overload is
   type T is record
      Data : Integer := 0;
      Next : null or T;
   end record;

   procedure P (A : T) is begin Put_Line ("P (T)"); end P;
   procedure P (A : Integer) is begin Put_Line ("P (Integer)"); end P;
   function F return null or T is (T'(1, null));
   function F return Integer is (2);

   procedure Q (A : null or T) is begin Put_Line ("Q (null or T)"); end Q;
   procedure Q (A : Float) is begin Put_Line ("Q (Float)"); end Q;
   function G return T is (3, null);
   function G return Float is (4.0);

   function H (A : T) return Integer is (1);
   function H (A : null or T) return Float is (2.0);

   X : null or T := T'(5, null);
   Z : T;
   I : Integer;
begin
   P (F);
   Q (G);
   I := H (Z);
   I := H (X);   --  only H (A : T) fits the context: X is converted
   Put_Line (I'Image);
end Opt_Nat_Overload;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P (Integer)
--  OUTPUT: Q (Float)
--  OUTPUT:  1
