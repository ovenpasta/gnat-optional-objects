--  Non-interference corpus (review6/corpus/src/c11_visitor.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Visitors over a general tree (first child / next sibling, both
--  optional). Read-only visitors through access-to-subprogram values that
--  also read the global structure; modifying visitors that receive the
--  node in out and replace/prune its children; a visitor that, while
--  visiting one node (passed by reference), replaces a DIFFERENT node of
--  another tree; releasing a sibling subtree while recursing into another.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C11_Visitor is

   type Node is record
      Label    : Character;
      Weight   : Integer := 1;
      Child    : null or Node;
      Sibling  : null or Node;
   end record;

   subtype Tree is null or Node;

   type Reader is access procedure (N : Node; Depth : Natural);
   type Writer is access procedure (N : in out Node);

   procedure Walk (T : Tree; Visit : Reader; Depth : Natural := 0) is
   begin
      if T /= null then
         Visit (T, Depth);
         Walk (T.Child, Visit, Depth + 1);
         Walk (T.Sibling, Visit, Depth);
      end if;
   end Walk;

   procedure Modify (T : in out Tree; Visit : Writer) is
   begin
      if T /= null then
         Visit (T);
         Modify (T.Child, Visit);
         Modify (T.Sibling, Visit);
      end if;
   end Modify;

   function Leaf (C : Character; W : Integer := 1) return Tree is
     (Node'(Label => C, Weight => W, others => <>));

   procedure Add_Child (Parent : in out Node; T : Tree) is
      procedure Add_Last (S : in out Tree) is
      begin
         if S = null then
            S := T;
         else
            Add_Last (S.Sibling);
         end if;
      end Add_Last;
   begin
      Add_Last (Parent.Child);
   end Add_Child;

   Main, Mirror : Tree;
   Total        : Integer := 0;
   Line         : String (1 .. 40);
   Last         : Natural := 0;

   procedure Print (N : Node; Depth : Natural) is
   begin
      Put_Line ((1 .. 2 * Depth => ' ') & N.Label & N.Weight'Image);
   end Print;

   procedure Sum_With_Global (N : Node; Depth : Natural) is
   begin
      --  reads the global tree while N is a part of it
      Total := Total + N.Weight * (Depth + 1)
        + (if Main.Label = N.Label then 100 else 0);
   end Sum_With_Global;

   procedure Collect (N : Node; Depth : Natural) is
   begin
      Last := Last + 1;
      Line (Last) := N.Label;
   end Collect;

   procedure Double (N : in out Node) is
   begin
      N.Weight := N.Weight * 2;
   end Double;

   procedure Prune_Heavy_Children (N : in out Node) is
   begin
      while N.Child /= null and then N.Child.Weight > 6 loop
         N.Child := N.Child.Sibling;
      end loop;
   end Prune_Heavy_Children;

   procedure Expand_Leaves (N : in out Node) is
   begin
      if N.Child = null and then N.Label in 'a' .. 'z' then
         N.Child := Leaf (Character'Val (Character'Pos (N.Label) - 32));
      end if;
   end Expand_Leaves;

   procedure Touch_Mirror (N : in out Node) is
   begin
      --  N is a part of Main; Mirror is a different tree: replace its root
      if N.Label = 'c' then
         Mirror := Node'(Label => 'M', Weight => N.Weight,
                         Child => Mirror, Sibling => null);
      end if;
   end Touch_Mirror;

   procedure Drop_Siblings_Then_Recurse (T : in out Tree) is
   begin
      if T /= null then
         T.Sibling := null;
         Drop_Siblings_Then_Recurse (T.Child);
      end if;
   end Drop_Siblings_Then_Recurse;

begin
   Main := Leaf ('r');
   Add_Child (Main, Leaf ('a', 2));
   Add_Child (Main, Leaf ('b', 3));
   Add_Child (Main.Child, Leaf ('c', 4));
   Add_Child (Main.Child, Leaf ('d', 5));
   Add_Child (Main.Child.Sibling, Leaf ('e', 6));
   Walk (Main, Print'Access);
   Walk (Main, Sum_With_Global'Access);
   Put_Line ("weighted:" & Total'Image);

   Mirror := Main.Child;
   Modify (Main, Double'Access);
   Modify (Main.Child, Touch_Mirror'Access);
   Last := 0;
   Walk (Mirror, Collect'Access);
   Put_Line ("mirror: " & Line (1 .. Last) & Mirror.Weight'Image);

   Modify (Main, Prune_Heavy_Children'Access);
   Modify (Main, Expand_Leaves'Access);
   Walk (Main, Print'Access);

   for I in 1 .. 2 loop
      Modify (Main.Child, Double'Access);
   end loop;
   Main.Child.Sibling := Mirror;
   Drop_Siblings_Then_Recurse (Main.Child);
   Last := 0;
   Walk (Main, Collect'Access);
   Put_Line ("after drop: " & Line (1 .. Last));
   Total := 0;
   Walk (Main.Child, Sum_With_Global'Access);
   Put_Line ("subtree:" & Total'Image);
   Mirror := null;
   Main := Main.Child;
   Walk (Main, Print'Access);
end Opt_Corpus_C11_Visitor;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: r 1
--  OUTPUT:   a 2
--  OUTPUT:     c 4
--  OUTPUT:     d 5
--  OUTPUT:   b 3
--  OUTPUT:     e 6
--  OUTPUT: weighted: 156
--  OUTPUT: mirror: Macdbe 8
--  OUTPUT: r 2
--  OUTPUT:   a 4
--  OUTPUT:     A 1
--  OUTPUT:   b 6
--  OUTPUT:     B 1
--  OUTPUT: after drop: raA
--  OUTPUT: subtree: 24
--  OUTPUT: a 16
--  OUTPUT:   A 4

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: r 1
--  OUTPUT:   a 2
--  OUTPUT:     c 4
--  OUTPUT:     d 5
--  OUTPUT:   b 3
--  OUTPUT:     e 6
--  OUTPUT: weighted: 156
--  OUTPUT: mirror: Macdbe 8
--  OUTPUT: r 2
--  OUTPUT:   a 4
--  OUTPUT:     A 1
--  OUTPUT:   b 6
--  OUTPUT:     B 1
--  OUTPUT: after drop: raA
--  OUTPUT: subtree: 24
--  OUTPUT: a 16
--  OUTPUT:   A 4

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: r 1
--  OUTPUT:   a 2
--  OUTPUT:     c 4
--  OUTPUT:     d 5
--  OUTPUT:   b 3
--  OUTPUT:     e 6
--  OUTPUT: weighted: 156
--  OUTPUT: mirror: Macdbe 8
--  OUTPUT: r 2
--  OUTPUT:   a 4
--  OUTPUT:     A 1
--  OUTPUT:   b 6
--  OUTPUT:     B 1
--  OUTPUT: after drop: raA
--  OUTPUT: subtree: 24
--  OUTPUT: a 16
--  OUTPUT:   A 4

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: r 1
--  OUTPUT:   a 2
--  OUTPUT:     c 4
--  OUTPUT:     d 5
--  OUTPUT:   b 3
--  OUTPUT:     e 6
--  OUTPUT: weighted: 156
--  OUTPUT: mirror: Macdbe 8
--  OUTPUT: r 2
--  OUTPUT:   a 4
--  OUTPUT:     A 1
--  OUTPUT:   b 6
--  OUTPUT:     B 1
--  OUTPUT: after drop: raA
--  OUTPUT: subtree: 24
--  OUTPUT: a 16
--  OUTPUT:   A 4
