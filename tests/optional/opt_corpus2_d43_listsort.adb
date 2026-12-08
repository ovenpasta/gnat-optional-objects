--  Corpus 2 (tools/review7/c/src/d43_listsort.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Sorting optional linked lists: merge sort (split into halves through
--  out parameters, merge through an in out accumulator), quicksort with
--  three partitions concatenated, insertion sort in place, stable sort
--  check on records with keys and sequence numbers, dedup of a sorted
--  list in place and reversal by moving cells.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D43_Listsort is

   type Cell is record
      Key  : Integer;
      Seq  : Natural;
      Next : null or Cell;
   end record;
   subtype List is null or Cell;

   function Length (L : List) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));

   procedure Split (L : List; A, B : out List) is
      Cur  : List := L;
      Turn : Boolean := True;
   begin
      A := null;
      B := null;
      while Cur /= null loop
         if Turn then
            A := Cell'(Cur.Key, Cur.Seq, A);
         else
            B := Cell'(Cur.Key, Cur.Seq, B);
         end if;
         Turn := not Turn;
         Cur := Cur.Next;
      end loop;
   end Split;

   function Merge (A, B : List) return List is
     (if A = null then B
      elsif B = null then A
      elsif A.Key < B.Key or else (A.Key = B.Key and then A.Seq <= B.Seq)
      then Cell'(A.Key, A.Seq, Merge (A.Next, B))
      else Cell'(B.Key, B.Seq, Merge (A, B.Next)));

   procedure Merge_Sort (L : in out List) is
      A, B : List;
   begin
      if L = null or else L.Next = null then
         return;
      end if;
      Split (L, A, B);
      Merge_Sort (A);
      Merge_Sort (B);
      L := Merge (A, B);
   end Merge_Sort;

   procedure Append (L : in out List; Tail : List) is
   begin
      if L = null then
         L := Tail;
      else
         Append (L.Next, Tail);
      end if;
   end Append;

   function Quick_Sort (L : List) return List is
      Less, Equal, Greater : List;
      Cur   : List;
      Pivot : Integer;
   begin
      if L = null or else L.Next = null then
         return L;
      end if;
      Pivot := L.Key;
      Cur := L;
      while Cur /= null loop
         if Cur.Key < Pivot then
            Less := Cell'(Cur.Key, Cur.Seq, Less);
         elsif Cur.Key = Pivot then
            Append (Equal, Cell'(Cur.Key, Cur.Seq, null));
         else
            Greater := Cell'(Cur.Key, Cur.Seq, Greater);
         end if;
         Cur := Cur.Next;
      end loop;
      Less := Quick_Sort (Less);
      Greater := Quick_Sort (Greater);
      Append (Equal, Greater);
      Append (Less, Equal);
      return Less;
   end Quick_Sort;

   procedure Insert_Sorted (L : in out List; C : Cell) is
   begin
      if L = null or else C.Key < L.Key then
         L := Cell'(C.Key, C.Seq, L);
      else
         Insert_Sorted (L.Next, C);
      end if;
   end Insert_Sorted;

   procedure Insertion_Sort (L : in out List) is
      Result : List;
   begin
      while L /= null loop
         Insert_Sorted (Result, Cell'(L.Key, L.Seq, null));
         L := L.Next;
      end loop;
      L := Result;
   end Insertion_Sort;

   function Sorted (L : List; Stable : Boolean := False) return Boolean is
     (L = null or else L.Next = null
      or else ((L.Key < L.Next.Key
                or else (L.Key = L.Next.Key
                         and then (not Stable or else L.Seq < L.Next.Seq)))
               and then Sorted (L.Next, Stable)));

   procedure Dedup (L : in out List) is
   begin
      if L /= null and then L.Next /= null then
         if L.Key = L.Next.Key then
            L.Next := L.Next.Next;
            Dedup (L);
         else
            Dedup (L.Next);
         end if;
      end if;
   end Dedup;

   procedure Reverse_In_Place (L : in out List) is
      Done : List;
      Head : List;
   begin
      while L /= null loop
         Head := L;
         L := L.Next;
         Head.Next := Done;
         Done := Head;
      end loop;
      L := Done;
   end Reverse_In_Place;

   function Checksum (L : List) return Long_Integer is
      S   : Long_Integer := 0;
      Cur : List := L;
      I   : Long_Integer := 1;
   begin
      while Cur /= null loop
         S := S + I * Long_Integer (Cur.Key);
         I := I + 1;
         Cur := Cur.Next;
      end loop;
      return S;
   end Checksum;

   function Make (N, Modulus : Positive) return List is
      R : List;
      X : Natural := 1;
   begin
      for I in reverse 1 .. N loop
         X := (X * 75 + 74) mod 65537;
         R := Cell'(X mod Modulus, I, R);
      end loop;
      return R;
   end Make;

   Orig, A, B, C : List;
begin
   Orig := Make (400, 50);
   A := Orig;
   Merge_Sort (A);
   B := Quick_Sort (Orig);
   C := Orig;
   Insertion_Sort (C);
   Put_Line ("lengths" & Length (A)'Image & Length (B)'Image & Length (C)'Image
             & " original unchanged" & Length (Orig)'Image
             & " orig sorted " & Sorted (Orig)'Image);
   Put_Line ("merge sorted " & Sorted (A)'Image & " stable " & Sorted (A, True)'Image);
   Put_Line ("quick sorted " & Sorted (B)'Image & " insertion sorted " & Sorted (C)'Image
             & " insertion stable " & Sorted (C, True)'Image);
   Put_Line ("checksums" & Checksum (A)'Image & Checksum (B)'Image & Checksum (C)'Image);

   Dedup (A);
   Put_Line ("distinct keys" & Length (A)'Image);
   Reverse_In_Place (A);
   Put_Line ("reversed head" & A.Key'Image & " descending "
             & Boolean'Image (not Sorted (A) and then A.Key >= A.Next.Key));
   Reverse_In_Place (A);
   Put_Line ("re-reversed sorted " & Sorted (A, True)'Image);

   --  Sort a sub-list in place (the tail after the 10th cell)
   C := Orig;
   declare
      procedure Sort_Tail (L : in out List; Skip : Natural) is
      begin
         if Skip = 0 then
            Merge_Sort (L);
         else
            Sort_Tail (L.Next, Skip - 1);
         end if;
      end Sort_Tail;
   begin
      Sort_Tail (C, 10);
      Put_Line ("tail sorted " & Sorted (C.Next.Next.Next.Next.Next.Next.Next.Next.Next.Next)'Image
                & " whole sorted " & Sorted (C)'Image & " length" & Length (C)'Image);
   end;

   --  Splice: move the second half of B to the front of A
   declare
      Cur : List := B;
      Mid : constant Natural := Length (B) / 2;
   begin
      for I in 1 .. Mid - 1 loop
         Cur := Cur.Next;
      end loop;
      Append (Cur.Next, A);
      A := Cur.Next;
      Put_Line ("spliced length" & Length (A)'Image);
   end;
   Orig := null;
end Opt_Corpus2_D43_Listsort;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: lengths 400 400 400 original unchanged 400 orig sorted FALSE
--  OUTPUT: merge sorted TRUE stable TRUE
--  OUTPUT: quick sorted TRUE insertion sorted TRUE insertion stable TRUE
--  OUTPUT: checksums 2683437 2683437 2683437
--  OUTPUT: distinct keys 50
--  OUTPUT: reversed head 49 descending TRUE
--  OUTPUT: re-reversed sorted TRUE
--  OUTPUT: tail sorted TRUE whole sorted FALSE length 400
--  OUTPUT: spliced length 250

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: lengths 400 400 400 original unchanged 400 orig sorted FALSE
--  OUTPUT: merge sorted TRUE stable TRUE
--  OUTPUT: quick sorted TRUE insertion sorted TRUE insertion stable TRUE
--  OUTPUT: checksums 2683437 2683437 2683437
--  OUTPUT: distinct keys 50
--  OUTPUT: reversed head 49 descending TRUE
--  OUTPUT: re-reversed sorted TRUE
--  OUTPUT: tail sorted TRUE whole sorted FALSE length 400
--  OUTPUT: spliced length 250

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: lengths 400 400 400 original unchanged 400 orig sorted FALSE
--  OUTPUT: merge sorted TRUE stable TRUE
--  OUTPUT: quick sorted TRUE insertion sorted TRUE insertion stable TRUE
--  OUTPUT: checksums 2683437 2683437 2683437
--  OUTPUT: distinct keys 50
--  OUTPUT: reversed head 49 descending TRUE
--  OUTPUT: re-reversed sorted TRUE
--  OUTPUT: tail sorted TRUE whole sorted FALSE length 400
--  OUTPUT: spliced length 250

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: lengths 400 400 400 original unchanged 400 orig sorted FALSE
--  OUTPUT: merge sorted TRUE stable TRUE
--  OUTPUT: quick sorted TRUE insertion sorted TRUE insertion stable TRUE
--  OUTPUT: checksums 2683437 2683437 2683437
--  OUTPUT: distinct keys 50
--  OUTPUT: reversed head 49 descending TRUE
--  OUTPUT: re-reversed sorted TRUE
--  OUTPUT: tail sorted TRUE whole sorted FALSE length 400
--  OUTPUT: spliced length 250
