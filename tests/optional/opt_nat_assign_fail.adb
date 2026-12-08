--  Step 3.1: failures while the new value of an optional object is built
--  that leave storage behind (known limitations, hence no VALGRIND test):
--
--  - A copy fails when the Adjust of a controlled payload raises: as
--    RM 7.6.1 prescribes for Adjust, Program_Error is raised and the target
--    is unchanged, but the partial copy is not released (OPTIONAL_PLAN.md
--    4.3, decision 3).
--
--  - When the evaluation of a component of an aggregate fails after other
--    controlled components of the aggregate have been built, the target is
--    unchanged and the memory of the new node is released, but the
--    components already built are not finalized (their payloads stay
--    live). Stock GNAT also leaks the node itself in this case for an
--    allocator of an aggregate.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Count;   use Opt_Count;

procedure Opt_Nat_Assign_Fail is
   type Tree is record
      Data        : Integer;
      Pay         : Item;
      Left, Right : null or Tree;
   end record;

   function Count (X : null or Tree) return Natural is
     (if X = null then 0 else 1 + Count (X.Left) + Count (X.Right));

   function Leaf (D : Integer) return null or Tree is
     (Tree'(Data => D, others => <>));

   function Fail return Integer;

   function Fail return Integer is
   begin
      raise Constraint_Error;
      return 0;
   end Fail;

   X, Y : null or Tree;
begin
   X := (Data => 1, Pay => <>, Left => (Data => 2, others => <>),
         Right => (Data => 3, others => <>));
   Y := Leaf (4);

   Fail_Copy := True;

   begin
      Y := X;
      Put_Line ("FAIL no exception");
   exception
      when Program_Error =>
         Put_Line ("Program_Error, target unchanged: "
                   & Boolean'Image (Count (Y) = 1 and then Y.Data = 4));
   end;

   Fail_Copy := False;

   begin
      Y.Left := (Data => 5, Pay => <>, Left => Leaf (6), Right => Leaf (Fail));
      Put_Line ("FAIL no exception");
   exception
      when Constraint_Error =>
         Put_Line ("Constraint_Error, target unchanged: "
                   & Boolean'Image (Count (Y) = 1 and then Y.Left = null));
   end;
end Opt_Nat_Assign_Fail;

--  TEST: run -gnatX0
--  WITH: support/opt_count.ads support/opt_count.adb
--  OUTPUT: Program_Error, target unchanged: TRUE
--  OUTPUT: Constraint_Error, target unchanged: TRUE
