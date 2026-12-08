--  Steps 2.2 to 3.1: expanded code of the operations on optional objects

procedure Opt_Nat_Expanded is
   type Tree is record
      Data        : Integer;
      Left, Right : null or Tree;
   end record;

   function Leaf return null or Tree is (Tree'(Data => 0, others => <>));

   X, Y : null or Tree;
   B    : Boolean;
begin
   X := null;
   X := Y;
   X := Leaf;
   X := (Data => 1, others => <>);
   B := X = null;
   B := X = Y;
   Y.Data := 2;
end Opt_Nat_Expanded;

--  X := null releases the old value; X := Y copies Y into a temporary
--  (Adjust), then swaps the pointers, and the temporary is finalized (no
--  address test, X and Y being distinct objects); the result of Leaf and the
--  aggregate (built in place in the allocated memory, whose optional
--  components are set to null first and released, and which is freed, if the
--  aggregate raises) are moved into X; "= null" compares the pointer; "="
--  calls the equality function of the wrapper, which composes the equality
--  of the components; the selection has an access check.
--  TEST: compile -gnatX0 -gnatG
--  EXPECT: opt_nat_expanded__treeNIF (x);
--  EXPECT: N57b : opt_nat_expanded__treeNI := y;
--  EXPECT: opt_nat_expanded__treeNIA (N57b);
--  EXPECT: x._p := N57b._p;
--  EXPECT: N57b._p := P56b;
--  EXPECT: opt_nat_expanded__leaf'reference;
--  EXPECT: x._p := R66b.all._p;
--  EXPECT: R66b.all._p := P69b;
--  EXPECT: P77b.all.left._p := null;
--  EXPECT: opt_nat_expanded__treeNIF (P77b.all.left);
--  EXPECT: free P77b;
--  EXPECT: x._p := A83b._p;
--  EXPECT: A83b._p := P84b;
--  EXPECT: b := x._p = null;
--  EXPECT: b := opt_nat_expanded__treeNIE (x, y);
--  EXPECT: if l._p = null or else r._p = null then
--  EXPECT: return l._p = r._p;
--  EXPECT: opt_nat_expanded__treeNIE (l._p.all.left, r._p.all.left) and then
--  EXPECT: y._p.all.data := 2;
--  NOT-EXPECT: opt_nat_expanded__treeNIA (x)
--  NOT-EXPECT: x'address /=
--  NOT-EXPECT: : error:
