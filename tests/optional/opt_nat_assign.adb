--  Step 3.1: the assignment protocol of optional objects. Each node of the
--  tree has a controlled payload (support/opt_count.ads) that counts its
--  live objects, its copies (Adjust) and its finalizations: they prove that
--  every payload is finalized exactly once, that a value built for the
--  assignment (aggregate, function result, implicit allocation) is moved
--  into the target without a copy, and that a failed evaluation of the new
--  value leaves the target unchanged.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Count;   use Opt_Count;

procedure Opt_Nat_Assign is
   type Tree is record
      Data        : Integer;
      Pay         : Item;
      Left, Right : null or Tree;
   end record;

   function Count (X : null or Tree) return Natural is
     (if X = null then 0 else 1 + Count (X.Left) + Count (X.Right));

   function Leaf (D : Integer) return null or Tree is
     (Tree'(Data => D, others => <>));

   function Node (D : Integer; L : null or Tree) return Tree is
     (Data => D, Pay => <>, Left => L, Right => null);

   function Fail return Integer;

   function Fail return Integer is
   begin
      raise Constraint_Error;
      return 0;
   end Fail;

   procedure Check
     (Msg    : String;
      X      : null or Tree;
      Nodes  : Natural;
      Alive  : Natural;
      Copied : Natural;
      Final  : Natural);
   --  Check the number of nodes of X, of live payloads, and of payloads
   --  copied and finalized since the previous call

   procedure Check
     (Msg    : String;
      X      : null or Tree;
      Nodes  : Natural;
      Alive  : Natural;
      Copied : Natural;
      Final  : Natural)
   is
      OK : constant Boolean :=
        Count (X) = Nodes and then Live = Alive and then Copies = Copied
          and then Finals = Final;
   begin
      Put_Line ((if OK then "ok   " else "FAIL ") & Msg);

      if not OK then
         Put_Line ("     nodes" & Count (X)'Image & " live" & Live'Image
                   & " copies" & Copies'Image & " finals" & Finals'Image);
      end if;

      Reset;
   end Check;

   X, Y : null or Tree;
begin
   X := (Data => 1, Pay => <>, Left => (Data => 2, others => <>),
         Right => (Data => 3, others => <>));
   Check ("aggregate built in place, no copy", X, 3, 3, 0, 0);
   X := X;  --  Warning: useless assignment
   Check ("X := X is a no-op", X, 3, 3, 0, 0);
   Y := X;
   Check ("Y := X copies 3 nodes", Y, 3, 6, 3, 0);
   X := X.Left;
   Check ("X := X.Left copies 1 node, releases 3", X, 1, 4, 1, 3);
   X := Y;
   Reset;
   X.Left.Left := (Data => 4, others => <>);
   Check ("aggregate moved into a component", X, 4, 7, 0, 0);
   X.Left := X.Left.Left;
   Check ("X.Left := X.Left.Left copies 1, releases 2", X, 3, 6, 1, 2);
   X.Left := X;
   Check ("X.Left := X copies 3, releases 1", X, 5, 8, 3, 1);
   X.Left.Left := X.Left.Left;
   Check ("component assigned to itself", X, 5, 8, 0, 0);
   X := null;
   Check ("X := null releases 5", X, 0, 3, 0, 5);
   X := Leaf (5);
   Check ("function result moved", X, 1, 4, 0, 0);
   X.Right := Node (6, null);
   Check ("function result of the designated type moved", X, 2, 5, 0, 0);
   X.Right.Left := Y.Left;
   Check ("copy into a component", X, 3, 6, 1, 0);

   --  Failure of the evaluation of the new value: the target is unchanged,
   --  nothing is copied, leaked or finalized twice

   begin
      X.Left := (Data => Fail, others => <>);
   exception
      when Constraint_Error =>
         Check ("failed aggregate leaves the target", X, 3, 6, 0, 0);
   end;

   begin
      X := Node (Fail, null);
   exception
      when Constraint_Error =>
         Check ("failed function call leaves the target", X, 3, 6, 0, 0);
   end;

   begin
      X.Left := Node (7, Leaf (Fail));
   exception
      when Constraint_Error =>
         Check ("failed actual leaves the target", X, 3, 6, 0, 0);
   end;

   begin
      Y.Left.Left := (Data => 8, Pay => <>, Left => Leaf (9),
                      Right => (Data => Fail, others => <>));
   exception
      when Constraint_Error =>
         Check ("failed nested aggregate leaves the target", Y, 3, 6, 0, 0);
   end;

   --  Initializations: a copy of an object, or a new value built once

   declare
      Z : null or Tree := X;
   begin
      Check ("initialization by an object copies", Z, 3, 9, 3, 0);
      Z.Left := Z;
      Check ("in a nested scope", Z, 6, 12, 3, 0);
   end;

   Check ("released at the end of the scope", X, 3, 6, 0, 6);

   declare
      Z : null or Tree := (Data => 8, others => <>);
      W : null or Tree := Node (9, null);
      V : null or Tree := Leaf (10);
   begin
      Check ("initializations by new values do not copy", Z, 1, 9, 0, 0);
      Check ("initialization by a function result", W, 1, 9, 0, 0);
      Check ("initialization by an optional function result", V, 1, 9, 0, 0);
   end;

   Y := null;
   X := null;
   Check ("all released", X, 0, 0, 0, 9);
end Opt_Nat_Assign;

--  TEST: run -gnatX0
--  WITH: support/opt_count.ads support/opt_count.adb
--  VALGRIND
--  OUTPUT: ok   aggregate built in place, no copy
--  OUTPUT: ok   X := X is a no-op
--  OUTPUT: ok   Y := X copies 3 nodes
--  OUTPUT: ok   X := X.Left copies 1 node, releases 3
--  OUTPUT: ok   aggregate moved into a component
--  OUTPUT: ok   X.Left := X.Left.Left copies 1, releases 2
--  OUTPUT: ok   X.Left := X copies 3, releases 1
--  OUTPUT: ok   component assigned to itself
--  OUTPUT: ok   X := null releases 5
--  OUTPUT: ok   function result moved
--  OUTPUT: ok   function result of the designated type moved
--  OUTPUT: ok   copy into a component
--  OUTPUT: ok   failed aggregate leaves the target
--  OUTPUT: ok   failed function call leaves the target
--  OUTPUT: ok   failed actual leaves the target
--  OUTPUT: ok   failed nested aggregate leaves the target
--  OUTPUT: ok   initialization by an object copies
--  OUTPUT: ok   in a nested scope
--  OUTPUT: ok   released at the end of the scope
--  OUTPUT: ok   initializations by new values do not copy
--  OUTPUT: ok   initialization by a function result
--  OUTPUT: ok   initialization by an optional function result
--  OUTPUT: ok   all released

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_count.ads support/opt_count.adb
--  VALGRIND
--  OUTPUT: ok   aggregate built in place, no copy
--  OUTPUT: ok   X := X is a no-op
--  OUTPUT: ok   Y := X copies 3 nodes
--  OUTPUT: ok   X := X.Left copies 1 node, releases 3
--  OUTPUT: ok   aggregate moved into a component
--  OUTPUT: ok   X.Left := X.Left.Left copies 1, releases 2
--  OUTPUT: ok   X.Left := X copies 3, releases 1
--  OUTPUT: ok   component assigned to itself
--  OUTPUT: ok   X := null releases 5
--  OUTPUT: ok   function result moved
--  OUTPUT: ok   function result of the designated type moved
--  OUTPUT: ok   copy into a component
--  OUTPUT: ok   failed aggregate leaves the target
--  OUTPUT: ok   failed function call leaves the target
--  OUTPUT: ok   failed actual leaves the target
--  OUTPUT: ok   failed nested aggregate leaves the target
--  OUTPUT: ok   initialization by an object copies
--  OUTPUT: ok   in a nested scope
--  OUTPUT: ok   released at the end of the scope
--  OUTPUT: ok   initializations by new values do not copy
--  OUTPUT: ok   initialization by a function result
--  OUTPUT: ok   initialization by an optional function result
--  OUTPUT: ok   all released

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_count.ads support/opt_count.adb
--  VALGRIND
--  OUTPUT: ok   aggregate built in place, no copy
--  OUTPUT: ok   X := X is a no-op
--  OUTPUT: ok   Y := X copies 3 nodes
--  OUTPUT: ok   X := X.Left copies 1 node, releases 3
--  OUTPUT: ok   aggregate moved into a component
--  OUTPUT: ok   X.Left := X.Left.Left copies 1, releases 2
--  OUTPUT: ok   X.Left := X copies 3, releases 1
--  OUTPUT: ok   component assigned to itself
--  OUTPUT: ok   X := null releases 5
--  OUTPUT: ok   function result moved
--  OUTPUT: ok   function result of the designated type moved
--  OUTPUT: ok   copy into a component
--  OUTPUT: ok   failed aggregate leaves the target
--  OUTPUT: ok   failed function call leaves the target
--  OUTPUT: ok   failed actual leaves the target
--  OUTPUT: ok   failed nested aggregate leaves the target
--  OUTPUT: ok   initialization by an object copies
--  OUTPUT: ok   in a nested scope
--  OUTPUT: ok   released at the end of the scope
--  OUTPUT: ok   initializations by new values do not copy
--  OUTPUT: ok   initialization by a function result
--  OUTPUT: ok   initialization by an optional function result
--  OUTPUT: ok   all released
