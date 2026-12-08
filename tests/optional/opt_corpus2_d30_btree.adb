--  Corpus 2 (tools/review7/c/src/d30_btree.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  SWITCHES: -gnatwJ
--  2-3 tree (B-tree of order 3) with an array of optional children:
--  insertion with node splitting (the split result is returned through an
--  out parameter record), search, ordered traversal, min/max, height
--  invariant (all leaves at the same depth) and a copy compared after the
--  original is modified.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D30_Btree is

   Max_Keys : constant := 2;

   type Node;
   type Key_Array is array (1 .. Max_Keys) of Integer;
   type Kids is array (1 .. Max_Keys + 1) of null or Node;

   type Node is record
      N    : Natural := 0;
      Keys : Key_Array := (others => 0);
      Sub  : Kids;
   end record;

   subtype Tree is null or Node;

   function Is_Leaf (T : Node) return Boolean is (T.Sub (1) = null);

   type Split_Result is record
      Happened : Boolean := False;
      Median   : Integer := 0;
      Right    : Tree;
   end record;

   procedure Insert_Into (T : in out Node; K : Integer; S : out Split_Result) is
      All_Keys : array (1 .. Max_Keys + 1) of Integer;
      All_Sub  : array (1 .. Max_Keys + 2) of Tree;
      Pos      : Positive := T.N + 1;
      Child    : Split_Result;
   begin
      S.Happened := False;
      for I in 1 .. T.N loop
         if K = T.Keys (I) then
            return;
         elsif K < T.Keys (I) then
            Pos := I;
            exit;
         end if;
      end loop;
      if not Is_Leaf (T) then
         Insert_Into (T.Sub (Pos), K, Child);
         if not Child.Happened then
            return;
         end if;
      end if;
      --  Merge the new key (and child) at position Pos
      for I in 1 .. T.N + 1 loop
         All_Keys (I) := (if I < Pos then T.Keys (I)
                          elsif I = Pos then (if Is_Leaf (T) then K else Child.Median)
                          else T.Keys (I - 1));
      end loop;
      for I in 1 .. T.N + 2 loop
         if I <= Pos then
            All_Sub (I) := T.Sub (I);
         elsif I = Pos + 1 then
            All_Sub (I) := Child.Right;
         else
            All_Sub (I) := T.Sub (I - 1);
         end if;
      end loop;
      if T.N < Max_Keys then
         T.N := T.N + 1;
         T.Keys (1 .. T.N) := Key_Array (All_Keys (1 .. T.N));
         for I in 1 .. T.N + 1 loop
            T.Sub (I) := All_Sub (I);
         end loop;
      else
         --  split 3 keys: left keeps 1, median goes up, right gets 1
         S.Happened := True;
         S.Median := All_Keys (2);
         S.Right := Node'(N => 1, Keys => (All_Keys (3), 0),
                          Sub => (All_Sub (3), All_Sub (4), null));
         T.N := 1;
         T.Keys := (All_Keys (1), 0);
         T.Sub := (All_Sub (1), All_Sub (2), null);
      end if;
   end Insert_Into;

   procedure Insert (T : in out Tree; K : Integer) is
      S : Split_Result;
   begin
      if T = null then
         T := Node'(N => 1, Keys => (K, 0), Sub => (others => null));
         return;
      end if;
      Insert_Into (T, K, S);
      if S.Happened then
         T := Node'(N => 1, Keys => (S.Median, 0),
                    Sub => (T, S.Right, null));
      end if;
   end Insert;

   function Contains (T : Tree; K : Integer) return Boolean is
   begin
      if T = null then
         return False;
      end if;
      for I in 1 .. T.N loop
         if K = T.Keys (I) then
            return True;
         elsif K < T.Keys (I) then
            return Contains (T.Sub (I), K);
         end if;
      end loop;
      return Contains (T.Sub (T.N + 1), K);
   end Contains;

   function Count (T : Tree) return Natural is
      C : Natural := 0;
   begin
      if T = null then
         return 0;
      end if;
      C := T.N;
      for S of T.Sub loop
         C := C + Count (S);
      end loop;
      return C;
   end Count;

   function Leaf_Depth (T : Tree) return Integer is
      D : Integer;
   begin
      if T = null then
         return 0;
      end if;
      D := Leaf_Depth (T.Sub (1));
      for I in 2 .. T.N + 1 loop
         if Leaf_Depth (T.Sub (I)) /= D then
            return -1000;
         end if;
      end loop;
      return D + 1;
   end Leaf_Depth;

   Last_Seen : Integer;
   Ordered   : Boolean;

   procedure Walk (T : Tree) is
   begin
      if T = null then
         return;
      end if;
      for I in 1 .. T.N loop
         Walk (T.Sub (I));
         if T.Keys (I) <= Last_Seen then
            Ordered := False;
         end if;
         Last_Seen := T.Keys (I);
      end loop;
      Walk (T.Sub (T.N + 1));
   end Walk;

   function Min (T : Node) return Integer is
     (if Is_Leaf (T) then T.Keys (1) else Min (T.Sub (1)));
   function Max (T : Node) return Integer is
     (if Is_Leaf (T) then T.Keys (T.N) else Max (T.Sub (T.N + 1)));

   procedure Report (Name : String; T : Tree) is
   begin
      Last_Seen := Integer'First;
      Ordered := True;
      Walk (T);
      Put_Line (Name & ": count" & Count (T)'Image & " depth"
                & Leaf_Depth (T)'Image & " ordered " & Ordered'Image
                & (if T /= null then " min" & Min (T)'Image & " max" & Max (T)'Image
                   else " empty"));
   end Report;

   Root, Saved : Tree;
   Missing     : Natural := 0;
begin
   Report ("empty", Root);
   for I in 1 .. 100 loop
      Insert (Root, (I * 37) mod 101);
   end loop;
   Report ("first", Root);
   Saved := Root;
   for I in 1 .. 400 loop
      Insert (Root, 1000 + (I * 7919) mod 500);
   end loop;
   Report ("grown", Root);
   Report ("saved", Saved);
   for K in 0 .. 100 loop
      if not Contains (Root, K) then
         Missing := Missing + 1;
      end if;
   end loop;
   Put_Line ("missing small keys:" & Missing'Image
             & " has 1250: " & Contains (Root, 1250)'Image
             & " has 1600: " & Contains (Root, 1600)'Image);
   --  Graft the saved tree's leftmost subtree under a fresh root
   if Saved.Sub (1) /= null then
      Root := Node'(N => 1, Keys => (Max (Saved.Sub (1)) + 1, 0),
                    Sub => (Saved.Sub (1), null, null));
      Root.Sub (2) := Node'(N => 1, Keys => (Root.Keys (1) + 1, 0),
                            Sub => (others => null));
      Report ("grafted", Root);
   end if;
   Saved := null;
   Root := null;
   Report ("cleared", Root);
end Opt_Corpus2_D30_Btree;


--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: empty: count 0 depth 0 ordered TRUE empty
--  OUTPUT: first: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: grown: count 500 depth 8 ordered TRUE min 1 max 1499
--  OUTPUT: saved: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: missing small keys: 1 has 1250: TRUE has 1600: FALSE
--  OUTPUT: grafted: count 38 depth-1000 ordered TRUE min 1 max 38
--  OUTPUT: cleared: count 0 depth 0 ordered TRUE empty

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: empty: count 0 depth 0 ordered TRUE empty
--  OUTPUT: first: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: grown: count 500 depth 8 ordered TRUE min 1 max 1499
--  OUTPUT: saved: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: missing small keys: 1 has 1250: TRUE has 1600: FALSE
--  OUTPUT: grafted: count 38 depth-1000 ordered TRUE min 1 max 38
--  OUTPUT: cleared: count 0 depth 0 ordered TRUE empty

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: empty: count 0 depth 0 ordered TRUE empty
--  OUTPUT: first: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: grown: count 500 depth 8 ordered TRUE min 1 max 1499
--  OUTPUT: saved: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: missing small keys: 1 has 1250: TRUE has 1600: FALSE
--  OUTPUT: grafted: count 38 depth-1000 ordered TRUE min 1 max 38
--  OUTPUT: cleared: count 0 depth 0 ordered TRUE empty

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: empty: count 0 depth 0 ordered TRUE empty
--  OUTPUT: first: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: grown: count 500 depth 8 ordered TRUE min 1 max 1499
--  OUTPUT: saved: count 100 depth 5 ordered TRUE min 1 max 100
--  OUTPUT: missing small keys: 1 has 1250: TRUE has 1600: FALSE
--  OUTPUT: grafted: count 38 depth-1000 ordered TRUE min 1 max 38
--  OUTPUT: cleared: count 0 depth 0 ordered TRUE empty
