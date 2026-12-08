--  Corpus 2 (tools/review7/c/src/d08_persistent.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  "Persistent" list library in functional style: every operation returns
--  a new list and leaves its argument untouched (copy semantics of
--  optionals). Map / filter / fold via access-to-function, append, take,
--  drop, zip, sorted insert, list of versions kept in an array, and checks
--  that the old versions are unaffected by later edits.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D08_Persistent is

   type Cell is record
      Head : Integer;
      Tail : null or Cell;
   end record;
   subtype List is null or Cell;

   function Cons (H : Integer; T : List) return List is (Cell'(H, T));

   function Length (L : List) return Natural is
     (if L = null then 0 else 1 + Length (L.Tail));

   function Image (L : List) return String is
     (if L = null then "]"
      else L.Head'Image & (if L.Tail = null then "" else ",") & Image (L.Tail));

   function Show (L : List) return String is ("[" & Image (L));

   function Append (A, B : List) return List is
     (if A = null then B else Cons (A.Head, Append (A.Tail, B)));

   function Rev (L : List; Acc : List := null) return List is
     (if L = null then Acc else Rev (L.Tail, Cons (L.Head, Acc)));

   function Map (L : List; F : not null access function (X : Integer) return Integer)
     return List is
     (if L = null then null else Cons (F (L.Head), Map (L.Tail, F)));

   function Filter (L : List; P : not null access function (X : Integer) return Boolean)
     return List is
     (if L = null then null
      elsif P (L.Head) then Cons (L.Head, Filter (L.Tail, P))
      else Filter (L.Tail, P));

   function Fold (L : List; Init : Integer;
                  F : not null access function (A, X : Integer) return Integer)
     return Integer is
     (if L = null then Init else Fold (L.Tail, F (Init, L.Head), F));

   function Take (L : List; N : Natural) return List is
     (if N = 0 or else L = null then null else Cons (L.Head, Take (L.Tail, N - 1)));

   function Drop (L : List; N : Natural) return List is
     (if N = 0 or else L = null then L else Drop (L.Tail, N - 1));

   function Insert_Sorted (L : List; X : Integer) return List is
     (if L = null or else X <= L.Head then Cons (X, L)
      else Cons (L.Head, Insert_Sorted (L.Tail, X)));

   function Sort (L : List) return List is
     (if L = null then null else Insert_Sorted (Sort (L.Tail), L.Head));

   function Nth (L : List; N : Positive) return Integer is
     (if N = 1 then L.Head else Nth (L.Tail, N - 1));

   function Set_Nth (L : List; N : Positive; X : Integer) return List is
     (if N = 1 then (L with delta Head => X)
      else (L with delta Tail => Set_Nth (L.Tail, N - 1, X)));

   function Zip_Sum (A, B : List) return List is
     (if A = null or else B = null then null
      else Cons (A.Head + B.Head, Zip_Sum (A.Tail, B.Tail)));

   function Equal (A, B : List) return Boolean is
     (if A = null or else B = null then A = null and then B = null
      else A.Head = B.Head and then Equal (A.Tail, B.Tail));

   function Square (X : Integer) return Integer is (X * X);
   function Is_Odd (X : Integer) return Boolean is (X mod 2 = 1);
   function Plus (A, X : Integer) return Integer is (A + X);
   function Max (A, X : Integer) return Integer is (Integer'Max (A, X));

   function Range_List (Lo, Hi : Integer) return List is
     (if Lo > Hi then null else Cons (Lo, Range_List (Lo + 1, Hi)));

   type Version_Array is array (1 .. 6) of List;
   V : Version_Array;
   L : List;
begin
   V (1) := Range_List (1, 10);
   V (2) := Map (V (1), Square'Access);
   V (3) := Filter (V (2), Is_Odd'Access);
   V (4) := Append (V (3), Rev (V (1)));
   V (5) := Sort (V (4));
   V (6) := Set_Nth (V (5), 3, -1);
   for I in V'Range loop
      Put_Line ("v" & I'Image & " =" & Show (V (I)) & " len" & Length (V (I))'Image);
   end loop;
   Put_Line ("sum v2" & Fold (V (2), 0, Plus'Access)'Image
             & " max v4" & Fold (V (4), Integer'First, Max'Access)'Image);
   Put_Line ("take 3 of v5 =" & Show (Take (V (5), 3))
             & " drop 12 of v5 =" & Show (Drop (V (5), 12)));
   Put_Line ("zip v1 v2 =" & Show (Zip_Sum (V (1), V (2))));
   Put_Line ("nth 4 of v6" & Nth (V (6), 4)'Image & " of v5" & Nth (V (5), 3)'Image);

   --  edit in place a working copy; versions must be unchanged
   L := V (1);
   declare
      procedure Bump_All (X : in out List) is
      begin
         if X /= null then
            X.Head := X.Head + 100;
            Bump_All (X.Tail);
         end if;
      end Bump_All;
   begin
      Bump_All (L);
   end;
   Put_Line ("edited =" & Show (L));
   Put_Line ("v1 unchanged " & Equal (V (1), Range_List (1, 10))'Image);
   L := Drop (L, 8);
   V (1) := Append (V (1), L);
   Put_Line ("v1 =" & Show (V (1)));
   V (2) := V (1).Tail.Tail;
   V (1) := V (1).Tail;
   Put_Line ("v1 =" & Show (V (1)) & " v2 =" & Show (V (2)));
   V := (others => null);
   Put_Line ("cleared " & Boolean'Image (for all X of V => X = null));
end Opt_Corpus2_D08_Persistent;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: v 1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10] len 10
--  OUTPUT: v 2 =[ 1, 4, 9, 16, 25, 36, 49, 64, 81, 100] len 10
--  OUTPUT: v 3 =[ 1, 9, 25, 49, 81] len 5
--  OUTPUT: v 4 =[ 1, 9, 25, 49, 81, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1] len 15
--  OUTPUT: v 5 =[ 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: v 6 =[ 1, 1,-1, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: sum v2 385 max v4 81
--  OUTPUT: take 3 of v5 =[ 1, 1, 2] drop 12 of v5 =[ 25, 49, 81]
--  OUTPUT: zip v1 v2 =[ 2, 6, 12, 20, 30, 42, 56, 72, 90, 110]
--  OUTPUT: nth 4 of v6 3 of v5 2
--  OUTPUT: edited =[ 101, 102, 103, 104, 105, 106, 107, 108, 109, 110]
--  OUTPUT: v1 unchanged TRUE
--  OUTPUT: v1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: v1 =[ 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110] v2 =[ 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: cleared TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: v 1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10] len 10
--  OUTPUT: v 2 =[ 1, 4, 9, 16, 25, 36, 49, 64, 81, 100] len 10
--  OUTPUT: v 3 =[ 1, 9, 25, 49, 81] len 5
--  OUTPUT: v 4 =[ 1, 9, 25, 49, 81, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1] len 15
--  OUTPUT: v 5 =[ 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: v 6 =[ 1, 1,-1, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: sum v2 385 max v4 81
--  OUTPUT: take 3 of v5 =[ 1, 1, 2] drop 12 of v5 =[ 25, 49, 81]
--  OUTPUT: zip v1 v2 =[ 2, 6, 12, 20, 30, 42, 56, 72, 90, 110]
--  OUTPUT: nth 4 of v6 3 of v5 2
--  OUTPUT: edited =[ 101, 102, 103, 104, 105, 106, 107, 108, 109, 110]
--  OUTPUT: v1 unchanged TRUE
--  OUTPUT: v1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: v1 =[ 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110] v2 =[ 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: cleared TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: v 1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10] len 10
--  OUTPUT: v 2 =[ 1, 4, 9, 16, 25, 36, 49, 64, 81, 100] len 10
--  OUTPUT: v 3 =[ 1, 9, 25, 49, 81] len 5
--  OUTPUT: v 4 =[ 1, 9, 25, 49, 81, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1] len 15
--  OUTPUT: v 5 =[ 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: v 6 =[ 1, 1,-1, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: sum v2 385 max v4 81
--  OUTPUT: take 3 of v5 =[ 1, 1, 2] drop 12 of v5 =[ 25, 49, 81]
--  OUTPUT: zip v1 v2 =[ 2, 6, 12, 20, 30, 42, 56, 72, 90, 110]
--  OUTPUT: nth 4 of v6 3 of v5 2
--  OUTPUT: edited =[ 101, 102, 103, 104, 105, 106, 107, 108, 109, 110]
--  OUTPUT: v1 unchanged TRUE
--  OUTPUT: v1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: v1 =[ 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110] v2 =[ 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: cleared TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: v 1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10] len 10
--  OUTPUT: v 2 =[ 1, 4, 9, 16, 25, 36, 49, 64, 81, 100] len 10
--  OUTPUT: v 3 =[ 1, 9, 25, 49, 81] len 5
--  OUTPUT: v 4 =[ 1, 9, 25, 49, 81, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1] len 15
--  OUTPUT: v 5 =[ 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: v 6 =[ 1, 1,-1, 3, 4, 5, 6, 7, 8, 9, 9, 10, 25, 49, 81] len 15
--  OUTPUT: sum v2 385 max v4 81
--  OUTPUT: take 3 of v5 =[ 1, 1, 2] drop 12 of v5 =[ 25, 49, 81]
--  OUTPUT: zip v1 v2 =[ 2, 6, 12, 20, 30, 42, 56, 72, 90, 110]
--  OUTPUT: nth 4 of v6 3 of v5 2
--  OUTPUT: edited =[ 101, 102, 103, 104, 105, 106, 107, 108, 109, 110]
--  OUTPUT: v1 unchanged TRUE
--  OUTPUT: v1 =[ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: v1 =[ 2, 3, 4, 5, 6, 7, 8, 9, 10, 109, 110] v2 =[ 3, 4, 5, 6, 7, 8, 9, 10, 109, 110]
--  OUTPUT: cleared TRUE
