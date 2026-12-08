--  Legal neighbours of opt_nat_rename.adb: renaming an optional object
--  itself (as an optional), renaming an optional component of an object
--  that is not optional, 'Address of a part of the value of an optional
--  object, passing such a part by reference, and iterating over it. (Which
--  is erroneous if the value is released while the formal or the loop
--  parameter exists: accepted hazard, as in AI22-0152-1 6.4.1(18/3).)

with Ada.Text_IO; use Ada.Text_IO;
with System; use type System.Address;

procedure Opt_Nat_Rename_Ok is
   type Vec is array (1 .. 3) of Integer;
   type Tree is record
      V           : Vec := (1, 2, 3);
      Left, Right : null or Tree;
   end record;
   subtype OT is null or Tree;
   type Plain is record
      O : null or Tree;
   end record;

   function Sum (V : Vec) return Integer is
      S : Integer := 0;
   begin
      for E of V loop
         S := S + E;
      end loop;

      return S;
   end Sum;

   procedure Bump (V : in out Vec) is
   begin
      for E of V loop
         E := E + 1;
      end loop;
   end Bump;

   X : null or Tree := Tree'(V => (1, 2, 3), Left => null, Right => null);
   P : Plain;
   R : OT renames X;
   C : OT renames P.O;
   A : System.Address;
   S : Integer := 0;
begin
   R.Left := Tree'(V => (4, 5, 6), Left => null, Right => null);
   C := X;
   A := X.V'Address;
   Bump (X.V);
   for E of X.Left.V loop
      S := S + E;
   end loop;
   Put_Line (Sum (X.V)'Image & Sum (C.Left.V)'Image & S'Image
             & Boolean'Image (A = X.V'Address));
end Opt_Nat_Rename_Ok;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  9 15 15TRUE
