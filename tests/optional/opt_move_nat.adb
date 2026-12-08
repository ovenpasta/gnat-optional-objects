--  Attribute Move (AI22-0164-3) on optional objects, in every context where
--  the proposal uses it: the value is transferred without copy (no Adjust of
--  the payload), the prefix is left null, and every payload is finalized
--  exactly once (Opt_Ctl counts the live payloads, the copies, and reports
--  double finalizations).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;     use Opt_Ctl;

procedure Opt_Move_Nat is

   type Tree is record
      Val         : C;
      Left, Right : null or Tree;
   end record;

   type List is record
      Val  : C;
      Next : null or List;
   end record;

   function Make (I : Integer) return C is
   begin
      return R : C do
         R.Id := I;
      end return;
   end Make;

   function Leaf (I : Integer) return Tree is
     (Val => Make (I), Left => null, Right => null);

   function Size (T : null or Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function Length (L : null or List) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));

   Failures : Natural := 0;

   procedure Check (Cond : Boolean; What : String) is
   begin
      if not Cond then
         Put_Line ("FAIL " & What);
         Failures := Failures + 1;
      end if;
   end Check;

   procedure Step (What : String; Copies : Natural; Alive : Integer) is
   begin
      Check (Adj_Count = Copies,
             What & ": copies" & Adj_Count'Image & " expected"
             & Copies'Image);
      Check (Live = Alive,
             What & ": live" & Live'Image & " expected" & Alive'Image);
      Adj_Count := 0;
   end Step;

   G : null or Tree;

   --  Formal of mode in of the optional type and of the designated type

   procedure Take_Opt (T : null or Tree; Expected : Natural) is
   begin
      Check (Size (T) = Expected, "Take_Opt size");
   end Take_Opt;

   procedure Take_Tree (T : Tree; Id : Integer) is
   begin
      Check (T.Val.Id = Id, "Take_Tree id");
   end Take_Tree;

   --  Default expression

   procedure Take_Default (T : null or Tree := G'Move) is
   begin
      Check (Size (T) = 1 and then T.Val.Id = 77, "default");
   end Take_Default;

   --  Return of a moved component

   function Take_Left (Z : in out null or Tree) return null or Tree is
   begin
      return Z.Left'Move;
   end Take_Left;

   --  Both orders of F (X'Move, X): the second formal (by reference) sees
   --  the object after the move

   procedure Pair (A, B : null or Tree; Size_A : Natural) is
   begin
      Check (Size (A) = Size_A and then B = null, "Pair");
   end Pair;

   --  Out formal

   procedure Out_Move (Src : in out null or Tree; Dst : out null or Tree) is
   begin
      Dst := Src'Move;
   end Out_Move;

begin
   --  Y := X'Move; Y.Left := X.Right'Move

   declare
      X, Y : null or Tree;
   begin
      X := (Val => Make (1), Left => Leaf (2), Right => Leaf (3));
      Step ("build", 0, 3);
      Y := X'Move;
      Step ("Y := X'Move", 0, 3);
      Check (X = null and then Size (Y) = 3, "Y := X'Move");
      X := (Val => Make (4), Left => null, Right => Leaf (5));
      Y.Left := X.Right'Move;
      Step ("Y.Left := X.Right'Move", 0, 4);
      Check (X.Right = null and then Size (Y) = 3 and then Y.Left.Val.Id = 5,
             "Y.Left := X.Right'Move");

      --  Self move: X unchanged

      X := X'Move;
      Step ("X := X'Move", 0, 4);
      Check (Size (X) = 1 and then X.Val.Id = 4, "X := X'Move");
      X.Left := X.Left'Move;
      Check (Size (X) = 1, "X.Left := X.Left'Move");
   end;
   Step ("scope 1", 0, 0);

   --  Initialization of an optional object and of an object of the
   --  designated type (the value is copied out of the moved block, which is
   --  then released)

   declare
      X : null or Tree := (Val => Make (1), Left => Leaf (2), Right => null);
      Y : null or Tree := X'Move;
   begin
      Step ("Y : null or Tree := X'Move", 0, 2);
      Check (X = null and then Size (Y) = 2, "decl");
      declare
         Z : Tree := Y'Move;
      begin
         Step ("Z : Tree := Y'Move", 2, 2);
         Check (Y = null and then Z.Val.Id = 1 and then Size (Z.Left) = 1,
                "Z : Tree := Y'Move");
      end;
   end;
   Step ("scope 2", 0, 0);

   --  Prepend to a list (AI22-0164-3): List is null while the aggregate is
   --  built, then gets the new node

   declare
      L : null or List;
   begin
      for I in 1 .. 5 loop
         L := (Val => Make (I), Next => L'Move);
      end loop;
      Step ("prepend", 0, 5);
      Check (Length (L) = 5 and then L.Val.Id = 5
             and then L.Next.Next.Next.Next.Val.Id = 1, "prepend");
      L := (Make (6), L'Move);
      Step ("prepend positional", 0, 6);
      Check (Length (L) = 6 and then L.Val.Id = 6, "prepend positional");
   end;
   Step ("scope 3", 0, 0);

   --  Swap the subtrees, keeping the value (copied, as in the AI example)

   declare
      Y : null or Tree :=
        (Val => Make (1), Left => Leaf (2),
         Right => (Val => Make (3), Left => Leaf (4), Right => null));
   begin
      Y := (Y.Val, Left => Y.Right'Move, Right => Y.Left'Move);
      Step ("swap subtrees", 1, 4);
      Check (Y.Left.Val.Id = 3 and then Y.Right.Val.Id = 2
             and then Y.Left.Left.Val.Id = 4, "swap subtrees");
   end;
   Step ("scope 4", 0, 0);

   --  Actuals, return, default expression, out formal

   declare
      X : null or Tree := (Val => Make (1), Left => Leaf (2), Right => null);
      Y : null or Tree;
   begin
      Take_Opt (X.Left'Move, 1);
      Step ("actual of mode in", 0, 1);
      Check (X.Left = null, "actual of mode in");
      X.Left := Leaf (5);
      Take_Tree (X.Left'Move, 5);
      Step ("actual of the designated type", 0, 1);
      Check (X.Left = null, "actual of the designated type");
      X.Left := Leaf (6);
      Y := Take_Left (X);
      Step ("return", 0, 2);
      Check (X.Left = null and then Y.Val.Id = 6, "return");
      G := Leaf (77);
      Take_Default;
      Step ("default", 0, 2);
      Check (G = null, "default");
      Pair (X'Move, X, 1);
      Step ("Pair", 0, 1);
      Check (X = null, "Pair");
      Out_Move (Y, X);
      Step ("out formal", 0, 1);
      Check (Y = null and then X.Val.Id = 6, "out formal");
   end;
   Step ("scope 5", 0, 0);

   --  Conditional expressions: only the selected operand is moved

   declare
      A : null or Tree := Leaf (1);
      B : null or Tree := Leaf (2);
      Y : null or Tree;
      F : Boolean := False;
   begin
      Y := (if F then A'Move else B'Move);
      Step ("if", 0, 2);
      Check (A /= null and then B = null and then Y.Val.Id = 2, "if");
      declare
         Z : null or Tree := (case F is when True => Y'Move,
                                         when False => A'Move);
      begin
         Check (A = null and then Y /= null and then Z.Val.Id = 1, "case");
         Take_Opt ((if F then Z'Move else Y'Move), 1);
         Check (Z /= null and then Y = null, "if actual");
      end;
      Step ("conditional", 0, 0);
   end;

   --  Tree rotation by moving subtrees, then a chain built by moves

   declare
      T : null or Tree :=
        (Val => Make (2), Left => Leaf (1),
         Right => (Val => Make (4), Left => Leaf (3), Right => Leaf (5)));
      R : null or Tree;
   begin
      --  Rotate left at the root

      R := T.Right'Move;
      T.Right := R.Left'Move;
      R.Left := T'Move;
      T := R'Move;
      Step ("rotation", 0, 5);
      Check (T.Val.Id = 4 and then T.Left.Val.Id = 2
             and then T.Left.Left.Val.Id = 1 and then T.Left.Right.Val.Id = 3
             and then T.Right.Val.Id = 5 and then R = null, "rotation");
   end;
   Step ("scope 6", 0, 0);

   Check (Errors = 0, "double finalization");
   Put_Line ("failures" & Failures'Image);
end Opt_Move_Nat;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: failures 0
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: failures 0
--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: failures 0
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  EXPECT-LINE: rejected: 0
