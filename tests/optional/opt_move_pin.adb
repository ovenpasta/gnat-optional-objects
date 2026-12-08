--  Attribute Move (AI22-0164-3) and the interference check: moving the value
--  of an optional object whose block is pinned (a reference into it is live
--  across user code) raises Program_Error before anything is changed, since
--  the reference would otherwise designate a part of another object. A pin
--  of another block (a sibling) does not prevent the move.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;     use Opt_Ctl;

procedure Opt_Move_Pin is

   type Int_Array is array (1 .. 3) of Integer;

   type Tree is record
      Val         : C;
      Data        : Int_Array := (others => 0);
      Left, Right : null or Tree;
   end record;

   function Make (I : Integer) return C is
   begin
      return R : C do
         R.Id := I;
      end return;
   end Make;

   function Leaf (I : Integer) return Tree is
     (Val => Make (I), Data => (others => I), Left => null, Right => null);

   function Size (T : null or Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   G, H : null or Tree;

   procedure Show (What : String) is
   begin
      Put_Line (What & ":" & Size (G)'Image & Size (H)'Image & Live'Image);
   end Show;

   --  The formal V denotes a part of the value of G (by reference)

   procedure Steal_Root (V : in out C) is
   begin
      H := G'Move;
      V.Id := 99;
   end Steal_Root;

   procedure Steal_Left (V : in out C) is
   begin
      H := G.Left'Move;
      V.Id := 98;
   end Steal_Left;

   procedure Use2 (V : C; T : null or Tree) is
   begin
      Put_Line ("Use2" & V.Id'Image & Size (T)'Image);
   end Use2;

begin
   G := (Val => Make (1), Data => (others => 1),
         Left => Leaf (2), Right => Leaf (3));
   Show ("start");

   --  By-reference formal into G's value, G moved by the callee

   begin
      Steal_Root (G.Val);
      Put_Line ("not raised");
   exception
      when Program_Error => Show ("root pinned");
   end;

   --  The formal goes through G and G.Left: both blocks are pinned

   begin
      Steal_Left (G.Left.Val);
      Put_Line ("not raised");
   exception
      when Program_Error => Show ("left pinned");
   end;

   --  Loop over a part of G's value: G's block is pinned in the loop

   begin
      for E of G.Data loop
         H := G'Move;
      end loop;
      Put_Line ("not raised");
   exception
      when Program_Error => Show ("loop");
   end;

   begin
      for E of G.Left.Data loop
         H := G.Left'Move;
      end loop;
      Put_Line ("not raised");
   exception
      when Program_Error => Show ("loop left");
   end;

   --  G.Right is pinned (through G), G.Left is not: the move of G.Left is
   --  allowed

   Steal_Left (G.Right.Val);
   Show ("sibling");

   --  A read of a part of G and a move of G in the same call: the actual
   --  that may have side effects (the move) is evaluated before the name of
   --  the by-reference actual, whose access check then fails; no reference
   --  into the moved block is created

   begin
      Use2 (G.Val, G'Move);
      Put_Line ("not raised");
   exception
      when Constraint_Error => Show ("same call");
   end;

   G := H'Move;
   Show ("end");
   G := null;
   Put_Line ("live" & Live'Image & " errors" & Errors'Image);
end Opt_Move_Pin;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: start: 3 0 3
--  OUTPUT: root pinned: 3 0 3
--  OUTPUT: left pinned: 3 0 3
--  OUTPUT: loop: 3 0 3
--  OUTPUT: loop left: 3 0 3
--  OUTPUT: sibling: 2 1 3
--  OUTPUT: same call: 0 1 1
--  OUTPUT: end: 1 0 1
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: start: 3 0 3
--  OUTPUT: root pinned: 3 0 3
--  OUTPUT: left pinned: 3 0 3
--  OUTPUT: loop: 3 0 3
--  OUTPUT: loop left: 3 0 3
--  OUTPUT: sibling: 2 1 3
--  OUTPUT: same call: 0 1 1
--  OUTPUT: end: 1 0 1
--  OUTPUT: live 0 errors 0
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  EXPECT-LINE: rejected: 0
