--  Corpus 2 (tools/review7/c/src/d03_treap.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Implicit and keyed treap with deterministic priorities: split and merge
--  as procedures with in out / out tree parameters, insertion through
--  split + merge, order statistics (k-th smallest) using subtree sizes,
--  range deletion by splitting out a middle part, union of two treaps.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D03_Treap is

   type Node is record
      Key   : Integer;
      Prio  : Natural;
      Size  : Positive := 1;
      Left  : null or Node;
      Right : null or Node;
   end record;

   subtype Treap is null or Node;

   Seed : Natural := 12345;
   function Rand return Natural is
   begin
      Seed := (Seed * 75 + 74) mod 65537;
      return Seed;
   end Rand;

   function Sz (T : Treap) return Natural is (if T = null then 0 else T.Size);

   procedure Update (T : in out Treap) is
   begin
      if T /= null then
         T.Size := 1 + Sz (T.Left) + Sz (T.Right);
      end if;
   end Update;

   --  L gets keys < K, R gets keys >= K; T is consumed
   procedure Split (T : in out Treap; K : Integer; L, R : out Treap) is
   begin
      if T = null then
         L := null;
         R := null;
      elsif T.Key < K then
         declare
            Rest_L : Treap;
         begin
            Split (T.Right, K, Rest_L, R);
            T.Right := Rest_L;
            Update (T);
            L := T;
         end;
         T := null;
      else
         declare
            Rest_R : Treap;
         begin
            Split (T.Left, K, L, Rest_R);
            T.Left := Rest_R;
            Update (T);
            R := T;
         end;
         T := null;
      end if;
   end Split;

   function Merge (L, R : Treap) return Treap is
   begin
      if L = null then
         return R;
      elsif R = null then
         return L;
      elsif L.Prio > R.Prio then
         declare
            Res : Treap := L;
         begin
            Res.Right := Merge (L.Right, R);
            Update (Res);
            return Res;
         end;
      else
         declare
            Res : Treap := R;
         begin
            Res.Left := Merge (L, R.Left);
            Update (Res);
            return Res;
         end;
      end if;
   end Merge;

   function Contains (T : Treap; K : Integer) return Boolean is
     (T /= null
      and then (T.Key = K
                or else Contains ((if K < T.Key then T.Left else T.Right), K)));

   procedure Insert (T : in out Treap; K : Integer) is
      L, R : Treap;
   begin
      if Contains (T, K) then
         return;
      end if;
      Split (T, K, L, R);
      T := Merge (Merge (L, Node'(Key => K, Prio => Rand, others => <>)), R);
   end Insert;

   procedure Remove_Range (T : in out Treap; Lo, Hi : Integer) is
      L, M, R, Rest : Treap;
   begin
      Split (T, Lo, L, Rest);
      Split (Rest, Hi + 1, M, R);
      Put_Line ("  removed" & Sz (M)'Image & " keys in" & Lo'Image & " .."
                & Hi'Image);
      T := Merge (L, R);
   end Remove_Range;

   function Kth (T : Treap; K : Positive) return Integer is
      Ls : constant Natural := Sz (T.Left);
   begin
      if K <= Ls then
         return Kth (T.Left, K);
      elsif K = Ls + 1 then
         return T.Key;
      else
         return Kth (T.Right, K - Ls - 1);
      end if;
   end Kth;

   function Heap_Ok (T : Treap) return Boolean is
     (T = null
      or else ((T.Left = null or else T.Left.Prio <= T.Prio)
               and then (T.Right = null or else T.Right.Prio <= T.Prio)
               and then T.Size = 1 + Sz (T.Left) + Sz (T.Right)
               and then Heap_Ok (T.Left) and then Heap_Ok (T.Right)));

   procedure Union (Into : in out Treap; From : Treap) is
   begin
      if From /= null then
         Insert (Into, From.Key);
         Union (Into, From.Left);
         Union (Into, From.Right);
      end if;
   end Union;

   procedure Show (Name : String; T : Treap) is
      procedure Walk (X : Treap; Count : in out Natural) is
      begin
         if X /= null and then Count < 12 then
            Walk (X.Left, Count);
            if Count < 12 then
               Put (X.Key'Image);
               Count := Count + 1;
            end if;
            Walk (X.Right, Count);
         end if;
      end Walk;
      C : Natural := 0;
   begin
      Put (Name & " (" & Sz (T)'Image & " ):");
      Walk (T, C);
      New_Line;
   end Show;

   A, B : Treap;
begin
   for I in 1 .. 400 loop
      Insert (A, (I * 7919) mod 1009);
   end loop;
   Show ("A", A);
   Put_Line ("heap ok " & Heap_Ok (A)'Image);
   Put_Line ("10th" & Kth (A, 10)'Image & " 200th" & Kth (A, 200)'Image
             & " last" & Kth (A, Sz (A))'Image);
   for I in 1 .. 100 loop
      Insert (B, I * 3);
   end loop;
   Show ("B", B);
   Remove_Range (A, 100, 499);
   Show ("A'", A);
   Put_Line ("heap ok " & Heap_Ok (A)'Image & " has 50 " & Contains (A, 50)'Image
             & " has 300 " & Contains (A, 300)'Image);
   Union (A, B);
   Show ("A u B", A);
   Put_Line ("heap ok " & Heap_Ok (A)'Image & " median"
             & Kth (A, (Sz (A) + 1) / 2)'Image);
   declare
      L, R : Treap;
   begin
      Split (A, 500, L, R);
      Show ("low", L);
      Show ("high", R);
      Put_Line ("A emptied " & Boolean'Image (A = null));
      A := Merge (R, null);
      B := Merge (L, null);
   end;
   B := Merge (B, A);
   Show ("B final", B);
   Put_Line ("heap ok " & Heap_Ok (B)'Image);
end Opt_Corpus2_D03_Treap;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: A ( 400 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE
--  OUTPUT: 10th 25 200th 506 last 1006
--  OUTPUT: B ( 100 ): 3 6 9 12 15 18 21 24 27 30 33 36
--  OUTPUT:   removed 158 keys in 100 .. 499
--  OUTPUT: A' ( 242 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE has 50 TRUE has 300 FALSE
--  OUTPUT: A u B ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE median 596
--  OUTPUT: low ( 126 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: high ( 204 ): 501 502 505 506 509 510 513 514 517 518 522 526
--  OUTPUT: A emptied TRUE
--  OUTPUT: B final ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: A ( 400 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE
--  OUTPUT: 10th 25 200th 506 last 1006
--  OUTPUT: B ( 100 ): 3 6 9 12 15 18 21 24 27 30 33 36
--  OUTPUT:   removed 158 keys in 100 .. 499
--  OUTPUT: A' ( 242 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE has 50 TRUE has 300 FALSE
--  OUTPUT: A u B ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE median 596
--  OUTPUT: low ( 126 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: high ( 204 ): 501 502 505 506 509 510 513 514 517 518 522 526
--  OUTPUT: A emptied TRUE
--  OUTPUT: B final ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: A ( 400 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE
--  OUTPUT: 10th 25 200th 506 last 1006
--  OUTPUT: B ( 100 ): 3 6 9 12 15 18 21 24 27 30 33 36
--  OUTPUT:   removed 158 keys in 100 .. 499
--  OUTPUT: A' ( 242 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE has 50 TRUE has 300 FALSE
--  OUTPUT: A u B ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE median 596
--  OUTPUT: low ( 126 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: high ( 204 ): 501 502 505 506 509 510 513 514 517 518 522 526
--  OUTPUT: A emptied TRUE
--  OUTPUT: B final ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: A ( 400 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE
--  OUTPUT: 10th 25 200th 506 last 1006
--  OUTPUT: B ( 100 ): 3 6 9 12 15 18 21 24 27 30 33 36
--  OUTPUT:   removed 158 keys in 100 .. 499
--  OUTPUT: A' ( 242 ): 1 5 9 13 14 17 18 21 22 25 26 29
--  OUTPUT: heap ok TRUE has 50 TRUE has 300 FALSE
--  OUTPUT: A u B ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE median 596
--  OUTPUT: low ( 126 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: high ( 204 ): 501 502 505 506 509 510 513 514 517 518 522 526
--  OUTPUT: A emptied TRUE
--  OUTPUT: B final ( 330 ): 1 3 5 6 9 12 13 14 15 17 18 21
--  OUTPUT: heap ok TRUE
