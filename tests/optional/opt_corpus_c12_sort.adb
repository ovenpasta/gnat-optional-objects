--  Non-interference corpus (review6/corpus/src/c12_sort.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Sorting arrays of optionals and of records containing optionals with a
--  user comparison: Ada.Containers.Generic_Array_Sort,
--  Generic_Constrained_Array_Sort, a hand-written insertion sort with a
--  Swap (A, B : in out null or T) procedure, and a merge sort of a list.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Generic_Array_Sort;
with Ada.Containers.Generic_Constrained_Array_Sort;

procedure Opt_Corpus_C12_Sort is

   type Name (L : Natural) is record
      S : String (1 .. L);
   end record;

   type Person is record
      Age  : Natural;
      Nick : null or Name;
   end record;

   subtype Opt_Person is null or Person;

   type People is array (Positive range <>) of Opt_Person;
   subtype Six is Positive range 1 .. 6;
   type Fixed_People is array (Six) of Opt_Person;

   function Before (A, B : Opt_Person) return Boolean is
     (if A = null then False
      elsif B = null then True
      elsif A.Age /= B.Age then A.Age < B.Age
      elsif A.Nick = null then B.Nick /= null
      elsif B.Nick = null then False
      else A.Nick.S < B.Nick.S);

   procedure Sort is new Ada.Containers.Generic_Array_Sort
     (Index_Type => Positive, Element_Type => Opt_Person,
      Array_Type => People, "<" => Before);

   procedure Sort_Fixed is new Ada.Containers.Generic_Constrained_Array_Sort
     (Index_Type => Six, Element_Type => Opt_Person,
      Array_Type => Fixed_People, "<" => Before);

   procedure Swap (A, B : in out Opt_Person) is
      T : constant Opt_Person := A;
   begin
      A := B;
      B := T;
   end Swap;

   procedure Insertion_Sort (A : in out People) is
   begin
      for I in A'First + 1 .. A'Last loop
         for J in reverse A'First + 1 .. I loop
            exit when not Before (A (J), A (J - 1));
            Swap (A (J), A (J - 1));
         end loop;
      end loop;
   end Insertion_Sort;

   function P (Age : Natural; N : String) return Opt_Person is
     (Person'(Age, (if N = "" then null else Name'(N'Length, N))));

   procedure Show (Title : String; A : People) is
   begin
      Put (Title & ":");
      for E of A loop
         if E = null then
            Put (" null");
         elsif E.Nick = null then
            Put (E.Age'Image & "/-");
         else
            Put (E.Age'Image & "/" & E.Nick.S);
         end if;
      end loop;
      New_Line;
   end Show;

   --  records with an optional key used for sorting
   type Rec is record
      Key : null or Name;
      Pos : Positive;
   end record;
   type Recs is array (Positive range <>) of Rec;
   function Key_Less (A, B : Rec) return Boolean is
     (A.Key.S < B.Key.S or else (A.Key.S = B.Key.S and then A.Pos < B.Pos));
   procedure Sort_Recs is new Ada.Containers.Generic_Array_Sort
     (Positive, Rec, Recs, Key_Less);

   type Cell is record
      V    : Integer;
      Next : null or Cell;
   end record;
   subtype List is null or Cell;
   type Integer_Array is array (Positive range <>) of Integer;

   procedure Split (L : List; A, B : out List) is
      Cur : List := L;
      Odd : Boolean := True;
   begin
      A := null;
      B := null;
      while Cur /= null loop
         if Odd then
            A := Cell'(Cur.V, A);
         else
            B := Cell'(Cur.V, B);
         end if;
         Odd := not Odd;
         Cur := Cur.Next;
      end loop;
   end Split;

   function Merge_Sort (L : List) return List is
      A, B : List;
      function Merge (X, Y : List) return List is
        (if X = null then Y elsif Y = null then X
         elsif X.V <= Y.V then Cell'(X.V, Merge (X.Next, Y))
         else Cell'(Y.V, Merge (X, Y.Next)));
   begin
      if L = null or else L.Next = null then
         return L;
      end if;
      Split (L, A, B);
      return Merge (Merge_Sort (A), Merge_Sort (B));
   end Merge_Sort;

   Ps : People := (P (30, "bob"), null, P (25, "eve"), P (30, "al"),
                   P (25, ""), null, P (40, "zed"));
   Fx : Fixed_People := (P (3, "c"), P (1, "a"), null, P (2, "b"),
                         P (1, ""), P (2, "a"));
   Rs : Recs := ((Name'(2, "pq"), 1), (Name'(2, "ab"), 2),
                 (Name'(2, "pq"), 3), (Name'(1, "z"), 4));
   L  : List;
begin
   Show ("input", Ps);
   declare
      Copy : People := Ps;
   begin
      Sort (Copy);
      Show ("library", Copy);
      Insertion_Sort (Ps);
      Show ("insertion", Ps);
      Put_Line ("same: " & Boolean'Image
        (for all I in Ps'Range =>
           (Ps (I) = null) = (Copy (I) = null)
           and then (Ps (I) = null or else Ps (I).Age = Copy (I).Age)));
   end;
   Swap (Ps (1), Ps (Ps'Last));
   Swap (Ps (2), Ps (2));
   Show ("swapped", Ps);
   Sort_Fixed (Fx);
   Show ("fixed", People (Fx));
   Sort_Recs (Rs);
   for R of Rs loop
      Put (" " & R.Key.S & R.Pos'Image);
   end loop;
   New_Line;
   for V of Integer_Array'(5, 1, 4, 1, 5, 9, 2, 6, 5, 3) loop
      L := Cell'(V, L);
   end loop;
   L := Merge_Sort (L);
   while L /= null loop
      Put (L.V'Image);
      L := L.Next;
   end loop;
   New_Line;
end Opt_Corpus_C12_Sort;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: input: 30/bob null 25/eve 30/al 25/- null 40/zed
--  OUTPUT: library: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: insertion: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: same: TRUE
--  OUTPUT: swapped: null 25/eve 30/al 30/bob 40/zed null 25/-
--  OUTPUT: fixed: 1/- 1/a 2/a 2/b 3/c null
--  OUTPUT:  ab 2 pq 1 pq 3 z 4
--  OUTPUT:  1 1 2 3 4 5 5 5 6 9

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: input: 30/bob null 25/eve 30/al 25/- null 40/zed
--  OUTPUT: library: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: insertion: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: same: TRUE
--  OUTPUT: swapped: null 25/eve 30/al 30/bob 40/zed null 25/-
--  OUTPUT: fixed: 1/- 1/a 2/a 2/b 3/c null
--  OUTPUT:  ab 2 pq 1 pq 3 z 4
--  OUTPUT:  1 1 2 3 4 5 5 5 6 9

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: input: 30/bob null 25/eve 30/al 25/- null 40/zed
--  OUTPUT: library: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: insertion: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: same: TRUE
--  OUTPUT: swapped: null 25/eve 30/al 30/bob 40/zed null 25/-
--  OUTPUT: fixed: 1/- 1/a 2/a 2/b 3/c null
--  OUTPUT:  ab 2 pq 1 pq 3 z 4
--  OUTPUT:  1 1 2 3 4 5 5 5 6 9

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: input: 30/bob null 25/eve 30/al 25/- null 40/zed
--  OUTPUT: library: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: insertion: 25/- 25/eve 30/al 30/bob 40/zed null null
--  OUTPUT: same: TRUE
--  OUTPUT: swapped: null 25/eve 30/al 30/bob 40/zed null 25/-
--  OUTPUT: fixed: 1/- 1/a 2/a 2/b 3/c null
--  OUTPUT:  ab 2 pq 1 pq 3 z 4
--  OUTPUT:  1 1 2 3 4 5 5 5 6 9
