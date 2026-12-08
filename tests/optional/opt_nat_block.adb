--  Steps 2.2 to 3.1: the tree example of OPTIONAL_PLAN.md section 1 (without
--  'Move) and other recursive structures written with null inclusions only
--  (no access type, no unchecked conversion), in a nested block

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Nat_Block is
begin
   declare
      subtype Element is Integer;

      --  The tree of OPTIONAL_PLAN.md section 1

      type Tree is record
         Data        : Element;
         Left, Right : null or Tree;       --  recursion allowed; default null
      end record;

      procedure Insert (X : in out null or Tree; V : Element);
      --  Insert V in the binary search tree X

      function Count (X : null or Tree) return Natural;
      function Sum (X : null or Tree) return Integer;
      function Mirror (X : null or Tree) return null or Tree;
      function Leaf (V : Element) return null or Tree;

      --  A linked list

      type Node is record
         Value : Integer;
         Next  : null or Node;
      end record;

      procedure Append (L : in out null or Node; V : Integer);
      function Reverse_List (L : null or Node) return null or Node;
      function Image (L : null or Node) return String;

      --  An array of optional records, a record with several optional
      --  components

      type Forest is array (1 .. 3) of null or Tree;

      type Pair is record
         First, Second : null or Tree;
         Tag           : Natural := 0;
      end record;

      --  Mutual recursion

      type A;
      type B is record
         W  : Integer;
         As : null or A;
      end record;
      type A is record
         V  : Integer;
         Bs : null or B;
      end record;

      function Depth (X : null or A) return Natural;

      procedure Insert (X : in out null or Tree; V : Element) is
      begin
         if X = null then
            X := (Data => V, others => <>);
         elsif V < X.Data then
            Insert (X.Left, V);
         else
            Insert (X.Right, V);
         end if;
      end Insert;

      function Count (X : null or Tree) return Natural is
        (if X = null then 0 else 1 + Count (X.Left) + Count (X.Right));

      function Sum (X : null or Tree) return Integer is
      begin
         if X = null then
            return 0;
         end if;

         return X.Data + Sum (X.Left) + Sum (X.Right);
      end Sum;

      function Mirror (X : null or Tree) return null or Tree is
      begin
         if X = null then
            return null;
         end if;

         return (Data => X.Data, Left => Mirror (X.Right),
                 Right => Mirror (X.Left));
      end Mirror;

      function Leaf (V : Element) return null or Tree is
        (Tree'(Data => V, Left => null, Right => null));

      procedure Append (L : in out null or Node; V : Integer) is
      begin
         if L = null then
            L := (Value => V, Next => null);
         else
            Append (L.Next, V);
         end if;
      end Append;

      function Reverse_List (L : null or Node) return null or Node is
         Result : null or Node;
         Cur    : null or Node := L;
      begin
         while Cur /= null loop
            Result := (Value => Cur.Value, Next => Result);
            Cur := Cur.Next;
         end loop;

         return Result;
      end Reverse_List;

      function Image (L : null or Node) return String is
        (if L = null then "" else L.Value'Image & Image (L.Next));

      function Depth (X : null or A) return Natural is
        (if X = null then 0
         elsif X.Bs = null then 1
         else 2 + Depth (X.Bs.As));

      procedure Check (Cond : Boolean; Msg : String);

      procedure Check (Cond : Boolean; Msg : String) is
      begin
         Put_Line ((if Cond then "ok   " else "FAIL ") & Msg);
      end Check;

      Values : constant array (1 .. 7) of Element := [5, 3, 8, 1, 4, 7, 2];

   begin
      --  The example of OPTIONAL_PLAN.md section 1, without 'Move

      declare
         E : constant Element := 1;
         F : constant Element := 2;
         G : constant Element := 3;
         X : null or Tree;                    --  default initialized to null
      begin
         Check (X = null, "default null");
         X := (Data => E, others => <>);
         X.Left := (Data => F, Left => <>, Right => (Data => G, others => <>));
         Check (Count (X) = 3 and then X.Left.Right.Data = G, "example built");
         X.Left.Right := null;                --  shrink
         Check (Count (X) = 2 and then X.Left.Right = null, "example shrunk");
         X := null;                           --  whole tree released
         Check (Count (X) = 0, "example released");
      end;

      --  Binary search tree: in out parameter, recursive functions, function
      --  results

      declare
         T, M : null or Tree;
      begin
         for V of Values loop
            Insert (T, V);
         end loop;

         Check (Count (T) = 7 and then Sum (T) = 30, "insert");
         M := Mirror (T);
         Check (Count (M) = 7 and then M.Left.Data = 8
                  and then T.Left.Data = 3, "mirror");
         Check (M /= T and then Mirror (M) = T, "deep equality");
         M := T;
         M.Left.Data := 0;
         Check (T.Left.Data = 3, "copy is deep");
         T := T.Right;
         Check (Count (T) = 2 and then T.Data = 8, "subtree assigned");
         T.Left := T;
         Check (Count (T) = 3 and then T.Left.Left.Data = 7,
                "tree assigned into its own subtree");
         T := Leaf (5);
         Check (Count (T) = 1 and then T.Data = 5, "function result assigned");
      end;

      --  Linked list: build, reverse, traverse

      declare
         L, R : null or Node;
      begin
         for I in 1 .. 5 loop
            Append (L, I);
         end loop;

         R := Reverse_List (L);
         Check (Image (L) = " 1 2 3 4 5" and then Image (R) = " 5 4 3 2 1",
                "list reversed");
         L := L.Next.Next;
         Check (Image (L) = " 3 4 5", "list shortened");
      end;

      --  Array of optional records, record with several optional components

      declare
         FA, FB : Forest;
         P, Q   : Pair;
      begin
         FA (2) := Leaf (1);
         FA (2).Left := Leaf (0);
         FB := FA;
         Check (FA = FB and then FB (1) = null and then Count (FB (2)) = 2,
                "array of optionals copied");
         FB (2).Left.Data := 7;
         Check (FA /= FB and then FA (2).Left.Data = 0, "array copy is deep");
         P := (First => Leaf (1), Second => null, Tag => 1);
         Q := P;
         Q.Second := Q.First;
         Check (P /= Q and then Count (Q.Second) = 1 and then P.Second = null,
                "record of optionals");
         Q.Second := null;
         Check (P = Q, "record equality composes");
      end;

      --  Mutual recursion

      declare
         X : constant null or A :=
           (V => 1, Bs => (W => 2, As => (V => 3, Bs => null)));
         Y : null or A;
      begin
         Check (Depth (X) = 3 and then X.Bs.As.V = 3, "mutual recursion");
         Y := X;
         Y.Bs.As.Bs := (W => 4, As => null);
         Check (Depth (X) = 3 and then Depth (Y) = 4, "mutual recursion copy");
      end;
   end;
end Opt_Nat_Block;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy

--  TEST: run -gnatX0 -gnata -gnatVa
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy

--  TEST: run -gnatX0 -gnatwa -gnatwe -gnaty
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy
