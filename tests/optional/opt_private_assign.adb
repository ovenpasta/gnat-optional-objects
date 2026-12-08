--  Review7 A8: assignment, outside its package, of an object of a private
--  type whose full view has an optional component: the release check
--  generated for the assignment selects the component in the full view.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Private_Assign is
   package Sets is
      type Set is private;
      function Make (V : Integer) return Set;
      function First (S : Set) return Integer;
      type Set_Arr is array (1 .. 2) of Set;
   private
      type Cell is record
         V    : Integer;
         Next : null or Cell;
      end record;
      type Set is record
         Items : null or Cell;
      end record;
   end Sets;

   package body Sets is
      function Make (V : Integer) return Set is ((Items => Cell'(V, null)));
      function First (S : Set) return Integer is (S.Items.V);
   end Sets;

   use Sets;

   procedure Assign (T : in out Set; S : Set) is
   begin
      T := S;
   end Assign;

   C : Set := Make (1);
   D : Set := Make (3);
   A : Set_Arr := (Make (5), Make (6));
begin
   C := D;
   Assign (D, Make (4));
   A (1) := A (2);
   Put_Line (First (C)'Image & First (D)'Image & First (A (1))'Image);
end Opt_Private_Assign;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  3 4 6

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:  3 4 6
