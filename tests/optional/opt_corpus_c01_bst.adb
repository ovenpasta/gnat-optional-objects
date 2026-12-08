--  Non-interference corpus (review6/corpus/src/c01_bst.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Binary search tree: recursive insert/delete, rotations, iterative
--  lookup with a cursor copy, height balancing check, in-order dump.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C01_Bst is

   type Node is record
      Key         : Integer;
      Count       : Natural := 1;
      Left, Right : null or Node;
   end record;

   subtype Tree is null or Node;
   type Integer_Array is array (Positive range <>) of Integer;

   procedure Insert (T : in out Tree; K : Integer) is
   begin
      if T = null then
         T := Node'(Key => K, others => <>);
      elsif K < T.Key then
         Insert (T.Left, K);
      elsif K > T.Key then
         Insert (T.Right, K);
      else
         T.Count := T.Count + 1;
      end if;
   end Insert;

   function Min_Key (T : Tree) return Integer is
     (if T.Left = null then T.Key else Min_Key (T.Left));

   procedure Delete (T : in out Tree; K : Integer) is
   begin
      if T = null then
         return;
      elsif K < T.Key then
         Delete (T.Left, K);
      elsif K > T.Key then
         Delete (T.Right, K);
      elsif T.Left = null then
         T := T.Right;
      elsif T.Right = null then
         T := T.Left;
      else
         declare
            M : constant Integer := Min_Key (T.Right);
         begin
            T.Key := M;
            Delete (T.Right, M);
         end;
      end if;
   end Delete;

   procedure Rotate_Left (T : in out Tree) is
      R : Tree := T.Right;
   begin
      T.Right := R.Left;
      R.Left := T;
      T := R;
   end Rotate_Left;

   procedure Rotate_Right (T : in out Tree) is
      L : Tree := T.Left;
   begin
      T.Left := L.Right;
      L.Right := T;
      T := L;
   end Rotate_Right;

   function Height (T : Tree) return Natural is
     (if T = null then 0
      else 1 + Natural'Max (Height (T.Left), Height (T.Right)));

   procedure Balance (T : in out Tree) is
   begin
      if T = null then
         return;
      end if;
      Balance (T.Left);
      Balance (T.Right);
      if Height (T.Left) > Height (T.Right) + 1 then
         Rotate_Right (T);
      elsif Height (T.Right) > Height (T.Left) + 1 then
         Rotate_Left (T);
      end if;
   end Balance;

   procedure Dump (T : Tree) is
   begin
      if T /= null then
         Dump (T.Left);
         Put (T.Key'Image);
         if T.Count > 1 then
            Put ("x" & T.Count'Image);
         end if;
         Dump (T.Right);
      end if;
   end Dump;

   function Contains (T : Tree; K : Integer) return Boolean is
      Cur : Tree := T;
   begin
      while Cur /= null loop
         if K = Cur.Key then
            return True;
         elsif K < Cur.Key then
            Cur := Cur.Left;
         else
            Cur := Cur.Right;
         end if;
      end loop;
      return False;
   end Contains;

   Root : Tree;
begin
   for K of Integer_Array'(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 5, 3) loop
      Insert (Root, K);
   end loop;
   Put ("sorted:"); Dump (Root); New_Line;
   Put_Line ("height:" & Height (Root)'Image);
   for I in 1 .. 4 loop
      Balance (Root);
   end loop;
   Put_Line ("balanced height:" & Height (Root)'Image);
   Put ("after balance:"); Dump (Root); New_Line;
   Delete (Root, 4);
   Delete (Root, 1);
   Delete (Root, 10);
   Delete (Root, 42);
   Put ("after delete:"); Dump (Root); New_Line;
   Put_Line ("contains 5: " & Contains (Root, 5)'Image
             & " contains 4: " & Contains (Root, 4)'Image);
   Rotate_Left (Root);
   Rotate_Right (Root);
   Put ("after rotations:"); Dump (Root); New_Line;
   Root := Root.Left;
   Put ("left subtree:"); Dump (Root); New_Line;
   Root := null;
   Put_Line ("empty: " & Boolean'Image (Root = null));
end Opt_Corpus_C01_Bst;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: sorted: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: height: 10
--  OUTPUT: balanced height: 4
--  OUTPUT: after balance: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: after delete: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: contains 5: TRUE contains 4: FALSE
--  OUTPUT: after rotations: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: left subtree: 2 3x 2
--  OUTPUT: empty: TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: sorted: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: height: 10
--  OUTPUT: balanced height: 4
--  OUTPUT: after balance: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: after delete: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: contains 5: TRUE contains 4: FALSE
--  OUTPUT: after rotations: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: left subtree: 2 3x 2
--  OUTPUT: empty: TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: sorted: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: height: 10
--  OUTPUT: balanced height: 4
--  OUTPUT: after balance: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: after delete: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: contains 5: TRUE contains 4: FALSE
--  OUTPUT: after rotations: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: left subtree: 2 3x 2
--  OUTPUT: empty: TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: sorted: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: height: 10
--  OUTPUT: balanced height: 4
--  OUTPUT: after balance: 1 2 3x 2 4 5x 2 6 7 8 9 10
--  OUTPUT: after delete: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: contains 5: TRUE contains 4: FALSE
--  OUTPUT: after rotations: 2 3x 2 5x 2 6 7 8 9
--  OUTPUT: left subtree: 2 3x 2
--  OUTPUT: empty: TRUE
