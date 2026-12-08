--  Non-interference corpus (review6/corpus/src/c02_list.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Singly linked lists: append (recursive and iterative via a counter),
--  reverse in place by relinking, delete-in-place through in out
--  parameters, cursor walks, insertion in sorted order, merge.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C02_List is

   type Cell is record
      Value : Integer;
      Next  : null or Cell;
   end record;

   subtype List is null or Cell;
   type Integer_Array is array (Positive range <>) of Integer;

   procedure Push (L : in out List; V : Integer) is
   begin
      L := Cell'(Value => V, Next => L);
   end Push;

   procedure Append (L : in out List; V : Integer) is
   begin
      if L = null then
         L := Cell'(Value => V, Next => null);
      else
         Append (L.Next, V);
      end if;
   end Append;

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

   procedure Print (Title : String; L : List) is
      Cur : List := L;
   begin
      Put (Title & ":");
      while Cur /= null loop
         Put (Cur.Value'Image);
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Print;

   procedure Reverse_In_Place (L : in out List) is
      Result : List;
      Rest   : List;
   begin
      while L /= null loop
         Rest := L.Next;
         L.Next := Result;
         Result := L;
         L := Rest;
      end loop;
      L := Result;
   end Reverse_In_Place;

   procedure Delete_All (L : in out List; V : Integer) is
   begin
      if L = null then
         return;
      end if;
      if L.Value = V then
         L := L.Next;
         Delete_All (L, V);
      else
         Delete_All (L.Next, V);
      end if;
   end Delete_All;

   procedure Insert_Sorted (L : in out List; V : Integer) is
   begin
      if L = null or else V <= L.Value then
         Push (L, V);
      else
         Insert_Sorted (L.Next, V);
      end if;
   end Insert_Sorted;

   function Merge (A, B : List) return List is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif A.Value <= B.Value then
         return Cell'(Value => A.Value, Next => Merge (A.Next, B));
      else
         return Cell'(Value => B.Value, Next => Merge (A, B.Next));
      end if;
   end Merge;

   procedure Double_All (L : in out List) is
   begin
      if L /= null then
         L.Value := L.Value * 2;
         Double_All (L.Next);
      end if;
   end Double_All;

   procedure Drop_Tail_After (L : in out List; N : Natural) is
   begin
      if L = null then
         return;
      elsif N = 0 then
         L.Next := null;
      else
         Drop_Tail_After (L.Next, N - 1);
      end if;
   end Drop_Tail_After;

   L1, L2, M : List;
begin
   for I in 1 .. 6 loop
      Append (L1, I);
   end loop;
   Push (L1, 3);
   Append (L1, 3);
   Print ("l1", L1);
   Delete_All (L1, 3);
   Print ("without 3", L1);
   Reverse_In_Place (L1);
   Print ("reversed", L1);
   for V of Integer_Array'(7, 1, 9, 4, 4, 0) loop
      Insert_Sorted (L2, V);
   end loop;
   Print ("sorted", L2);
   Reverse_In_Place (L1);
   M := Merge (L1, L2);
   Print ("merged", M);
   Double_All (M.Next.Next);
   Print ("doubled from 3rd", M);
   Drop_Tail_After (M, 4);
   Print ("cut", M);
   Put_Line ("lengths:" & Length (L1)'Image & Length (L2)'Image
             & Length (M)'Image);
   M := M.Next.Next;
   Print ("skip2", M);
   L1 := null;
   L2 := L1;
   Print ("l2 cleared", L2);
end Opt_Corpus_C02_List;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: l1: 3 1 2 3 4 5 6 3
--  OUTPUT: without 3: 1 2 4 5 6
--  OUTPUT: reversed: 6 5 4 2 1
--  OUTPUT: sorted: 0 1 4 4 7 9
--  OUTPUT: merged: 0 1 1 2 4 4 4 5 6 7 9
--  OUTPUT: doubled from 3rd: 0 1 2 4 8 8 8 10 12 14 18
--  OUTPUT: cut: 0 1 2 4 8
--  OUTPUT: lengths: 5 6 5
--  OUTPUT: skip2: 2 4 8
--  OUTPUT: l2 cleared:

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: l1: 3 1 2 3 4 5 6 3
--  OUTPUT: without 3: 1 2 4 5 6
--  OUTPUT: reversed: 6 5 4 2 1
--  OUTPUT: sorted: 0 1 4 4 7 9
--  OUTPUT: merged: 0 1 1 2 4 4 4 5 6 7 9
--  OUTPUT: doubled from 3rd: 0 1 2 4 8 8 8 10 12 14 18
--  OUTPUT: cut: 0 1 2 4 8
--  OUTPUT: lengths: 5 6 5
--  OUTPUT: skip2: 2 4 8
--  OUTPUT: l2 cleared:

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: l1: 3 1 2 3 4 5 6 3
--  OUTPUT: without 3: 1 2 4 5 6
--  OUTPUT: reversed: 6 5 4 2 1
--  OUTPUT: sorted: 0 1 4 4 7 9
--  OUTPUT: merged: 0 1 1 2 4 4 4 5 6 7 9
--  OUTPUT: doubled from 3rd: 0 1 2 4 8 8 8 10 12 14 18
--  OUTPUT: cut: 0 1 2 4 8
--  OUTPUT: lengths: 5 6 5
--  OUTPUT: skip2: 2 4 8
--  OUTPUT: l2 cleared:

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: l1: 3 1 2 3 4 5 6 3
--  OUTPUT: without 3: 1 2 4 5 6
--  OUTPUT: reversed: 6 5 4 2 1
--  OUTPUT: sorted: 0 1 4 4 7 9
--  OUTPUT: merged: 0 1 1 2 4 4 4 5 6 7 9
--  OUTPUT: doubled from 3rd: 0 1 2 4 8 8 8 10 12 14 18
--  OUTPUT: cut: 0 1 2 4 8
--  OUTPUT: lengths: 5 6 5
--  OUTPUT: skip2: 2 4 8
--  OUTPUT: l2 cleared:
