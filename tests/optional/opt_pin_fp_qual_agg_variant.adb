--  FALSE POSITIVE (variant records / qualified aggregates): review6
--  corpus/min/v1.adb still raises. Cases 1,2,3,6 (variant Shape), 7,8
--  (plain record, qualified aggregate), 9 (qualified aggregate inside an if
--  expression) raise "optional object is in use"; -gnatp prints ok for all.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Fp_Qual_Agg_Variant is
   type Kind is (Circle, Group);
   type Cell is record
      V    : Integer;
      Next : null or Cell;
   end record;
   type Shape (K : Kind := Circle) is record
      case K is
         when Circle => R : Integer;
         when Group  => Members : null or Cell;
      end case;
   end record;
   type Plain is record
      Tag     : Integer;
      Members : null or Cell;
   end record;
   function Id (C : null or Cell) return null or Cell is (C);
   function Len (C : null or Cell) return Natural is
     (if C = null then 0 else 1 + Len (C.Next));
   function First (S : Shape) return Integer is (S.Members.V);
   X : null or Shape;
   P : null or Plain;
   procedure Try (N : Positive) is
   begin
      X := Shape'(Group, Cell'(1, Cell'(2, Cell'(3, null))));
      P := Plain'(0, Cell'(1, Cell'(2, Cell'(3, null))));
      case N is
         when 1 => X := Shape'(Group, Id (X.Members.Next));
         when 2 => X := Shape'(Group, Id (X.Members));
         when 3 => X := Shape'(Circle, Len (X.Members));
         when 4 => X := Shape'(Circle, X.Members.V);
         when 5 => X := Shape'(Group, X.Members.Next);
         when 6 => X := Shape'(Circle, First (X));
         when 7 => P := Plain'(0, Id (P.Members.Next));
         when 8 => P := Plain'(Len (P.Members), null);
         when 9 => X := (if X.K = Group then Shape'(Circle, Len (X.Members)) else X);
         when others => null;
      end case;
      Put_Line (N'Image & ": ok");
   exception
      when E : Program_Error => Put_Line (N'Image & ": " & Exception_Message (E));
   end Try;
begin
   for I in 1 .. 9 loop
      Try (I);
   end loop;
end Opt_Pin_Fp_Qual_Agg_Variant;

--  Review7 item 12 (false positives): expected results after the fix; case 4
--  of call_actual_pin (a composite result) still pins (see the report).

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1: ok
--  OUTPUT:  2: ok
--  OUTPUT:  3: ok
--  OUTPUT:  4: ok
--  OUTPUT:  5: ok
--  OUTPUT:  6: ok
--  OUTPUT:  7: ok
--  OUTPUT:  8: ok
--  OUTPUT:  9: ok

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1: ok
--  OUTPUT:  2: ok
--  OUTPUT:  3: ok
--  OUTPUT:  4: ok
--  OUTPUT:  5: ok
--  OUTPUT:  6: ok
--  OUTPUT:  7: ok
--  OUTPUT:  8: ok
--  OUTPUT:  9: ok
