--  Test copy of examples/dom_tree.adb (unit renamed): built with the
--  interference check on and with -gnatp, at -O0 and -O2, under the memory
--  checker; the same output is expected in every variant.

--  A parent-pointer tree (a file system or DOM): the thing usually built
--  with a parent pointer in each node plus a list of child pointers, which
--  makes every edge a cycle (parent <-> child). Here the nodes live in a
--  growable array of optional nodes, Parent is a node id and Children an
--  optional array of ids. Shown: path to the root by parent links, moving
--  a subtree (refused when the target is inside it, by walking parent
--  links), deleting a subtree (its slots become null: stale ids are
--  detected with "Nodes (Id) = null"), adding during a traversal.
--
--  Build: gnatmake -gnatX0 dom_tree.adb (also -O2, -gnatp: same output;
--  valgrind-clean). No access types, no unchecked features.
--
--  Friction met while writing it (compiler at 3c180e53c):
--
--  1. "Parent : null or Node_Id;" for "no parent"
--     -> error: null inclusion is not yet supported for elementary types
--     Rewrite: a sentinel, No_Parent : constant Node_Id'Base := 0, and
--     Node_Id'Base wherever the sentinel may appear.
--
--  2. Growing the store while a loop iterates over part of it:
--     "for C of Nodes (Root).Children loop ... New_Node (..., C) ..."
--     compiles, then raises Program_Error "optional object is in use"
--     (System.Optional_Pins.Raise_In_Use) at the first growth: New_Node
--     replaces Nodes by a bigger array and moves every node into it while
--     the loop holds a reference into the old one. Physically the
--     children array being iterated survives the move (only the outer
--     array block is released), so the code is not really interfering at
--     the machine level, but the loop's iterable is a part of an object
--     that is moved away: the check is conservative, not wrong. With
--     -gnatp the same loop would be erroneous.
--     Rewrite: an index loop that re-reads "Nodes (Root).Children (I)" on
--     each iteration and holds nothing across the call (or copy the
--     children into a constant Id_Array before the loop).
--     Step 3.4 had let X'Move of a pinned block succeed (the block
--     keeping its pin); the loop still failed later, at the release of
--     the outer array. That relaxation was reverted: a move of a pinned
--     block again raises Program_Error before anything changes, here at
--     "Bigger (I) := Nodes (I)'Move" for the node whose children are
--     iterated. The index loop stays.
--
--  3. Appending a child id: as in graph.adb, "&" does not accept an
--     optional array operand; a slice of it is concatenated instead.
--     Resolved in step 3.4: "Nodes (Parent).Children & Last".
--
--  4. (Not listed before) Node was a discriminated record, Node (Len)
--     with Name : String (1 .. Len), because "null or String" was
--     rejected. Since step 3.4 it is "Name : null or String".
--
--  The grow-and-move loop (allocate a bigger array, 'Move each slot,
--  replace) is written by hand in New_Node; it works as written.

pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Example_Dom_Tree is

   type Node_Id is new Positive;
   type Id_Array is array (Positive range <>) of Node_Id;

   No_Parent : constant Node_Id'Base := 0;

   type Node is record
      Name     : null or String;
      Parent   : Node_Id'Base := No_Parent;
      Children : null or Id_Array;
   end record;

   type Node_Array is array (Node_Id range <>) of null or Node;

   Nodes : null or Node_Array;
   Last  : Node_Id'Base := 0;

   function Live (Id : Node_Id'Base) return Boolean is
     (Id in 1 .. Last and then Nodes (Id) /= null);

   function New_Node (Name : String; Parent : Node_Id'Base) return Node_Id is
   begin
      if Nodes = null then
         Nodes := Node_Array'(1 .. 4 => null);
      elsif Last = Nodes'Last then
         declare
            Bigger : null or Node_Array :=
              Node_Array'(1 .. 2 * Nodes'Last => null);
         begin
            for I in Nodes'Range loop
               Bigger (I) := Nodes (I)'Move;
            end loop;
            Nodes := Bigger'Move;
         end;
      end if;
      Last := Last + 1;
      Nodes (Last) := Node'(Name => Name, Parent => Parent, Children => null);
      if Parent /= No_Parent then
         if Nodes (Parent).Children = null then
            Nodes (Parent).Children := Id_Array'(1 => Last);
         else
            Nodes (Parent).Children := Nodes (Parent).Children & Last;
         end if;
      end if;
      return Last;
   end New_Node;

   procedure Detach (Id : Node_Id) is
      P : constant Node_Id'Base := Nodes (Id).Parent;
   begin
      if P = No_Parent then
         return;
      end if;
      declare
         Kept : Id_Array (1 .. Nodes (P).Children'Length - 1);
         N    : Natural := 0;
      begin
         for C of Nodes (P).Children loop
            if C /= Id then
               N := N + 1;
               Kept (N) := C;
            end if;
         end loop;
         Nodes (P).Children := (if N = 0 then null else Kept);
      end;
      Nodes (Id).Parent := No_Parent;
   end Detach;

   function Is_Ancestor (A, Of_Node : Node_Id) return Boolean is
      Cur : Node_Id'Base := Of_Node;
   begin
      while Cur /= No_Parent loop
         if Cur = A then
            return True;
         end if;
         Cur := Nodes (Cur).Parent;
      end loop;
      return False;
   end Is_Ancestor;

   procedure Move_Under (Id, New_Parent : Node_Id) is
   begin
      if Is_Ancestor (Id, New_Parent) then
         raise Constraint_Error with
           "cannot move " & Nodes (Id).Name & " under its own descendant "
           & Nodes (New_Parent).Name;
      end if;
      Detach (Id);
      Nodes (Id).Parent := New_Parent;
      if Nodes (New_Parent).Children = null then
         Nodes (New_Parent).Children := Id_Array'(1 => Id);
      else
         Nodes (New_Parent).Children := Nodes (New_Parent).Children & Id;
      end if;
   end Move_Under;

   procedure Delete_Subtree (Id : Node_Id) is
   begin
      Detach (Id);
      declare
         procedure Free (X : Node_Id) is
         begin
            if Nodes (X).Children /= null then
               for C of Nodes (X).Children loop
                  Free (C);
               end loop;
            end if;
            Nodes (X) := null;
         end Free;
      begin
         Free (Id);
      end;
   end Delete_Subtree;

   function Path (Id : Node_Id) return String is
     (if Nodes (Id).Parent = No_Parent then Nodes (Id).Name
      else Path (Nodes (Id).Parent) & "/" & Nodes (Id).Name);

   procedure Print (Id : Node_Id; Depth : Natural := 0) is
   begin
      Put_Line ((1 .. 2 * Depth => ' ') & Nodes (Id).Name
                & "  [" & Path (Id) & "]");
      if Nodes (Id).Children /= null then
         for C of Nodes (Id).Children loop
            Print (C, Depth + 1);
         end loop;
      end if;
   end Print;

   Root, Usr, Bin, Lib, Home, Ann, Docs, Tmp : Node_Id;
begin
   Root := New_Node ("", No_Parent);
   Usr  := New_Node ("usr", Root);
   Bin  := New_Node ("bin", Usr);
   Lib  := New_Node ("lib", Usr);
   Home := New_Node ("home", Root);
   Ann  := New_Node ("ann", Home);
   Docs := New_Node ("docs", Ann);
   Tmp  := New_Node ("tmp", Root);
   --  Add a file to every top-level directory. New_Node may grow the
   --  store (Nodes is replaced by a bigger array), so the loop must not
   --  hold a reference into Nodes across the call: "for C of
   --  Nodes (Root).Children loop" raises Program_Error "optional object
   --  is in use" at the first growth. An index loop re-reads the child id
   --  on every iteration and holds nothing across the call.
   for I in Nodes (Root).Children'Range loop
      declare
         F : constant Node_Id := New_Node ("readme", Nodes (Root).Children (I));
      begin
         Put_Line ("added " & Path (F));
      end;
   end loop;
   Print (Root);
   Put_Line ("ancestor(home, docs): " & Is_Ancestor (Home, Docs)'Image);
   Move_Under (Lib, Docs);
   Put_Line ("moved lib under docs:");
   Print (Root);
   begin
      Move_Under (Home, Lib);
   exception
      when Constraint_Error =>
         Put_Line ("refused: home under lib (lib is inside home)");
   end;
   Delete_Subtree (Ann);
   Put_Line ("deleted ann; docs live: " & Live (Docs)'Image
             & ", lib live: " & Live (Lib)'Image
             & ", bin live: " & Live (Bin)'Image);
   Print (Root);
   Put_Line ("slots" & Nodes'Length'Image & " used" & Last'Image
             & " tmp path " & Path (Tmp));
end Opt_Example_Dom_Tree;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: added /usr/readme
--  OUTPUT: added /home/readme
--  OUTPUT: added /tmp/readme
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     lib  [/usr/lib]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: ancestor(home, docs): TRUE
--  OUTPUT: moved lib under docs:
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:         lib  [/home/ann/docs/lib]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: refused: home under lib (lib is inside home)
--  OUTPUT: deleted ann; docs live: FALSE, lib live: FALSE, bin live: TRUE
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: slots 16 used 11 tmp path /tmp

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: added /usr/readme
--  OUTPUT: added /home/readme
--  OUTPUT: added /tmp/readme
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     lib  [/usr/lib]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: ancestor(home, docs): TRUE
--  OUTPUT: moved lib under docs:
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:         lib  [/home/ann/docs/lib]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: refused: home under lib (lib is inside home)
--  OUTPUT: deleted ann; docs live: FALSE, lib live: FALSE, bin live: TRUE
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: slots 16 used 11 tmp path /tmp

--  TEST: run -gnatX0 -gnatp
--  VALGRIND
--  OUTPUT: added /usr/readme
--  OUTPUT: added /home/readme
--  OUTPUT: added /tmp/readme
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     lib  [/usr/lib]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: ancestor(home, docs): TRUE
--  OUTPUT: moved lib under docs:
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:         lib  [/home/ann/docs/lib]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: refused: home under lib (lib is inside home)
--  OUTPUT: deleted ann; docs live: FALSE, lib live: FALSE, bin live: TRUE
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: slots 16 used 11 tmp path /tmp

--  TEST: run -gnatX0 -gnatp -O2
--  VALGRIND
--  OUTPUT: added /usr/readme
--  OUTPUT: added /home/readme
--  OUTPUT: added /tmp/readme
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     lib  [/usr/lib]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: ancestor(home, docs): TRUE
--  OUTPUT: moved lib under docs:
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     ann  [/home/ann]
--  OUTPUT:       docs  [/home/ann/docs]
--  OUTPUT:         lib  [/home/ann/docs/lib]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: refused: home under lib (lib is inside home)
--  OUTPUT: deleted ann; docs live: FALSE, lib live: FALSE, bin live: TRUE
--  OUTPUT:   []
--  OUTPUT:   usr  [/usr]
--  OUTPUT:     bin  [/usr/bin]
--  OUTPUT:     readme  [/usr/readme]
--  OUTPUT:   home  [/home]
--  OUTPUT:     readme  [/home/readme]
--  OUTPUT:   tmp  [/tmp]
--  OUTPUT:     readme  [/tmp/readme]
--  OUTPUT: slots 16 used 11 tmp path /tmp
