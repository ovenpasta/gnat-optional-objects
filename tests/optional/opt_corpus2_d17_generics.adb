--  Corpus 2 (tools/review7/c/src/d17_generics.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Generic algorithms declared in the main procedure and instantiated with
--  records that contain optional parts: a generic insertion sort over an
--  array, a generic bounded stack, a generic fold over an optional list
--  driven by formal functions, a generic "map in place" over an array of
--  optional nodes, and a generic min/max finder with a formal "<".

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D17_Generics is

   type Tag is record
      Label : String (1 .. 3);
      Next  : null or Tag;
   end record;

   type Item is record
      Weight : Integer;
      Tags   : null or Tag;
   end record;

   type Cell is record
      Value : Integer;
      Next  : null or Cell;
   end record;

   function Tag_Count (T : null or Tag) return Natural is
     (if T = null then 0 else 1 + Tag_Count (T.Next));

   function First_Label (T : null or Tag) return String is
     (if T = null then "---" else T.Label);

   --  generic sort

   generic
      type Element is private;
      type Index is range <>;
      type Arr is array (Index range <>) of Element;
      with function "<" (L, R : Element) return Boolean is <>;
   procedure Insertion_Sort (A : in out Arr);

   procedure Insertion_Sort (A : in out Arr) is
   begin
      for I in A'First + 1 .. A'Last loop
         declare
            Key : constant Element := A (I);
            J   : Index := I;
         begin
            while J > A'First and then Key < A (J - 1) loop
               A (J) := A (J - 1);
               J := J - 1;
            end loop;
            A (J) := Key;
         end;
      end loop;
   end Insertion_Sort;

   --  generic stack

   generic
      type Element is private;
      Capacity : Positive;
   package Stacks is
      type Stack is private;
      procedure Push (S : in out Stack; E : Element);
      procedure Pop (S : in out Stack; E : out Element);
      function Top (S : Stack) return Element;
      function Size (S : Stack) return Natural;
   private
      type Elems is array (1 .. Capacity) of Element;
      type Stack is record
         Data : Elems;
         Last : Natural := 0;
      end record;
   end Stacks;

   package body Stacks is
      procedure Push (S : in out Stack; E : Element) is
      begin
         S.Last := S.Last + 1;
         S.Data (S.Last) := E;
      end Push;
      procedure Pop (S : in out Stack; E : out Element) is
      begin
         E := S.Data (S.Last);
         S.Last := S.Last - 1;
      end Pop;
      function Top (S : Stack) return Element is (S.Data (S.Last));
      function Size (S : Stack) return Natural is (S.Last);
   end Stacks;

   --  generic fold over a list given by formal operations

   generic
      type List is private;
      type Acc is private;
      with function Is_Empty (L : List) return Boolean;
      with function Head (L : List) return Integer;
      with function Tail (L : List) return List;
      with function Combine (A : Acc; V : Integer) return Acc;
   function Fold (L : List; Init : Acc) return Acc;

   function Fold (L : List; Init : Acc) return Acc is
      Result : Acc := Init;
      Cur    : List := L;
   begin
      while not Is_Empty (Cur) loop
         Result := Combine (Result, Head (Cur));
         Cur := Tail (Cur);
      end loop;
      return Result;
   end Fold;

   --  generic in-place transformation

   generic
      type Element is private;
      type Arr is array (Positive range <>) of Element;
      with procedure Transform (E : in out Element);
   procedure For_Each (A : in out Arr);

   procedure For_Each (A : in out Arr) is
   begin
      for E of A loop
         Transform (E);
      end loop;
   end For_Each;

   subtype Cell_List is null or Cell;

   function Is_Empty (L : Cell_List) return Boolean is (L = null);
   function Head (L : Cell_List) return Integer is (L.Value);
   function Tail (L : Cell_List) return Cell_List is (L.Next);
   function Add (A : Integer; V : Integer) return Integer is (A + V);
   function Max (A : Integer; V : Integer) return Integer is
     (Integer'Max (A, V));

   type Stats is record
      N, Sum : Integer := 0;
   end record;
   function Accum (S : Stats; V : Integer) return Stats is
     ((N => S.N + 1, Sum => S.Sum + V));

   function Sum is new Fold (Cell_List, Integer, Is_Empty, Head, Tail, Add);
   function Biggest is new Fold (Cell_List, Integer, Is_Empty, Head, Tail, Max);
   function Stat is new Fold (Cell_List, Stats, Is_Empty, Head, Tail, Accum);

   type Item_Array is array (Positive range <>) of Item;
   function "<" (L, R : Item) return Boolean is
     (L.Weight < R.Weight
      or else (L.Weight = R.Weight and then Tag_Count (L.Tags) < Tag_Count (R.Tags)));
   procedure Sort_Items is new Insertion_Sort (Item, Positive, Item_Array);

   type List_Array is array (Positive range <>) of Cell_List;
   procedure Double_All (L : in out Cell_List) is
   begin
      if L /= null then
         L.Value := L.Value * 2;
         Double_All (L.Next);
      end if;
   end Double_All;
   procedure Prepend_Zero (L : in out Cell_List) is
   begin
      L := Cell'(0, L);
   end Prepend_Zero;
   procedure Double_Lists is new For_Each (Cell_List, List_Array, Double_All);
   procedure Prepend_Lists is new For_Each (Cell_List, List_Array, Prepend_Zero);

   package Item_Stacks is new Stacks (Item, 10);
   package List_Stacks is new Stacks (Cell_List, 5);
   use Item_Stacks;

   function Range_List (From, To : Integer) return Cell_List is
     (if From > To then null else Cell'(From, Range_List (From + 1, To)));

   Items : Item_Array :=
     (Item'(5, Tag'("red", Tag'("big", null))),
      Item'(2, null),
      Item'(5, Tag'("old", null)),
      Item'(9, Tag'("new", Tag'("hot", Tag'("top", null)))),
      Item'(1, Tag'("cut", null)));
   S      : Stack;
   Popped : Item;
   Lists  : List_Array := (Range_List (1, 4), null, Range_List (10, 12));
   LS     : List_Stacks.Stack;
   L      : Cell_List;
   St     : Stats;
begin
   Sort_Items (Items);
   for It of Items loop
      Put (It.Weight'Image & "/" & First_Label (It.Tags)
           & Tag_Count (It.Tags)'Image);
   end loop;
   New_Line;

   for It of Items loop
      Push (S, It);
   end loop;
   Pop (S, Popped);
   Put_Line ("popped" & Popped.Weight'Image & " " & First_Label (Popped.Tags)
             & " top" & Top (S).Weight'Image & " size" & Size (S)'Image);
   Popped.Tags.Next.Label := "XXX";
   Pop (S, Popped);
   Push (S, Popped);
   Put_Line ("top tags" & Tag_Count (Top (S).Tags)'Image);

   Put_Line ("sum" & Sum (Lists (1), 0)'Image & " max" & Biggest (Lists (3), 0)'Image);
   St := Stat (Lists (3), (others => 0));
   Put_Line ("stat n" & St.N'Image & " sum" & St.Sum'Image);

   Double_Lists (Lists);
   Prepend_Lists (Lists);
   for X of Lists loop
      Put (" [" & Sum (X, 0)'Image & Stat (X, (others => 0)).N'Image & "]");
   end loop;
   New_Line;

   for X of Lists loop
      List_Stacks.Push (LS, X);
   end loop;
   List_Stacks.Pop (LS, L);
   Put_Line ("popped list sum" & Sum (L, 0)'Image & " remaining"
             & List_Stacks.Size (LS)'Image
             & " top sum" & Sum (List_Stacks.Top (LS), 0)'Image);
   L := null;
   Lists := (others => null);
end Opt_Corpus2_D17_Generics;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1/cut 1 2/--- 0 5/old 1 5/red 2 9/new 3
--  OUTPUT: popped 9 new top 5 size 4
--  OUTPUT: top tags 2
--  OUTPUT: sum 10 max 12
--  OUTPUT: stat n 3 sum 33
--  OUTPUT:  [ 20 5] [ 0 1] [ 66 4]
--  OUTPUT: popped list sum 66 remaining 2 top sum 0

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1/cut 1 2/--- 0 5/old 1 5/red 2 9/new 3
--  OUTPUT: popped 9 new top 5 size 4
--  OUTPUT: top tags 2
--  OUTPUT: sum 10 max 12
--  OUTPUT: stat n 3 sum 33
--  OUTPUT:  [ 20 5] [ 0 1] [ 66 4]
--  OUTPUT: popped list sum 66 remaining 2 top sum 0

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:  1/cut 1 2/--- 0 5/old 1 5/red 2 9/new 3
--  OUTPUT: popped 9 new top 5 size 4
--  OUTPUT: top tags 2
--  OUTPUT: sum 10 max 12
--  OUTPUT: stat n 3 sum 33
--  OUTPUT:  [ 20 5] [ 0 1] [ 66 4]
--  OUTPUT: popped list sum 66 remaining 2 top sum 0

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT:  1/cut 1 2/--- 0 5/old 1 5/red 2 9/new 3
--  OUTPUT: popped 9 new top 5 size 4
--  OUTPUT: top tags 2
--  OUTPUT: sum 10 max 12
--  OUTPUT: stat n 3 sum 33
--  OUTPUT:  [ 20 5] [ 0 1] [ 66 4]
--  OUTPUT: popped list sum 66 remaining 2 top sum 0
