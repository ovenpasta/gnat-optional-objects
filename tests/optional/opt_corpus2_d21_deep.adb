--  Corpus 2 (tools/review7/c/src/d21_deep.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Deep recursion over long optional chains and degenerate trees: build a
--  list of 3000 nodes recursively and iteratively, copy it, compare copies
--  with "=", reverse it iteratively, recursive length/sum, a degenerate
--  (linked-list shaped) tree of depth 2000, recursive mirror, release of
--  everything by assigning null (finalization of long chains).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D21_Deep is

   type Link is record
      V    : Integer;
      Next : null or Link;
   end record;
   subtype List is null or Link;

   type Bin is record
      K           : Integer;
      Left, Right : null or Bin;
   end record;
   subtype Tree is null or Bin;

   N : constant := 3000;

   function Build (From, To : Integer) return List is
     (if From > To then null else Link'(From, Build (From + 1, To)));

   function Length (L : List) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));

   function Sum (L : List) return Long_Integer is
     (if L = null then 0 else Long_Integer (L.V) + Sum (L.Next));

   procedure Push_Back (L : in out List; V : Integer) is
   begin
      if L = null then
         L := Link'(V, null);
      else
         Push_Back (L.Next, V);
      end if;
   end Push_Back;

   function Reversed (L : List) return List is
      R   : List;
      Cur : List := L;
   begin
      while Cur /= null loop
         R := Link'(Cur.V, R);
         Cur := Cur.Next;
      end loop;
      return R;
   end Reversed;

   function Nth (L : List; I : Positive) return Integer is
     (if I = 1 then L.V else Nth (L.Next, I - 1));

   procedure Map_Square (L : in out List) is
   begin
      if L /= null then
         L.V := (L.V mod 1000) * (L.V mod 1000);
         Map_Square (L.Next);
      end if;
   end Map_Square;

   procedure Drop_Every_Other (L : in out List) is
   begin
      if L /= null and then L.Next /= null then
         L.Next := L.Next.Next;
         Drop_Every_Other (L.Next);
      end if;
   end Drop_Every_Other;

   procedure Insert (T : in out Tree; K : Integer) is
   begin
      if T = null then
         T := Bin'(K, null, null);
      elsif K < T.K then
         Insert (T.Left, K);
      else
         Insert (T.Right, K);
      end if;
   end Insert;

   function Height (T : Tree) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Height (T.Left), Height (T.Right)));

   function Mirror (T : Tree) return Tree is
     (if T = null then null else Bin'(T.K, Mirror (T.Right), Mirror (T.Left)));

   function Leftmost (T : Tree) return Integer is
     (if T.Left = null then T.K else Leftmost (T.Left));

   function Count (T : Tree) return Natural is
     (if T = null then 0 else 1 + Count (T.Left) + Count (T.Right));

   A, B, C : List;
   T, M    : Tree;
begin
   A := Build (1, N);
   Put_Line ("built length" & Length (A)'Image & " sum" & Sum (A)'Image);
   for I in 1 .. 500 loop
      Push_Back (B, I);
   end loop;
   Put_Line ("push_back length" & Length (B)'Image & " 250th" & Nth (B, 250)'Image);

   C := A;
   Put_Line ("copy equal " & Boolean'Image (C = A));
   C.Next.Next.V := -1;
   Put_Line ("after edit equal " & Boolean'Image (C = A)
             & " A3" & Nth (A, 3)'Image & " C3" & Nth (C, 3)'Image);

   C := Reversed (A);
   Put_Line ("reversed first" & C.V'Image & " last" & Nth (C, N)'Image
             & " sum" & Sum (C)'Image);
   Put_Line ("double reverse equal " & Boolean'Image (Reversed (C) = A));

   Map_Square (C);
   Put_Line ("squared sum" & Sum (C)'Image);
   Drop_Every_Other (C);
   Put_Line ("dropped length" & Length (C)'Image & " sum" & Sum (C)'Image);

   for I in 1 .. 2000 loop
      Insert (T, I);              --  degenerate: a right spine
   end loop;
   Put_Line ("spine height" & Height (T)'Image & " count" & Count (T)'Image);
   M := Mirror (T);
   Put_Line ("mirror height" & Height (M)'Image & " leftmost" & Leftmost (M)'Image
             & " mirror2 = T " & Boolean'Image (Mirror (M) = T));

   --  chop the spine in the middle and graft it onto the mirror's end
   declare
      Cur : Tree := T;
   begin
      for I in 1 .. 1000 loop
         Cur := Cur.Right;
      end loop;
      T := Cur;
   end;
   Put_Line ("chopped height" & Height (T)'Image & " root" & T.K'Image);

   A := null;
   B := null;
   C := null;
   T := null;
   M := null;
   Put_Line ("released all");
end Opt_Corpus2_D21_Deep;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: built length 3000 sum 4501500
--  OUTPUT: push_back length 500 250th 250
--  OUTPUT: copy equal TRUE
--  OUTPUT: after edit equal FALSE A3 3 C3-1
--  OUTPUT: reversed first 3000 last 1 sum 4501500
--  OUTPUT: double reverse equal TRUE
--  OUTPUT: squared sum 998500500
--  OUTPUT: dropped length 1500 sum 498501000
--  OUTPUT: spine height 2000 count 2000
--  OUTPUT: mirror height 2000 leftmost 2000 mirror2 = T TRUE
--  OUTPUT: chopped height 1000 root 1001
--  OUTPUT: released all

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: built length 3000 sum 4501500
--  OUTPUT: push_back length 500 250th 250
--  OUTPUT: copy equal TRUE
--  OUTPUT: after edit equal FALSE A3 3 C3-1
--  OUTPUT: reversed first 3000 last 1 sum 4501500
--  OUTPUT: double reverse equal TRUE
--  OUTPUT: squared sum 998500500
--  OUTPUT: dropped length 1500 sum 498501000
--  OUTPUT: spine height 2000 count 2000
--  OUTPUT: mirror height 2000 leftmost 2000 mirror2 = T TRUE
--  OUTPUT: chopped height 1000 root 1001
--  OUTPUT: released all

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: built length 3000 sum 4501500
--  OUTPUT: push_back length 500 250th 250
--  OUTPUT: copy equal TRUE
--  OUTPUT: after edit equal FALSE A3 3 C3-1
--  OUTPUT: reversed first 3000 last 1 sum 4501500
--  OUTPUT: double reverse equal TRUE
--  OUTPUT: squared sum 998500500
--  OUTPUT: dropped length 1500 sum 498501000
--  OUTPUT: spine height 2000 count 2000
--  OUTPUT: mirror height 2000 leftmost 2000 mirror2 = T TRUE
--  OUTPUT: chopped height 1000 root 1001
--  OUTPUT: released all

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: built length 3000 sum 4501500
--  OUTPUT: push_back length 500 250th 250
--  OUTPUT: copy equal TRUE
--  OUTPUT: after edit equal FALSE A3 3 C3-1
--  OUTPUT: reversed first 3000 last 1 sum 4501500
--  OUTPUT: double reverse equal TRUE
--  OUTPUT: squared sum 998500500
--  OUTPUT: dropped length 1500 sum 498501000
--  OUTPUT: spine height 2000 count 2000
--  OUTPUT: mirror height 2000 leftmost 2000 mirror2 = T TRUE
--  OUTPUT: chopped height 1000 root 1001
--  OUTPUT: released all
