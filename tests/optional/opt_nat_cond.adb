--  Review 3, finding 4: if and case expressions mixing null, values of T
--  and optional objects where an optional (or a T) is expected
--  (review3/d/d05.adb): each dependent expression is converted on its own.
--  In an assignment, the conditional expression is distributed over its
--  branches, so that a new value is moved, not copied (review3/a/b01.adb
--  case 15). Nothing may leak (optional aggregates in case expressions
--  leaked).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;

procedure Opt_Nat_Cond is
   type Tree is record
      Data        : Integer := 0;
      P           : Opt_Ctl.C;
      Left, Right : null or Tree;
   end record;

   function Leaf (V : Integer) return Tree is
     (Data => V, P => <>, Left => null, Right => null);
   function Sum (T : null or Tree) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));
   function Mk return null or Tree is
     (Tree'(Data => 1, P => <>, Left => Leaf (2), Right => Leaf (3)));

   function Get (C : Boolean; Z : Tree) return null or Tree is
     (if C then Leaf (4) else Z);
   function Get2 (C : Boolean; Z : Tree) return null or Tree is
     (case C is when True => null, when False => Z);

   procedure Show (S : String; T : null or Tree) is
   begin
      Put_Line (S & Sum (T)'Image);
   end Show;

   procedure Test (C : Boolean) is
      X : null or Tree;
      Y : null or Tree := (if C then Leaf (2) else null);
      Z : Tree := Leaf (5);
      W : null or Tree := (case C is when True => Z, when False => null);
      R : Tree := (if C then Y else Z);
      A0 : Natural;
   begin
      Put_Line ("C = " & C'Image);
      X := (if C then null else Leaf (1));             Show (" 1", X);
      X := (if C then Leaf (1) else null);             Show (" 2", X);
      X := (if C then X.Left else Leaf (1));           Show (" 3", X);
      X := (if C then Z else X);                       Show (" 4", X);
      X := (case C is when True => null, when False => Z);
      Show (" 5", X);
      Z := (if C then Y else Z);                       Show (" 6", Z);
      X := (if C then (Data => 1, P => <>, Left => null, Right => null)
            else null);
      Show (" 7", X);
      X := (declare V : constant Integer := 3; begin Leaf (V));
      Show (" 8", X);
      X := (if C then Leaf (1) else Leaf (2));         Show (" 9", X);
      Show ("10", (if C then Leaf (1) else null));
      Show ("11", (case C is when False => Z, when True => null));
      X := Get (C, Z);                                 Show ("12", X);
      X := Get2 (C, Z);                                Show ("13", X);
      Show ("14", Y);
      Show ("15", W);
      Put_Line ("16" & R.Data'Image);
      A0 := Opt_Ctl.Adj_Count;
      X := (if C then Mk else Y);
      Put_Line ("17 copies" & Natural'Image (Opt_Ctl.Adj_Count - A0));
   end Test;

begin
   Test (True);
   Test (False);
   Put_Line ("live" & Opt_Ctl.Live'Image & " errors" & Opt_Ctl.Errors'Image);
end Opt_Nat_Cond;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: C = TRUE
--  OUTPUT:  1 0
--  OUTPUT:  2 1
--  OUTPUT:  3 0
--  OUTPUT:  4 5
--  OUTPUT:  5 0
--  OUTPUT:  6 2
--  OUTPUT:  7 1
--  OUTPUT:  8 3
--  OUTPUT:  9 1
--  OUTPUT: 10 1
--  OUTPUT: 11 0
--  OUTPUT: 12 4
--  OUTPUT: 13 0
--  OUTPUT: 14 2
--  OUTPUT: 15 5
--  OUTPUT: 16 2
--  OUTPUT: 17 copies 0
--  OUTPUT: C = FALSE
--  OUTPUT:  1 1
--  OUTPUT:  2 0
--  OUTPUT:  3 1
--  OUTPUT:  4 1
--  OUTPUT:  5 5
--  OUTPUT:  6 5
--  OUTPUT:  7 0
--  OUTPUT:  8 3
--  OUTPUT:  9 2
--  OUTPUT: 10 0
--  OUTPUT: 11 5
--  OUTPUT: 12 5
--  OUTPUT: 13 5
--  OUTPUT: 14 0
--  OUTPUT: 15 0
--  OUTPUT: 16 5
--  OUTPUT: 17 copies 0
--  OUTPUT: live 0 errors 0

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: C = TRUE
--  OUTPUT:  1 0
--  OUTPUT:  2 1
--  OUTPUT:  3 0
--  OUTPUT:  4 5
--  OUTPUT:  5 0
--  OUTPUT:  6 2
--  OUTPUT:  7 1
--  OUTPUT:  8 3
--  OUTPUT:  9 1
--  OUTPUT: 10 1
--  OUTPUT: 11 0
--  OUTPUT: 12 4
--  OUTPUT: 13 0
--  OUTPUT: 14 2
--  OUTPUT: 15 5
--  OUTPUT: 16 2
--  OUTPUT: 17 copies 0
--  OUTPUT: C = FALSE
--  OUTPUT:  1 1
--  OUTPUT:  2 0
--  OUTPUT:  3 1
--  OUTPUT:  4 1
--  OUTPUT:  5 5
--  OUTPUT:  6 5
--  OUTPUT:  7 0
--  OUTPUT:  8 3
--  OUTPUT:  9 2
--  OUTPUT: 10 0
--  OUTPUT: 11 5
--  OUTPUT: 12 5
--  OUTPUT: 13 5
--  OUTPUT: 14 0
--  OUTPUT: 15 0
--  OUTPUT: 16 5
--  OUTPUT: 17 copies 0
--  OUTPUT: live 0 errors 0
