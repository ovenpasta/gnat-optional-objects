--  Corpus 2 (tools/review7/c/src/d06_heaps.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Mergeable heaps: a leftist heap with merge as a recursive function and
--  child swapping through a temporary, a skew heap whose merge works on in
--  out parameters (swap of the children inside the node), heap sort with
--  both, k-way merge of sorted runs held in an array of optional heaps.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D06_Heaps is

   --  Leftist heap ---------------------------------------------------------

   type LNode is record
      Key   : Integer;
      Rank  : Positive := 1;
      Left  : null or LNode;
      Right : null or LNode;
   end record;
   subtype Leftist is null or LNode;

   function Rank (H : Leftist) return Natural is (if H = null then 0 else H.Rank);

   function Merge (A, B : Leftist) return Leftist is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif B.Key < A.Key then
         return Merge (B, A);
      end if;
      declare
         R : Leftist := A;
         T : Leftist;
      begin
         R.Right := Merge (A.Right, B);
         if Rank (R.Left) < Rank (R.Right) then
            T := R.Left;
            R.Left := R.Right;
            R.Right := T;
         end if;
         R.Rank := Rank (R.Right) + 1;
         return R;
      end;
   end Merge;

   procedure Push (H : in out Leftist; K : Integer) is
   begin
      H := Merge (H, LNode'(Key => K, others => <>));
   end Push;

   function Pop (H : in out Leftist) return Integer is
      K : constant Integer := H.Key;
   begin
      H := Merge (H.Left, H.Right);
      return K;
   end Pop;

   function Leftist_Ok (H : Leftist) return Boolean is
     (H = null
      or else (Rank (H.Left) >= Rank (H.Right)
               and then H.Rank = Rank (H.Right) + 1
               and then (H.Left = null or else H.Left.Key >= H.Key)
               and then (H.Right = null or else H.Right.Key >= H.Key)
               and then Leftist_Ok (H.Left) and then Leftist_Ok (H.Right)));

   --  Skew heap ------------------------------------------------------------

   type SNode is record
      Key   : Integer;
      Tag   : Character;
      Left  : null or SNode;
      Right : null or SNode;
   end record;
   subtype Skew is null or SNode;

   procedure Swap (A, B : in out Skew) is
      T : constant Skew := A;
   begin
      A := B;
      B := T;
   end Swap;

   --  merges B into A; B is left null
   procedure Meld (A, B : in out Skew) is
   begin
      if B = null then
         return;
      elsif A = null then
         Swap (A, B);
         return;
      elsif B.Key < A.Key then
         Swap (A, B);
      end if;
      Meld (A.Right, B);
      Swap (A.Left, A.Right);
   end Meld;

   procedure Push (H : in out Skew; K : Integer; Tag : Character) is
      N : Skew := SNode'(K, Tag, null, null);
   begin
      Meld (H, N);
   end Push;

   procedure Pop (H : in out Skew; K : out Integer; Tag : out Character) is
      L : Skew := H.Left;
      R : Skew := H.Right;
   begin
      K := H.Key;
      Tag := H.Tag;
      Meld (L, R);
      H := L;
   end Pop;

   function Size (H : Skew) return Natural is
     (if H = null then 0 else 1 + Size (H.Left) + Size (H.Right));

   type Int_Array is array (Positive range <>) of Integer;

   Data : constant Int_Array :=
     (53, 12, 99, 4, 71, 23, 23, 88, 1, 67, 45, 30, 12, 9, 100, 0, -3, 77);

   H1    : Leftist;
   H2    : Skew;
   Prev  : Integer;
   Sorted : Boolean := True;
   K     : Integer;
   T     : Character;

   type Heap_Array is array (1 .. 4) of Leftist;
   Runs  : Heap_Array;
   All_H : Leftist;
begin
   for D of Data loop
      Push (H1, D);
   end loop;
   Put_Line ("leftist ok " & Leftist_Ok (H1)'Image & " rank" & Rank (H1)'Image);
   Put ("leftist sorted:");
   Prev := Integer'First;
   while H1 /= null loop
      K := Pop (H1);
      Put (K'Image);
      Sorted := Sorted and then K >= Prev;
      Prev := K;
   end loop;
   New_Line;
   Put_Line ("sorted " & Sorted'Image);

   for I in Data'Range loop
      Push (H2, Data (I), Character'Val (Character'Pos ('a') + I - 1));
   end loop;
   Put_Line ("skew size" & Size (H2)'Image);
   Put ("skew pops:");
   for I in 1 .. 8 loop
      Pop (H2, K, T);
      Put (K'Image & T);
   end loop;
   New_Line;
   Put_Line ("skew size" & Size (H2)'Image);

   --  k-way merge of runs
   for I in 1 .. 40 loop
      Push (Runs ((I mod 4) + 1), (I * 13) mod 41);
   end loop;
   for R of Runs loop
      Put_Line ("run ok " & Leftist_Ok (R)'Image & " min" & R.Key'Image);
   end loop;
   for I in Runs'Range loop
      All_H := Merge (All_H, Runs (I));
      Runs (I) := null;
   end loop;
   Put ("merged:");
   for I in 1 .. 10 loop
      Put (Pop (All_H)'Image);
   end loop;
   New_Line;
   Put_Line ("ok " & Leftist_Ok (All_H)'Image
             & " runs cleared " & Boolean'Image (for all R of Runs => R = null));

   --  merge two copies and drain
   declare
      Twice : Leftist := Merge (All_H, All_H);
      N     : Natural := 0;
   begin
      while Twice /= null loop
         K := Pop (Twice);
         N := N + 1;
      end loop;
      Put_Line ("twice drained" & N'Image & " last" & K'Image);
   end;
   while H2 /= null loop
      Pop (H2, K, T);
   end loop;
   Put_Line ("skew last" & K'Image & T);
end Opt_Corpus2_D06_Heaps;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: leftist ok TRUE rank 2
--  OUTPUT: leftist sorted:-3 0 1 4 9 12 12 23 23 30 45 53 67 71 77 88 99 100
--  OUTPUT: sorted TRUE
--  OUTPUT: skew size 18
--  OUTPUT: skew pops:-3q 0p 1i 4d 9n 12b 12m 23f
--  OUTPUT: skew size 10
--  OUTPUT: run ok TRUE min 3
--  OUTPUT: run ok TRUE min 5
--  OUTPUT: run ok TRUE min 2
--  OUTPUT: run ok TRUE min 1
--  OUTPUT: merged: 1 2 3 4 5 6 7 8 9 10
--  OUTPUT: ok TRUE runs cleared TRUE
--  OUTPUT: twice drained 60 last 40
--  OUTPUT: skew last 100o

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: leftist ok TRUE rank 2
--  OUTPUT: leftist sorted:-3 0 1 4 9 12 12 23 23 30 45 53 67 71 77 88 99 100
--  OUTPUT: sorted TRUE
--  OUTPUT: skew size 18
--  OUTPUT: skew pops:-3q 0p 1i 4d 9n 12b 12m 23f
--  OUTPUT: skew size 10
--  OUTPUT: run ok TRUE min 3
--  OUTPUT: run ok TRUE min 5
--  OUTPUT: run ok TRUE min 2
--  OUTPUT: run ok TRUE min 1
--  OUTPUT: merged: 1 2 3 4 5 6 7 8 9 10
--  OUTPUT: ok TRUE runs cleared TRUE
--  OUTPUT: twice drained 60 last 40
--  OUTPUT: skew last 100o

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: leftist ok TRUE rank 2
--  OUTPUT: leftist sorted:-3 0 1 4 9 12 12 23 23 30 45 53 67 71 77 88 99 100
--  OUTPUT: sorted TRUE
--  OUTPUT: skew size 18
--  OUTPUT: skew pops:-3q 0p 1i 4d 9n 12b 12m 23f
--  OUTPUT: skew size 10
--  OUTPUT: run ok TRUE min 3
--  OUTPUT: run ok TRUE min 5
--  OUTPUT: run ok TRUE min 2
--  OUTPUT: run ok TRUE min 1
--  OUTPUT: merged: 1 2 3 4 5 6 7 8 9 10
--  OUTPUT: ok TRUE runs cleared TRUE
--  OUTPUT: twice drained 60 last 40
--  OUTPUT: skew last 100o

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: leftist ok TRUE rank 2
--  OUTPUT: leftist sorted:-3 0 1 4 9 12 12 23 23 30 45 53 67 71 77 88 99 100
--  OUTPUT: sorted TRUE
--  OUTPUT: skew size 18
--  OUTPUT: skew pops:-3q 0p 1i 4d 9n 12b 12m 23f
--  OUTPUT: skew size 10
--  OUTPUT: run ok TRUE min 3
--  OUTPUT: run ok TRUE min 5
--  OUTPUT: run ok TRUE min 2
--  OUTPUT: run ok TRUE min 1
--  OUTPUT: merged: 1 2 3 4 5 6 7 8 9 10
--  OUTPUT: ok TRUE runs cleared TRUE
--  OUTPUT: twice drained 60 last 40
--  OUTPUT: skew last 100o
