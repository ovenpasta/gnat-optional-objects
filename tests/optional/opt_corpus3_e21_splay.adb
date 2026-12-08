--  Review 8 corpus program (tools/review8/c/src/e21_splay.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Splay tree: recursive top-down splay with zig-zig / zig-zag rotations
--  on in out subtrees, insert / lookup / delete by splaying, split and
--  join, in-order traversal, statistics on access patterns.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E21_Splay is

   type Node is record
      Key   : Integer;
      Value : Natural := 0;
      Left  : null or Node;
      Right : null or Node;
   end record;

   subtype Tree is null or Node;

   Rotations : Natural := 0;

   procedure Rotate_Right (T : in out Tree) is
      L : Tree := T.Left;
   begin
      T.Left := L.Right;
      L.Right := T;
      T := L;
      Rotations := Rotations + 1;
   end Rotate_Right;

   procedure Rotate_Left (T : in out Tree) is
      R : Tree := T.Right;
   begin
      T.Right := R.Left;
      R.Left := T;
      T := R;
      Rotations := Rotations + 1;
   end Rotate_Left;

   --  brings the node with key K (or the last node on its search path)
   --  to the root

   procedure Splay (T : in out Tree; K : Integer) is
   begin
      if T = null or else T.Key = K then
         return;
      end if;
      if K < T.Key then
         if T.Left = null then
            return;
         end if;
         if K < T.Left.Key then
            Splay (T.Left.Left, K);
            Rotate_Right (T);
         elsif K > T.Left.Key then
            Splay (T.Left.Right, K);
            if T.Left.Right /= null then
               Rotate_Left (T.Left);
            end if;
         end if;
         if T.Left /= null then
            Rotate_Right (T);
         end if;
      else
         if T.Right = null then
            return;
         end if;
         if K > T.Right.Key then
            Splay (T.Right.Right, K);
            Rotate_Left (T);
         elsif K < T.Right.Key then
            Splay (T.Right.Left, K);
            if T.Right.Left /= null then
               Rotate_Right (T.Right);
            end if;
         end if;
         if T.Right /= null then
            Rotate_Left (T);
         end if;
      end if;
   end Splay;

   procedure Insert (T : in out Tree; K : Integer; V : Natural) is
   begin
      if T = null then
         T := Node'(Key => K, Value => V, Left => null, Right => null);
         return;
      end if;
      Splay (T, K);
      if T.Key = K then
         T.Value := V;
      elsif K < T.Key then
         declare
            N : Node := (Key => K, Value => V, Left => T.Left, Right => null);
         begin
            T.Left := null;
            N.Right := T;
            T := N;
         end;
      else
         declare
            N : Node := (Key => K, Value => V, Left => null, Right => T.Right);
         begin
            T.Right := null;
            N.Left := T;
            T := N;
         end;
      end if;
   end Insert;

   function Find (T : in out Tree; K : Integer; V : out Natural) return Boolean is
   begin
      Splay (T, K);
      if T /= null and then T.Key = K then
         V := T.Value;
         return True;
      end if;
      V := 0;
      return False;
   end Find;

   function Max_Key (T : Tree) return Integer is
     (if T.Right = null then T.Key else Max_Key (T.Right));

   --  join two trees, every key of L smaller than every key of R

   procedure Join (L : in out Tree; R : in out Tree; Result : out Tree) is
   begin
      if L = null then
         Result := R;
      else
         Splay (L, Max_Key (L));
         L.Right := R;
         Result := L;
      end if;
      L := null;
      R := null;
   end Join;

   procedure Delete (T : in out Tree; K : Integer) is
   begin
      Splay (T, K);
      if T = null or else T.Key /= K then
         return;
      end if;
      declare
         L : Tree := T.Left;
         R : Tree := T.Right;
      begin
         Join (L, R, T);
      end;
   end Delete;

   procedure Split (T : in out Tree; K : Integer; Lo, Hi : out Tree) is
   begin
      Lo := null;
      Hi := null;
      if T = null then
         return;
      end if;
      Splay (T, K);
      if T.Key <= K then
         Hi := T.Right;
         T.Right := null;
         Lo := T;
      else
         Lo := T.Left;
         T.Left := null;
         Hi := T;
      end if;
      T := null;
   end Split;

   procedure Walk (T : Tree) is
   begin
      if T /= null then
         Walk (T.Left);
         Put (T.Key'Image & "=" & T.Value'Image);
         Walk (T.Right);
      end if;
   end Walk;

   function Size (T : Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function Depth (T : Tree) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Depth (T.Left), Depth (T.Right)));

   function Is_BST (T : Tree; Lo, Hi : Integer) return Boolean is
     (T = null or else
        (T.Key > Lo and then T.Key < Hi
         and then Is_BST (T.Left, Lo, T.Key)
         and then Is_BST (T.Right, T.Key, Hi)));

   Root   : Tree;
   V      : Natural;
   Found  : Natural := 0;
   Lo, Hi : Tree;
begin
   for I in 1 .. 64 loop
      Insert (Root, (I * 37) mod 101, I);
   end loop;
   Put_Line ("size" & Size (Root)'Image & " depth" & Depth (Root)'Image
             & " bst " & Is_BST (Root, Integer'First, Integer'Last)'Image);
   Put_Line ("root after inserts" & Root.Key'Image);

   for K in 0 .. 100 loop
      if Find (Root, K, V) then
         Found := Found + V;
      end if;
   end loop;
   Put_Line ("sum of found values" & Found'Image
             & " depth" & Depth (Root)'Image);

   --  sequential access makes the tree a path, then a few random lookups
   for K in reverse 0 .. 100 loop
      if Find (Root, K, V) then
         null;
      end if;
   end loop;
   Put_Line ("depth after reverse scan" & Depth (Root)'Image
             & " root" & Root.Key'Image);
   if Find (Root, 50, V) then
      Put_Line ("found 50 ->" & V'Image & " root" & Root.Key'Image);
   end if;

   for K in 1 .. 30 loop
      Delete (Root, (K * 37) mod 101);
   end loop;
   Put_Line ("after deletes size" & Size (Root)'Image
             & " bst " & Is_BST (Root, Integer'First, Integer'Last)'Image);
   Put ("contents:"); Walk (Root); New_Line;

   Split (Root, 50, Lo, Hi);
   Put_Line ("split at 50:" & Size (Lo)'Image & Size (Hi)'Image
             & " root null " & Boolean'Image (Root = null));
   Put ("lo:"); Walk (Lo); New_Line;
   Put ("hi:"); Walk (Hi); New_Line;
   Join (Lo, Hi, Root);
   Put_Line ("joined size" & Size (Root)'Image
             & " bst " & Is_BST (Root, Integer'First, Integer'Last)'Image
             & " lo/hi null " & Boolean'Image (Lo = null and Hi = null));
   Put_Line ("rotations" & Rotations'Image);
end Opt_Corpus3_E21_Splay;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: size 64 depth 11 bst TRUE
--  OUTPUT: root after inserts 45
--  OUTPUT: sum of found values 2080 depth 64
--  OUTPUT: depth after reverse scan 64 root 2
--  OUTPUT: found 50 -> 15 root 50
--  OUTPUT: after deletes size 34 bst TRUE
--  OUTPUT: contents: 2= 41 5= 52 8= 63 9= 33 12= 44 15= 55 19= 36 22= 47 25= 58 29= 39 32= 50 35= 61 36= 31 39= 42 42= 53 45= 64 46= 34 49= 45 52= 56 56= 37 59= 48 62= 59 66= 40 69= 51 72= 62 73= 32 76= 43 79= 54 83= 35 86= 46 89= 57 93= 38 96= 49 99= 60
--  OUTPUT: split at 50: 18 16 root null TRUE
--  OUTPUT: lo: 2= 41 5= 52 8= 63 9= 33 12= 44 15= 55 19= 36 22= 47 25= 58 29= 39 32= 50 35= 61 36= 31 39= 42 42= 53 45= 64 46= 34 49= 45
--  OUTPUT: hi: 52= 56 56= 37 59= 48 62= 59 66= 40 69= 51 72= 62 73= 32 76= 43 79= 54 83= 35 86= 46 89= 57 93= 38 96= 49 99= 60
--  OUTPUT: joined size 34 bst TRUE lo/hi null TRUE
--  OUTPUT: rotations 1077

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: size 64 depth 11 bst TRUE
--  OUTPUT: root after inserts 45
--  OUTPUT: sum of found values 2080 depth 64
--  OUTPUT: depth after reverse scan 64 root 2
--  OUTPUT: found 50 -> 15 root 50
--  OUTPUT: after deletes size 34 bst TRUE
--  OUTPUT: contents: 2= 41 5= 52 8= 63 9= 33 12= 44 15= 55 19= 36 22= 47 25= 58 29= 39 32= 50 35= 61 36= 31 39= 42 42= 53 45= 64 46= 34 49= 45 52= 56 56= 37 59= 48 62= 59 66= 40 69= 51 72= 62 73= 32 76= 43 79= 54 83= 35 86= 46 89= 57 93= 38 96= 49 99= 60
--  OUTPUT: split at 50: 18 16 root null TRUE
--  OUTPUT: lo: 2= 41 5= 52 8= 63 9= 33 12= 44 15= 55 19= 36 22= 47 25= 58 29= 39 32= 50 35= 61 36= 31 39= 42 42= 53 45= 64 46= 34 49= 45
--  OUTPUT: hi: 52= 56 56= 37 59= 48 62= 59 66= 40 69= 51 72= 62 73= 32 76= 43 79= 54 83= 35 86= 46 89= 57 93= 38 96= 49 99= 60
--  OUTPUT: joined size 34 bst TRUE lo/hi null TRUE
--  OUTPUT: rotations 1077
