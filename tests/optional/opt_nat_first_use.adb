--  Step 2.4: wrappers first needed by a profile: the parameter of a
--  subprogram body without spec (after a body, in a declarative part), and
--  the parameter of an anonymous access-to-function parameter type. The
--  wrapper is declared before the enclosing declaration, in the enclosing
--  scope (see also opt_nat_scopes.ads).

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Nat_First_Use is
   type T is record
      A : Integer;
   end record;
   type U is record
      A : Integer;
   end record;
   procedure Q is null;
   procedure G (X : in out null or T) is
   begin
      X := (A => 5);
   end G;
   procedure H (F : access function (X : null or U) return Integer) is
   begin
      Put_Line (F (null)'Image & F ((A => 3))'Image);
   end H;
   function Len (X : null or U) return Integer is (if X = null then 0 else X.A);
   Y : null or T;
begin
   G (Y);
   Put_Line (Y.A'Image);
   H (Len'Access);
end Opt_Nat_First_Use;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  5
--  OUTPUT:  0 3
