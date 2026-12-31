--  A predicate of "type T is null or <definition>" contains the simple name T
--  with another meaning (a component, a type of another package, the name of
--  a formal), and T is frozen only by its last use.

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;
procedure Opt_Type_Aspect_Homonym is
   package Q is
      type R is record T : Integer; end record;
      Obj : R := (T => 3);

      package N is
         type T is null or range 0 .. 100
           with Dynamic_Predicate => T > 3 and then Obj.T = 3;
         procedure Late (X : T) is null;
      end N;

      package A is
         type Color is (Red, Blue);
         function F (Color : Integer) return Boolean is (Color < 9);
      end A;

      package M is
         type Color is null or (Red, Blue, Green)
           with Predicate => Color /= Green
                               and then A.Color'Pos (A.Red) = 0
                               and then A.F (Color => 5);
         procedure Late (X : Color) is null;
      end M;

      package O is
         type V is range 0 .. 100
           with Dynamic_Predicate => V > 3 and then Obj.T = 3;
         subtype T is null or V;
         procedure Late (X : T) is null;
      end O;
   end Q;

   procedure Try (I : Integer) is
      X : Q.N.T;
      Y : Q.O.T;
   begin
      X := Q.N.T (I);
      Y := Q.O.V (I);
      Put_Line (I'Image & " ok" & Boolean'(X = null or Y = null)'Image);
   exception
      when Assertion_Error => Put_Line (I'Image & " predicate");
   end Try;

   C : Q.M.Color;
begin
   Try (3);
   Try (4);
   Q.Obj.T := 0;
   Try (4);
   C := Q.M.Color'Val (1);
   Put_Line (Q.M.Color'Image (C));
   C := Q.M.Color'Val (2);
exception
   when Assertion_Error => Put_Line ("Green: predicate");
end Opt_Type_Aspect_Homonym;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  3 predicate
--  OUTPUT:  4 okFALSE
--  OUTPUT:  4 predicate
--  OUTPUT: BLUE
--  OUTPUT: Green: predicate

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT:  3 predicate
--  OUTPUT:  4 okFALSE
--  OUTPUT:  4 predicate
--  OUTPUT: BLUE
--  OUTPUT: Green: predicate
