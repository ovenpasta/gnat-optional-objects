--  Attribute Move (AI22-0164-3) and exceptions. Defined behavior:
--  * X.Left := X'Move: X becomes null, then the target X.Left raises
--    Constraint_Error; the moved value is finalized (not leaked).
--  * Y : T := X'Move with X null: Constraint_Error (null check of the
--    conversion to the designated type), X and Y unchanged.
--  * An exception raised between the move and the store of the moved value
--    (another component of the aggregate, another actual): the move of a
--    component of an aggregate is made before the aggregate is evaluated,
--    so the source is null afterwards whatever the order of the components,
--    and the moved value is finalized with the temporary that holds it; the
--    target is unchanged.
--  The run is checked by valgrind (no block left) and by Opt_Ctl (each
--  payload finalized exactly once).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;     use Opt_Ctl;

procedure Opt_Move_Exc is

   type Tree is record
      Val         : C;
      Left, Right : null or Tree;
   end record;

   type Pair is record
      A, B : null or Tree;
      N    : Integer;
   end record;

   type Duo is record
      Left, Right : null or Tree;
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

   Boom_Now : Boolean := True;

   function Raises return C is
   begin
      if Boom_Now then
         raise Program_Error;
      end if;
      return Make (0);
   end Raises;

   function Raises_Tree return null or Tree is
   begin
      if Boom_Now then
         raise Program_Error;
      end if;
      return null;
   end Raises_Tree;

   function Raises_Int return Integer is
   begin
      if Boom_Now then
         raise Program_Error;
      end if;
      return 0;
   end Raises_Int;

   procedure Use2 (V : C; T : null or Tree) is
   begin
      Put_Line ("not reached" & V.Id'Image & Size (T)'Image);
   end Use2;

   X, Y : null or Tree;
   P    : Pair;
   D    : null or Duo;

   --  Print the sizes of X and Y, and whether every live payload belongs to
   --  X, Y, P or D (nothing lost, nothing finalized twice)

   procedure Show (What : String) is
      Owned : constant Natural :=
        Size (X) + Size (Y) + Size (P.A) + Size (P.B)
        + (if D = null then 0 else Size (D.Left) + Size (D.Right));
   begin
      Put_Line (What & ":" & Size (X)'Image & Size (Y)'Image
                & (if Live = Owned and then Errors = 0 then " ok"
                   else " LIVE" & Live'Image & " OWNED" & Owned'Image));
   end Show;

begin
   --  Moved into its own subtree

   X := (Val => Make (1), Left => Leaf (2), Right => null);
   begin
      X.Left := X'Move;
      Put_Line ("not raised");
   exception
      when Constraint_Error => Show ("own subtree");
   end;

   --  Conversion of a null value to the designated type

   begin
      declare
         Z : Tree := X'Move;
      begin
         Put_Line ("not raised" & Z.Val.Id'Image);
      end;
   exception
      when Constraint_Error => Show ("null to designated");
   end;

   --  The component before or after the moved one raises

   X := Leaf (3);
   Y := Leaf (4);
   begin
      Y := (Val => Raises, Left => X'Move, Right => null);
      Put_Line ("not raised");
   exception
      when Program_Error => Show ("component before");
   end;

   X := Leaf (5);
   begin
      D := (Left => X'Move, Right => Raises_Tree);
      Put_Line ("not raised");
   exception
      when Program_Error => Show ("component after");
   end;

   --  Two moves, the second one fails (its prefix is null)

   X := (Val => Make (7), Left => Leaf (8), Right => null);
   begin
      Y := (Val => Make (9), Left => X.Left'Move, Right => X.Right.Left'Move);
      Put_Line ("not raised");
   exception
      when Constraint_Error => Show ("second move");
   end;

   --  Aggregate of a type with optional components (not optional itself)

   X := Leaf (10);
   begin
      P := (A => X'Move, B => Raises_Tree, N => Raises_Int);
      Put_Line ("not raised");
   exception
      when Program_Error => Show ("record");
   end;

   --  Declaration

   X := Leaf (11);
   begin
      declare
         Z : null or Tree := (Val => Raises, Left => X'Move, Right => null);
      begin
         Put_Line ("not raised" & Size (Z)'Image);
      end;
   exception
      when Program_Error => Show ("declaration");
   end;

   --  Actuals (in an arbitrary order: X is null or unchanged)

   X := Leaf (12);
   begin
      Use2 (Raises, X'Move);
      Put_Line ("not raised");
   exception
      when Program_Error =>
         X := null;
         Show ("actuals");
   end;

   --  The value moved is not lost when nothing raises

   Boom_Now := False;
   X := Leaf (13);
   Y := (Val => Raises, Left => X'Move, Right => Raises_Tree);
   Show ("no exception");

   X := null;
   Y := null;
   D := null;
   Put_Line ("live" & Live'Image & " errors" & Errors'Image);
end Opt_Move_Exc;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: own subtree: 0 0 ok
--  OUTPUT: null to designated: 0 0 ok
--  OUTPUT: component before: 0 1 ok
--  OUTPUT: component after: 0 1 ok
--  OUTPUT: second move: 1 1 ok
--  OUTPUT: record: 0 1 ok
--  OUTPUT: declaration: 0 1 ok
--  OUTPUT: actuals: 0 1 ok
--  OUTPUT: no exception: 0 2 ok
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: own subtree: 0 0 ok
--  OUTPUT: null to designated: 0 0 ok
--  OUTPUT: component before: 0 1 ok
--  OUTPUT: component after: 0 1 ok
--  OUTPUT: second move: 1 1 ok
--  OUTPUT: record: 0 1 ok
--  OUTPUT: declaration: 0 1 ok
--  OUTPUT: actuals: 0 1 ok
--  OUTPUT: no exception: 0 2 ok
--  OUTPUT: live 0 errors 0
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  EXPECT-LINE: rejected: 0
