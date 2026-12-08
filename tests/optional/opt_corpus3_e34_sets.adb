--  Review 8 corpus program (tools/review8/c/src/e34_sets.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Integer sets as sorted optional lists: insert, remove, membership,
--  union / intersection / difference / symmetric difference (both as
--  functions building new lists and as in-place procedures), subset test,
--  power-set size check, splitting by a pivot into two out parameters,
--  and in-place reversal and merging.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E34_Sets is

   type Elem is record
      V    : Integer;
      Next : null or Elem;
   end record;
   subtype Set is null or Elem;

   procedure Insert (S : in out Set; V : Integer) is
   begin
      if S = null or else V < S.V then
         S := Elem'(V => V, Next => S);
      elsif V > S.V then
         Insert (S.Next, V);
      end if;
   end Insert;

   procedure Remove (S : in out Set; V : Integer) is
   begin
      if S = null or else V < S.V then
         return;
      elsif V = S.V then
         S := S.Next;
      else
         Remove (S.Next, V);
      end if;
   end Remove;

   function Contains (S : Set; V : Integer) return Boolean is
      Cur : Set := S;
   begin
      while Cur /= null and then Cur.V <= V loop
         if Cur.V = V then
            return True;
         end if;
         Cur := Cur.Next;
      end loop;
      return False;
   end Contains;

   function Union (A, B : Set) return Set is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif A.V < B.V then
         return Elem'(V => A.V, Next => Union (A.Next, B));
      elsif B.V < A.V then
         return Elem'(V => B.V, Next => Union (A, B.Next));
      else
         return Elem'(V => A.V, Next => Union (A.Next, B.Next));
      end if;
   end Union;

   function Intersection (A, B : Set) return Set is
   begin
      if A = null or else B = null then
         return null;
      elsif A.V < B.V then
         return Intersection (A.Next, B);
      elsif B.V < A.V then
         return Intersection (A, B.Next);
      else
         return Elem'(V => A.V, Next => Intersection (A.Next, B.Next));
      end if;
   end Intersection;

   function Difference (A, B : Set) return Set is
      Result : Set;
      Cur    : Set := A;
   begin
      while Cur /= null loop
         if not Contains (B, Cur.V) then
            Insert (Result, Cur.V);
         end if;
         Cur := Cur.Next;
      end loop;
      return Result;
   end Difference;

   function Sym_Diff (A, B : Set) return Set is
     (Union (Difference (A, B), Difference (B, A)));

   procedure Union_In (A : in out Set; B : Set) is
      Cur : Set := B;
   begin
      while Cur /= null loop
         Insert (A, Cur.V);
         Cur := Cur.Next;
      end loop;
   end Union_In;

   procedure Intersect_In (A : in out Set; B : Set) is
   begin
      if A = null then
         return;
      elsif not Contains (B, A.V) then
         A := A.Next;
         Intersect_In (A, B);
      else
         Intersect_In (A.Next, B);
      end if;
   end Intersect_In;

   function Subset (A, B : Set) return Boolean is
     (A = null or else (Contains (B, A.V) and then Subset (A.Next, B)));

   function Card (S : Set) return Natural is
     (if S = null then 0 else 1 + Card (S.Next));

   procedure Split (S : Set; Pivot : Integer; Lo, Hi : out Set) is
      Cur : Set := S;
   begin
      Lo := null;
      Hi := null;
      while Cur /= null loop
         if Cur.V < Pivot then
            Insert (Lo, Cur.V);
         else
            Insert (Hi, Cur.V);
         end if;
         Cur := Cur.Next;
      end loop;
   end Split;

   procedure Reverse_In_Place (S : in out Set) is
      Result : Set;
      Rest   : Set;
   begin
      while S /= null loop
         Rest := S.Next;
         S.Next := Result;
         Result := S;
         S := Rest;
      end loop;
      S := Result;
   end Reverse_In_Place;

   function Image (S : Set) return String is
     (if S = null then ""
      elsif S.Next = null then S.V'Image
      else S.V'Image & "," & Image (S.Next));

   procedure Show (Name : String; S : Set) is
   begin
      Put_Line (Name & " = {" & Image (S) & " } #" & Card (S)'Image);
   end Show;

   function Range_Set (Lo, Hi, Step : Integer) return Set is
      R : Set;
      I : Integer := Lo;
   begin
      while I <= Hi loop
         Insert (R, I);
         I := I + Step;
      end loop;
      return R;
   end Range_Set;

   A : Set := Range_Set (1, 20, 2);
   B : Set := Range_Set (0, 21, 3);
   C, D, Lo, Hi : Set;
begin
   Show ("A", A);
   Show ("B", B);
   Show ("A+B", Union (A, B));
   Show ("A*B", Intersection (A, B));
   Show ("A-B", Difference (A, B));
   Show ("A^B", Sym_Diff (A, B));
   Put_Line ("A*B <= A: " & Subset (Intersection (A, B), A)'Image &
             "  A <= B: " & Subset (A, B)'Image);

   C := A;
   Union_In (C, B);
   Put_Line ("union in place = union: " & Boolean'Image (C = Union (A, B)));
   D := A;
   Intersect_In (D, B);
   Show ("D", D);

   Split (Union (A, B), 10, Lo, Hi);
   Show ("lo", Lo);
   Show ("hi", Hi);
   Put_Line ("lo+hi = A+B: " & Boolean'Image (Union (Lo, Hi) = Union (A, B)));

   Remove (A, 1);
   Remove (A, 19);
   Remove (A, 10);
   Remove (A, 7);
   Show ("A'", A);
   Reverse_In_Place (A);
   Show ("rev A'", A);
   Reverse_In_Place (A);
   Show ("A'", A);

   --  repeated self-updates
   for I in 1 .. 5 loop
      A := Union (A, Range_Set (I * 4, I * 4 + 1, 1));
      B := Intersection (B, Range_Set (0, 30 - I * 4, 1));
   end loop;
   Show ("A final", A);
   Show ("B final", B);
   A := Difference (A, A);
   Show ("empty", A);
end Opt_Corpus3_E34_Sets;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: A = { 1, 3, 5, 7, 9, 11, 13, 15, 17, 19 } # 10
--  OUTPUT: B = { 0, 3, 6, 9, 12, 15, 18, 21 } # 8
--  OUTPUT: A+B = { 0, 1, 3, 5, 6, 7, 9, 11, 12, 13, 15, 17, 18, 19, 21 } # 15
--  OUTPUT: A*B = { 3, 9, 15 } # 3
--  OUTPUT: A-B = { 1, 5, 7, 11, 13, 17, 19 } # 7
--  OUTPUT: A^B = { 0, 1, 5, 6, 7, 11, 12, 13, 17, 18, 19, 21 } # 12
--  OUTPUT: A*B <= A: TRUE  A <= B: FALSE
--  OUTPUT: union in place = union: TRUE
--  OUTPUT: D = { 3, 9, 15 } # 3
--  OUTPUT: lo = { 0, 1, 3, 5, 6, 7, 9 } # 7
--  OUTPUT: hi = { 11, 12, 13, 15, 17, 18, 19, 21 } # 8
--  OUTPUT: lo+hi = A+B: TRUE
--  OUTPUT: A' = { 3, 5, 9, 11, 13, 15, 17 } # 7
--  OUTPUT: rev A' = { 17, 15, 13, 11, 9, 5, 3 } # 7
--  OUTPUT: A' = { 3, 5, 9, 11, 13, 15, 17 } # 7
--  OUTPUT: A final = { 3, 4, 5, 8, 9, 11, 12, 13, 15, 16, 17, 20, 21 } # 13
--  OUTPUT: B final = { 0, 3, 6, 9 } # 4
--  OUTPUT: empty = { } # 0

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: A = { 1, 3, 5, 7, 9, 11, 13, 15, 17, 19 } # 10
--  OUTPUT: B = { 0, 3, 6, 9, 12, 15, 18, 21 } # 8
--  OUTPUT: A+B = { 0, 1, 3, 5, 6, 7, 9, 11, 12, 13, 15, 17, 18, 19, 21 } # 15
--  OUTPUT: A*B = { 3, 9, 15 } # 3
--  OUTPUT: A-B = { 1, 5, 7, 11, 13, 17, 19 } # 7
--  OUTPUT: A^B = { 0, 1, 5, 6, 7, 11, 12, 13, 17, 18, 19, 21 } # 12
--  OUTPUT: A*B <= A: TRUE  A <= B: FALSE
--  OUTPUT: union in place = union: TRUE
--  OUTPUT: D = { 3, 9, 15 } # 3
--  OUTPUT: lo = { 0, 1, 3, 5, 6, 7, 9 } # 7
--  OUTPUT: hi = { 11, 12, 13, 15, 17, 18, 19, 21 } # 8
--  OUTPUT: lo+hi = A+B: TRUE
--  OUTPUT: A' = { 3, 5, 9, 11, 13, 15, 17 } # 7
--  OUTPUT: rev A' = { 17, 15, 13, 11, 9, 5, 3 } # 7
--  OUTPUT: A' = { 3, 5, 9, 11, 13, 15, 17 } # 7
--  OUTPUT: A final = { 3, 4, 5, 8, 9, 11, 12, 13, 15, 16, 17, 20, 21 } # 13
--  OUTPUT: B final = { 0, 3, 6, 9 } # 4
--  OUTPUT: empty = { } # 0
