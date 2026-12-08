--  Non-interference corpus (review6/corpus/src/c14_generic.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Generic algorithms instantiated with types that contain optionals
--  (null inclusion is not supported inside generic units yet, so the list
--  types are declared in this procedure and given to the generics as
--  formals): generic fold over arrays of optional lists, a generic list
--  algorithm package driven by formal subprograms that take the optional
--  list in out, a generic procedure with a formal in out subprogram applied
--  to parts of optionals, a generic swap instantiated with an optional.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C14_Generic is

   type Node is record
      Value : Integer;
      Next  : null or Node;
   end record;
   subtype List is null or Node;

   procedure Push (L : in out List; E : Integer) is
   begin
      L := Node'(Value => E, Next => L);
   end Push;
   function Length (L : List) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));
   function Image_Of (L : List) return String is
     (if L = null then "" else L.Value'Image & Image_Of (L.Next));
   function Is_Empty (L : List) return Boolean is (L = null);
   function Head (L : List) return Integer is (L.Value);
   procedure Set_Head (L : in out List; E : Integer) is
   begin
      L.Value := E;
   end Set_Head;
   procedure Drop_Head (L : in out List) is
   begin
      L := L.Next;
   end Drop_Head;
   procedure On_Tail (L : in out List;
                      Action : not null access procedure (T : in out List)) is
   begin
      Action (L.Next);
   end On_Tail;

   type Point is record
      X, Y : Integer;
   end record;
   type Pt_Node is record
      Value : Point;
      Next  : null or Pt_Node;
   end record;
   subtype Pt_List is null or Pt_Node;
   function Pt_Image (L : Pt_List) return String is
     (if L = null then ""
      else " (" & L.Value.X'Image & "," & L.Value.Y'Image & ")"
           & Pt_Image (L.Next));

   generic
      type Element is private;
      type Seq is private;
      with function Is_Empty (L : Seq) return Boolean;
      with function Head (L : Seq) return Element;
      with procedure Set_Head (L : in out Seq; E : Element);
      with procedure Drop_Head (L : in out Seq);
      with procedure On_Tail
        (L : in out Seq; Action : not null access procedure (T : in out Seq));
   package List_Algos is
      procedure Map (L : in out Seq;
                     F : not null access function (E : Element) return Element);
      procedure Remove_If (L : in out Seq;
                           P : not null access function (E : Element)
                                                         return Boolean);
   end List_Algos;

   package body List_Algos is
      procedure Map (L : in out Seq;
                     F : not null access function (E : Element) return Element)
      is
         procedure Rest (T : in out Seq) is
         begin
            Map (T, F);
         end Rest;
      begin
         if not Is_Empty (L) then
            Set_Head (L, F (Head (L)));
            On_Tail (L, Rest'Access);
         end if;
      end Map;

      procedure Remove_If (L : in out Seq;
                           P : not null access function (E : Element)
                                                         return Boolean) is
         procedure Rest (T : in out Seq) is
         begin
            Remove_If (T, P);
         end Rest;
      begin
         while not Is_Empty (L) and then P (Head (L)) loop
            Drop_Head (L);
         end loop;
         if not Is_Empty (L) then
            On_Tail (L, Rest'Access);
         end if;
      end Remove_If;
   end List_Algos;

   package Algos is new List_Algos
     (Integer, List, Is_Empty, Head, Set_Head, Drop_Head, On_Tail);

   generic
      type T is private;
      type Index is range <>;
      type Arr is array (Index range <>) of T;
      with function Combine (Acc : Integer; E : T) return Integer;
   function Fold (A : Arr; Init : Integer) return Integer;

   function Fold (A : Arr; Init : Integer) return Integer is
      Acc : Integer := Init;
   begin
      for E of A loop
         Acc := Combine (Acc, E);
      end loop;
      return Acc;
   end Fold;

   generic
      type T is private;
      with procedure Update (X : in out T);
   procedure For_Both (A, B : in out T);

   procedure For_Both (A, B : in out T) is
   begin
      Update (A);
      Update (B);
   end For_Both;

   generic
      type T is private;
   procedure Gen_Swap (A, B : in out T);

   procedure Gen_Swap (A, B : in out T) is
      Tmp : constant T := A;
   begin
      A := B;
      B := Tmp;
   end Gen_Swap;

   type List_Array is array (Positive range <>) of List;

   function Add_Len (Acc : Integer; E : List) return Integer is
     (Acc + Length (E));
   function Total_Len is new Fold (List, Positive, List_Array, Add_Len);

   procedure Shift (P : in out Point) is
   begin
      P.X := P.X + 1;
      P.Y := P.Y - 1;
   end Shift;
   procedure Shift_Both is new For_Both (Point, Shift);

   procedure Grow (L : in out List) is
   begin
      Push (L, 0);
   end Grow;
   procedure Grow_Both is new For_Both (List, Grow);

   procedure Swap_Lists is new Gen_Swap (List);
   procedure Swap_Points is new Gen_Swap (Point);

   function Sq (I : Integer) return Integer is (I * I);
   function Odd (I : Integer) return Boolean is (I mod 2 = 1);

   L  : List;
   Ls : List_Array (1 .. 3);
   P  : Pt_List;
begin
   for I in 1 .. 6 loop
      Push (L, I);
   end loop;
   Algos.Map (L, Sq'Access);
   Put_Line ("squares:" & Image_Of (L));
   Algos.Remove_If (L, Odd'Access);
   Put_Line ("even:" & Image_Of (L));
   Ls (1) := L;
   Ls (3) := L.Next;
   Grow_Both (Ls (1), Ls (2));
   Put_Line ("total length:" & Total_Len (Ls, 0)'Image);
   Grow_Both (Ls (3).Next, Ls (1).Next);
   Put_Line ("ls(1):" & Image_Of (Ls (1)) & " ls(3):" & Image_Of (Ls (3)));
   Swap_Lists (Ls (1).Next, Ls (3).Next);
   Swap_Lists (Ls (1), Ls (2));
   Put_Line ("swapped:" & Image_Of (Ls (1)) & " /" & Image_Of (Ls (2))
             & " /" & Image_Of (Ls (3)));
   Algos.Map (Ls (2).Next, Sq'Access);
   Algos.Remove_If (Ls (2).Next.Next, Odd'Access);
   Put_Line ("ls(2):" & Image_Of (Ls (2)));

   P := Pt_Node'((1, 2), Pt_Node'((3, 4), null));
   Shift_Both (P.Value, P.Next.Value);
   Swap_Points (P.Value, P.Next.Value);
   Put_Line ("points:" & Pt_Image (P));
   P := P.Next;
   Put_Line ("points:" & Pt_Image (P));
   Ls := (others => null);
   L := null;
end Opt_Corpus_C14_Generic;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: squares: 36 25 16 9 4 1
--  OUTPUT: even: 36 16 4
--  OUTPUT: total length: 7
--  OUTPUT: ls(1): 0 0 36 16 4 ls(3): 16 0 4
--  OUTPUT: swapped: 0 / 0 0 4 / 16 0 36 16 4
--  OUTPUT: ls(2): 0 0 16
--  OUTPUT: points: ( 4, 3) ( 2, 1)
--  OUTPUT: points: ( 2, 1)

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: squares: 36 25 16 9 4 1
--  OUTPUT: even: 36 16 4
--  OUTPUT: total length: 7
--  OUTPUT: ls(1): 0 0 36 16 4 ls(3): 16 0 4
--  OUTPUT: swapped: 0 / 0 0 4 / 16 0 36 16 4
--  OUTPUT: ls(2): 0 0 16
--  OUTPUT: points: ( 4, 3) ( 2, 1)
--  OUTPUT: points: ( 2, 1)

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: squares: 36 25 16 9 4 1
--  OUTPUT: even: 36 16 4
--  OUTPUT: total length: 7
--  OUTPUT: ls(1): 0 0 36 16 4 ls(3): 16 0 4
--  OUTPUT: swapped: 0 / 0 0 4 / 16 0 36 16 4
--  OUTPUT: ls(2): 0 0 16
--  OUTPUT: points: ( 4, 3) ( 2, 1)
--  OUTPUT: points: ( 2, 1)

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: squares: 36 25 16 9 4 1
--  OUTPUT: even: 36 16 4
--  OUTPUT: total length: 7
--  OUTPUT: ls(1): 0 0 36 16 4 ls(3): 16 0 4
--  OUTPUT: swapped: 0 / 0 0 4 / 16 0 36 16 4
--  OUTPUT: ls(2): 0 0 16
--  OUTPUT: points: ( 4, 3) ( 2, 1)
--  OUTPUT: points: ( 2, 1)
