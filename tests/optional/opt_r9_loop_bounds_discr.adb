--  The bounds of nested loops read from a variant part of an optional
--  object (review 8 corpus e23): the bounds of the inner loop are captured
--  before it, the outer bounds before the outer loop; the call in the body
--  is not in the lifetime of either reference (accepted).

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;
procedure Opt_R9_Loop_Bounds_Discr is
   type F_Kind is (F_Const, F_Sum);
   type Formula (K : F_Kind := F_Const) is record
      case K is
         when F_Const => V : Integer;
         when F_Sum   => R1, C1, R2, C2 : Integer;
      end case;
   end record;
   subtype Expr is null or Formula;
   G : Expr := Formula'(F_Sum, 1, 1, 2, 3);
   function Cell (I, J : Integer) return Integer is
   begin
      G := Formula'(F_Const, V => 0);   --  replaces the formula
      return I * 10 + J;
   end Cell;
   function Eval (F : Expr) return Integer is
      S : Integer := 0;
   begin
      for I in F.R1 .. F.R2 loop
         for J in F.C1 .. F.C2 loop
            S := S + Cell (I, J);
         end loop;
      end loop;
      return S;
   end Eval;
begin
   Put_Line (Eval (Formula'(F_Sum, 1, 1, 2, 3))'Image);
   Put_Line (Eval (G)'Image);
exception
   when E : others => Put_Line ("exception " & Ada.Exceptions.Exception_Name (E));
end Opt_R9_Loop_Bounds_Discr;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  102
--  OUTPUT: exception CONSTRAINT_ERROR

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  102
--  OUTPUT: exception CONSTRAINT_ERROR
