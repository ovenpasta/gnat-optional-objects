--  Review 8 corpus program (tools/review8/c/src/e22_listsort.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Sorting optional linked lists: insertion sort, merge sort (split /
--  merge on in out lists), quicksort by partitioning into three lists,
--  in-place reversal, swap of adjacent nodes via temporaries, bubble
--  sort by swapping payloads, dedup, and a stable sort by key.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E22_Listsort is

   type Node is record
      Key  : Integer;
      Tag  : Character := '-';
      Next : null or Node;
   end record;

   subtype List is null or Node;

   type Int_Array is array (Positive range <>) of Integer;

   function From (A : Int_Array) return List is
      R : List;
   begin
      for I in reverse A'Range loop
         R := Node'(Key => A (I), Tag => Character'Val (Character'Pos ('a') + (I - 1) mod 26), Next => R);
      end loop;
      return R;
   end From;

   function Length (L : List) return Natural is
      N   : Natural := 0;
      Cur : List := L;
   begin
      while Cur /= null loop
         N := N + 1;
         Cur := Cur.Next;
      end loop;
      return N;
   end Length;

   procedure Print (Title : String; L : List; Tags : Boolean := False) is
      Cur : List := L;
   begin
      Put (Title & ":");
      while Cur /= null loop
         Put (Cur.Key'Image);
         if Tags then
            Put (Cur.Tag);
         end if;
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Print;

   function Is_Sorted (L : List) return Boolean is
     (L = null or else L.Next = null
      or else (L.Key <= L.Next.Key and then Is_Sorted (L.Next)));

   --  insertion sort: insert each node into a sorted result

   procedure Insert_Sorted (L : in out List; N : Node) is
   begin
      if L = null or else N.Key < L.Key then
         declare
            Tmp : Node := N;
         begin
            Tmp.Next := L;
            L := Tmp;
         end;
      else
         Insert_Sorted (L.Next, N);
      end if;
   end Insert_Sorted;

   procedure Insertion_Sort (L : in out List) is
      Result : List;
      Cur    : List := L;
   begin
      while Cur /= null loop
         declare
            One : constant Node := (Key => Cur.Key, Tag => Cur.Tag, Next => null);
         begin
            Insert_Sorted (Result, One);
         end;
         Cur := Cur.Next;
      end loop;
      L := Result;
   end Insertion_Sort;

   --  merge sort

   procedure Split (L : in out List; Second : out List) is
      Half : constant Natural := Length (L) / 2;
      procedure Cut (P : in out List; K : Natural) is
      begin
         if K = 1 then
            Second := P.Next;
            P.Next := null;
         else
            Cut (P.Next, K - 1);
         end if;
      end Cut;
   begin
      Second := null;
      if Half > 0 then
         Cut (L, Half);
      end if;
   end Split;

   function Merge (A, B : List) return List is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif A.Key <= B.Key then
         return Node'(Key => A.Key, Tag => A.Tag, Next => Merge (A.Next, B));
      else
         return Node'(Key => B.Key, Tag => B.Tag, Next => Merge (A, B.Next));
      end if;
   end Merge;

   procedure Merge_Sort (L : in out List) is
      R : List;
   begin
      if L = null or else L.Next = null then
         return;
      end if;
      Split (L, R);
      Merge_Sort (L);
      Merge_Sort (R);
      L := Merge (L, R);
   end Merge_Sort;

   --  quicksort with three-way partition

   procedure Push (L : in out List; K : Integer; T : Character) is
   begin
      L := Node'(Key => K, Tag => T, Next => L);
   end Push;

   procedure Append (L : in out List; Tail : List) is
   begin
      if L = null then
         L := Tail;
      else
         Append (L.Next, Tail);
      end if;
   end Append;

   procedure Quick_Sort (L : in out List) is
      Less, Equal, More : List;
      Pivot : Integer;
      Cur   : List;
   begin
      if L = null or else L.Next = null then
         return;
      end if;
      Pivot := L.Key;
      Cur := L;
      while Cur /= null loop
         if Cur.Key < Pivot then
            Push (Less, Cur.Key, Cur.Tag);
         elsif Cur.Key = Pivot then
            Push (Equal, Cur.Key, Cur.Tag);
         else
            Push (More, Cur.Key, Cur.Tag);
         end if;
         Cur := Cur.Next;
      end loop;
      Quick_Sort (Less);
      Quick_Sort (More);
      Append (Equal, More);
      Append (Less, Equal);
      L := Less;
   end Quick_Sort;

   --  reverse in place (by relinking)

   procedure Reverse_List (L : in out List) is
      Done : List;
      Tmp  : List;
   begin
      while L /= null loop
         Tmp := L.Next;
         L.Next := Done;
         Done := L;
         L := Tmp;
      end loop;
      L := Done;
   end Reverse_List;

   --  bubble sort by swapping payloads in neighbouring nodes

   procedure Swap_Payload (A, B : in out Node) is
      K : constant Integer := A.Key;
      T : constant Character := A.Tag;
   begin
      A.Key := B.Key;
      A.Tag := B.Tag;
      B.Key := K;
      B.Tag := T;
   end Swap_Payload;

   procedure Bubble_Sort (L : in out List) is
      Swapped : Boolean := True;
      procedure Pass (P : in out List) is
      begin
         if P /= null and then P.Next /= null then
            if P.Key > P.Next.Key then
               --  Swap_Payload (P, P.Next) is rejected in both modes
               --  (overlapping actuals rule): swap through temporaries
               declare
                  Tmp_K : constant Integer := P.Key;
                  Tmp_T : constant Character := P.Tag;
               begin
                  P.Key := P.Next.Key;
                  P.Tag := P.Next.Tag;
                  P.Next.Key := Tmp_K;
                  P.Next.Tag := Tmp_T;
               end;
               Swapped := True;
            end if;
            Pass (P.Next);
         end if;
      end Pass;
   begin
      while Swapped loop
         Swapped := False;
         Pass (L);
      end loop;
   end Bubble_Sort;

   --  swap adjacent pairs by relinking: 1 2 3 4 5 -> 2 1 4 3 5

   procedure Swap_Pairs (L : in out List) is
      First, Second : List;
   begin
      if L = null or else L.Next = null then
         return;
      end if;
      First := L;
      Second := First.Next;
      First.Next := Second.Next;
      Swap_Pairs (First.Next);
      Second.Next := First;
      L := Second;
   end Swap_Pairs;

   procedure Dedup (L : in out List) is
   begin
      if L = null or else L.Next = null then
         return;
      end if;
      if L.Key = L.Next.Key then
         L.Next := L.Next.Next;
         Dedup (L);
      else
         Dedup (L.Next);
      end if;
   end Dedup;

   Data : constant Int_Array :=
     (31, 4, 15, 9, 26, 5, 35, 8, 9, 7, 9, 3, 2, 38, 4, 6, 26, 4, 33, 8);

   A, B, C, D, E : List;
begin
   A := From (Data);
   Print ("orig", A);
   Put_Line ("length" & Length (A)'Image & " sorted " & Is_Sorted (A)'Image);

   B := A;
   Insertion_Sort (B);
   Print ("insertion", B);

   C := A;
   Merge_Sort (C);
   Print ("merge", C, Tags => True);

   D := A;
   Quick_Sort (D);
   Print ("quick", D);

   E := A;
   Bubble_Sort (E);
   Print ("bubble", E);
   Put_Line ("all equal: " & Boolean'Image (B = C and then C = D and then D = E));
   Put_Line ("same keys B,C: " & Boolean'Image (Is_Sorted (B) and Is_Sorted (C)));

   Reverse_List (E);
   Print ("reversed", E);
   Swap_Pairs (E);
   Print ("pairs", E);

   Dedup (C);
   Print ("dedup", C);
   Put_Line ("lengths" & Length (A)'Image & Length (C)'Image);

   declare
      Tmp : List := B;
   begin
      B := D;
      D := Tmp;
      Tmp := null;
      Swap_Payload (B, D);
      Print ("B swapped", B);
      Print ("D swapped", D);
   end;
   Print ("orig again", A);

   --  an array of lists: sort each in a for-of loop, then concatenate
   --  neighbours (an element passed in out together with the next one)
   declare
      Buckets : array (1 .. 4) of List;
   begin
      for I in Data'Range loop
         Push (Buckets (Data (I) mod 4 + 1), Data (I), 'b');
      end loop;
      for L of Buckets loop
         Merge_Sort (L);
      end loop;
      for I in Buckets'Range loop
         Print ("bucket" & I'Image, Buckets (I));
      end loop;
      for I in reverse Buckets'First .. Buckets'Last - 1 loop
         Append (Buckets (I), Buckets (I + 1));
         Buckets (I + 1) := null;
      end loop;
      Print ("concatenated", Buckets (1));
      Quick_Sort (Buckets (1));
      Put_Line ("sorted again " & Is_Sorted (Buckets (1))'Image
                & " length" & Length (Buckets (1))'Image);
   end;
end Opt_Corpus3_E22_Listsort;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: orig: 31 4 15 9 26 5 35 8 9 7 9 3 2 38 4 6 26 4 33 8
--  OUTPUT: length 20 sorted FALSE
--  OUTPUT: insertion: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: merge: 2m 3l 4b 4o 4r 5f 6p 7j 8h 8t 9d 9i 9k 15c 26e 26q 31a 33s 35g 38n
--  OUTPUT: quick: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: bubble: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: all equal: FALSE
--  OUTPUT: same keys B,C: TRUE
--  OUTPUT: reversed: 38 35 33 31 26 26 15 9 9 9 8 8 7 6 5 4 4 4 3 2
--  OUTPUT: pairs: 35 38 31 33 26 26 9 15 9 9 8 8 6 7 4 5 4 4 2 3
--  OUTPUT: dedup: 2 3 4 5 6 7 8 9 15 26 31 33 35 38
--  OUTPUT: lengths 20 14
--  OUTPUT: B swapped: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: D swapped: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: orig again: 31 4 15 9 26 5 35 8 9 7 9 3 2 38 4 6 26 4 33 8
--  OUTPUT: bucket 1: 4 4 4 8 8
--  OUTPUT: bucket 2: 5 9 9 9 33
--  OUTPUT: bucket 3: 2 6 26 26 38
--  OUTPUT: bucket 4: 3 7 15 31 35
--  OUTPUT: concatenated: 4 4 4 8 8 5 9 9 9 33 2 6 26 26 38 3 7 15 31 35
--  OUTPUT: sorted again TRUE length 20

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: orig: 31 4 15 9 26 5 35 8 9 7 9 3 2 38 4 6 26 4 33 8
--  OUTPUT: length 20 sorted FALSE
--  OUTPUT: insertion: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: merge: 2m 3l 4b 4o 4r 5f 6p 7j 8h 8t 9d 9i 9k 15c 26e 26q 31a 33s 35g 38n
--  OUTPUT: quick: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: bubble: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: all equal: FALSE
--  OUTPUT: same keys B,C: TRUE
--  OUTPUT: reversed: 38 35 33 31 26 26 15 9 9 9 8 8 7 6 5 4 4 4 3 2
--  OUTPUT: pairs: 35 38 31 33 26 26 9 15 9 9 8 8 6 7 4 5 4 4 2 3
--  OUTPUT: dedup: 2 3 4 5 6 7 8 9 15 26 31 33 35 38
--  OUTPUT: lengths 20 14
--  OUTPUT: B swapped: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: D swapped: 2 3 4 4 4 5 6 7 8 8 9 9 9 15 26 26 31 33 35 38
--  OUTPUT: orig again: 31 4 15 9 26 5 35 8 9 7 9 3 2 38 4 6 26 4 33 8
--  OUTPUT: bucket 1: 4 4 4 8 8
--  OUTPUT: bucket 2: 5 9 9 9 33
--  OUTPUT: bucket 3: 2 6 26 26 38
--  OUTPUT: bucket 4: 3 7 15 31 35
--  OUTPUT: concatenated: 4 4 4 8 8 5 9 9 9 33 2 6 26 26 38 3 7 15 31 35
--  OUTPUT: sorted again TRUE length 20
