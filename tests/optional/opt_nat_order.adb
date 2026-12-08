--  Review 3, finding 1: a target that goes through the dereference of an
--  optional object is evaluated (with its checks) after a source that may
--  release or replace that object (review3/a/a03.adb, a04.adb, a12.adb):
--  Constraint_Error if the target no longer exists, no invalid access.
--  Likewise for out and in out actuals, for indexes and slice bounds with
--  side effects, for the copy back of elementary in out actuals, and with
--  target names (@).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;

procedure Opt_Nat_Order is
   type Vec is array (1 .. 4) of Integer;

   type Tree is record
      Data        : Integer := 0;
      V           : Vec := (others => 0);
      P           : Opt_Ctl.C;
      Left, Right : null or Tree;
   end record;

   function Leaf (V : Integer) return Tree is
     (Data => V, V => (others => 0), P => <>, Left => null, Right => null);
   function Node (V : Integer; L, R : null or Tree) return Tree is
     (Data => V, V => (others => 0), P => <>, Left => L, Right => R);
   function Mk return null or Tree is (Node (1, Leaf (2), Leaf (3)));
   function Sum (T : null or Tree) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));

   X : null or Tree;
   type Arr is array (1 .. 3) of null or Tree;
   A : Arr;
   Calls : Natural := 0;

   function Nuke_X (V : Integer) return Integer is
   begin
      X := null;
      return V;
   end Nuke_X;

   function Replace_X (V : Integer) return Integer is
   begin
      X := Node (7, Leaf (8), null);
      return V;
   end Replace_X;

   function Nuke_Param (Y : in out null or Tree) return null or Tree is
   begin
      Y := null;
      return Leaf (100);
   end Nuke_Param;

   function Idx return Positive is
   begin
      Calls := Calls + 1;
      return 2;
   end Idx;

   function Nuke_A return Integer is
   begin
      A (2) := Mk;
      return 100;
   end Nuke_A;

   procedure Set (I : in out Integer; V : Integer) is
   begin
      I := V;
   end Set;

   procedure Set_And_Nuke (I : in out Integer) is
   begin
      X := null;
      I := 5;
   end Set_And_Nuke;

   procedure Show (Name : String) is
   begin
      Put_Line (Name & ": sum" & Sum (X)'Image);
   end Show;

begin
   for T in 1 .. 11 loop
      X := Mk;

      begin
         case T is
            when 1 =>
               X.Left.Data := Nuke_X (3);
            when 2 =>
               X.Left.Data := Replace_X (3);
            when 3 =>
               X.Left := Nuke_Param (X);
            when 4 =>
               X.Left := Leaf (Replace_X (4));
            when 5 =>
               Set (X.Left.Data, Nuke_X (9));
            when 6 =>
               Set (X.Left.Data, Replace_X (9));
            when 7 =>
               Set_And_Nuke (X.Left.Data);
            when 8 =>
               X.V (Nuke_X (1)) := 5;
            when 9 =>
               X.V (1 .. Nuke_X (2)) := (others => 1);
            when 10 =>
               X.Left.V := (others => Replace_X (6));
            when others =>
               X.Left.Data := @ + Nuke_X (1);
         end case;

         Show ("case" & T'Image);
      exception
         when Constraint_Error =>
            Show ("case" & T'Image & " Constraint_Error");
      end;
   end loop;

   A := (others => Mk);
   A (Idx).Left.Data := Nuke_A;
   Put_Line ("indexed target: calls" & Calls'Image & " sum"
             & Sum (A (2))'Image);

   X := null;
   A := (others => null);
   Put_Line ("live" & Opt_Ctl.Live'Image & " errors" & Opt_Ctl.Errors'Image);
end Opt_Nat_Order;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: case 1 Constraint_Error: sum 0
--  OUTPUT: case 2: sum 10
--  OUTPUT: case 3 Constraint_Error: sum 0
--  OUTPUT: case 4: sum 11
--  OUTPUT: case 5 Constraint_Error: sum 0
--  OUTPUT: case 6: sum 16
--  OUTPUT: case 7 Constraint_Error: sum 0
--  OUTPUT: case 8 Constraint_Error: sum 0
--  OUTPUT: case 9 Constraint_Error: sum 0
--  OUTPUT: case 10: sum 15
--  OUTPUT: case 11 Constraint_Error: sum 0
--  OUTPUT: indexed target: calls 1 sum 104
--  OUTPUT: live 0 errors 0

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: case 1 Constraint_Error: sum 0
--  OUTPUT: case 2: sum 10
--  OUTPUT: case 3 Constraint_Error: sum 0
--  OUTPUT: case 4: sum 11
--  OUTPUT: case 5 Constraint_Error: sum 0
--  OUTPUT: case 6: sum 16
--  OUTPUT: case 7 Constraint_Error: sum 0
--  OUTPUT: case 8 Constraint_Error: sum 0
--  OUTPUT: case 9 Constraint_Error: sum 0
--  OUTPUT: case 10: sum 15
--  OUTPUT: case 11 Constraint_Error: sum 0
--  OUTPUT: indexed target: calls 1 sum 104
--  OUTPUT: live 0 errors 0

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: case 1 Constraint_Error: sum 0
--  OUTPUT: case 2: sum 10
--  OUTPUT: case 3 Constraint_Error: sum 0
--  OUTPUT: case 4: sum 11
--  OUTPUT: case 5 Constraint_Error: sum 0
--  OUTPUT: case 6: sum 16
--  OUTPUT: case 7 Constraint_Error: sum 0
--  OUTPUT: case 8 Constraint_Error: sum 0
--  OUTPUT: case 9 Constraint_Error: sum 0
--  OUTPUT: case 10: sum 15
--  OUTPUT: case 11 Constraint_Error: sum 0
--  OUTPUT: indexed target: calls 1 sum 104
--  OUTPUT: live 0 errors 0
