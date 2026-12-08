--  Corpus 2 (tools/review7/c/src/d19_contracts.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  SWITCHES: -gnata
--  Contracts with assertions enabled: a sorted-set package whose private
--  type (full view: record with an optional list) has a Type_Invariant;
--  expression functions with Pre/Post that read the optional parts; a
--  record type with a Dynamic_Predicate over its optional components; a
--  priority queue whose operations have Post conditions using 'Old.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Assertions;

procedure Opt_Corpus2_D19_Contracts is

   package Sets is
      type Set is private;
      function Empty return Set;
      function Size (S : Set) return Natural;
      function Contains (S : Set; V : Integer) return Boolean;
      function Min (S : Set) return Integer with Pre => Size (S) > 0;
      procedure Insert (S : in out Set; V : Integer)
        with Post => Contains (S, V)
                     and then Size (S) in Size (S'Old) | Size (S'Old) + 1;
      procedure Remove (S : in out Set; V : Integer)
        with Post => not Contains (S, V);
      function Union (A, B : Set) return Set
        with Post => Size (Union'Result) <= Size (A) + Size (B);
      function Image (S : Set) return String;
      procedure Corrupt (S : in out Set);   --  breaks the invariant
   private
      type Cell is record
         V    : Integer;
         Next : null or Cell;
      end record;
      function Sorted (L : null or Cell) return Boolean is
        (L = null or else L.Next = null
         or else (L.V < L.Next.V and then Sorted (L.Next)));
      type Set is record
         Count : Natural := 0;
         Items : null or Cell;
      end record
        with Type_Invariant => Sorted (Set.Items)
                               and then Set.Count = Length (Set.Items);
      function Length (L : null or Cell) return Natural is
        (if L = null then 0 else 1 + Length (L.Next));
   end Sets;

   package body Sets is
      function Empty return Set is ((Count => 0, Items => null));
      function Size (S : Set) return Natural is (S.Count);

      function Mem (L : null or Cell; V : Integer) return Boolean is
        (L /= null and then L.V <= V and then (L.V = V or else Mem (L.Next, V)));

      function Contains (S : Set; V : Integer) return Boolean is
        (Mem (S.Items, V));

      function Min (S : Set) return Integer is (S.Items.V);

      procedure Ins (L : in out null or Cell; V : Integer; Added : out Boolean) is
      begin
         if L = null or else V < L.V then
            L := Cell'(V, L);
            Added := True;
         elsif V = L.V then
            Added := False;
         else
            Ins (L.Next, V, Added);
         end if;
      end Ins;

      procedure Insert (S : in out Set; V : Integer) is
         Added : Boolean;
      begin
         Ins (S.Items, V, Added);
         if Added then
            S.Count := S.Count + 1;
         end if;
      end Insert;

      procedure Del (L : in out null or Cell; V : Integer; Gone : out Boolean) is
      begin
         if L = null or else V < L.V then
            Gone := False;
         elsif L.V = V then
            L := L.Next;
            Gone := True;
         else
            Del (L.Next, V, Gone);
         end if;
      end Del;

      procedure Remove (S : in out Set; V : Integer) is
         Gone : Boolean;
      begin
         Del (S.Items, V, Gone);
         if Gone then
            S.Count := S.Count - 1;
         end if;
      end Remove;

      function Union (A, B : Set) return Set is
         R   : Set := A;
         Cur : null or Cell := B.Items;
      begin
         while Cur /= null loop
            Insert (R, Cur.V);
            Cur := Cur.Next;
         end loop;
         return R;
      end Union;

      function Image (S : Set) return String is
         function Img (L : null or Cell) return String is
           (if L = null then "" else L.V'Image & Img (L.Next));
      begin
         return "{" & Img (S.Items) & " }";
      end Image;

      procedure Corrupt (S : in out Set) is
      begin
         S.Items := Cell'(1000, S.Items);   --  unsorted, wrong count
      end Corrupt;
   end Sets;

   use Sets;

   --  a record with a predicate over its optional parts

   type Segment is record
      Lo, Hi : Integer;
      Next   : null or Segment;
   end record;

   function Well_Formed (S : null or Segment) return Boolean is
     (S = null
      or else (S.Lo <= S.Hi
               and then (S.Next = null or else S.Hi < S.Next.Lo)
               and then Well_Formed (S.Next)));

   subtype Segment_List is Segment
     with Dynamic_Predicate => Well_Formed (Segment_List);

   function Total (S : null or Segment) return Natural is
     (if S = null then 0 else S.Hi - S.Lo + 1 + Total (S.Next))
   with Post => Total'Result >= (if S = null then 0 else 1);

   function Shifted (S : null or Segment; D : Integer) return null or Segment is
     (if S = null then null
      else Segment'(S.Lo + D, S.Hi + D, Shifted (S.Next, D)))
   with Post => Total (Shifted'Result) = Total (S);

   procedure Extend_Last (S : in out Segment_List; By : Natural)
     with Pre  => By < 100,
          Post => Total (S) = Total (S'Old) + By
   is
      procedure Ext (L : in out null or Segment) is
      begin
         if L.Next = null then
            L.Hi := L.Hi + By;
         else
            Ext (L.Next);
         end if;
      end Ext;
      Tmp : null or Segment := S;
   begin
      Ext (Tmp);
      S := Tmp;
   end Extend_Last;

   type Int_Array is array (Positive range <>) of Integer;
   A, B : Set := Empty;
   Segs    : Segment_List := (1, 3, Segment'(5, 9, Segment'(20, 20, null)));
begin
   for V of Int_Array'[5, 3, 8, 1, 9, 3, 7] loop
      Insert (A, V);
   end loop;
   for V of Int_Array'[2, 3, 10] loop
      Insert (B, V);
   end loop;
   --  C := Union (A, B) does not compile with the check on (see
   --  repro/a_private_assign.adb); initialize a new object instead
   declare
      C : Set := Union (A, B);
   begin
      Put_Line ("A=" & Image (A) & " B=" & Image (B) & " C=" & Image (C));
      Remove (C, 8);
      Remove (C, 42);
      Put_Line ("C=" & Image (C) & " size" & Size (C)'Image
                & " min" & Min (C)'Image);
   end;

   begin
      Put_Line ("min of empty" & Min (Empty)'Image);
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("precondition caught");
   end;

   begin
      Corrupt (B);
      Put_Line ("invariant not checked?!");
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("invariant caught");
   end;

   Put_Line ("segments total" & Total (Segs)'Image);
   Extend_Last (Segs, 5);
   Put_Line ("extended total" & Total (Segs)'Image
             & " last hi" & Segs.Next.Next.Hi'Image);
   Segs.Next := Shifted (Segs.Next, 1);
   Put_Line ("shifted total" & Total (Segs)'Image & " lo2" & Segs.Next.Lo'Image);

   declare
      pragma Unsuppress (Predicate_Check);       --  also under -gnatp
   begin
      Segs := (1, 10, Segment'(5, 6, null));     --  overlapping
      Put_Line ("predicate not checked?!");
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("predicate caught, total still" & Total (Segs)'Image);
   end;

   begin
      Extend_Last (Segs, 200);
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("precondition 2 caught");
   end;
end Opt_Corpus2_D19_Contracts;


--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: A={ 1 3 5 7 8 9 } B={ 2 3 10 } C={ 1 2 3 5 7 8 9 10 }
--  OUTPUT: C={ 1 2 3 5 7 9 10 } size 7 min 1
--  OUTPUT: precondition caught
--  OUTPUT: invariant caught
--  OUTPUT: segments total 9
--  OUTPUT: extended total 14 last hi 25
--  OUTPUT: shifted total 14 lo2 6
--  OUTPUT: predicate caught, total still 14
--  OUTPUT: precondition 2 caught

--  TEST: run -gnatX0 -O2 -gnata
--  VALGRIND
--  OUTPUT: A={ 1 3 5 7 8 9 } B={ 2 3 10 } C={ 1 2 3 5 7 8 9 10 }
--  OUTPUT: C={ 1 2 3 5 7 9 10 } size 7 min 1
--  OUTPUT: precondition caught
--  OUTPUT: invariant caught
--  OUTPUT: segments total 9
--  OUTPUT: extended total 14 last hi 25
--  OUTPUT: shifted total 14 lo2 6
--  OUTPUT: predicate caught, total still 14
--  OUTPUT: precondition 2 caught

--  TEST: run -gnatX0 -gnatp -gnata
--  OUTPUT: A={ 1 3 5 7 8 9 } B={ 2 3 10 } C={ 1 2 3 5 7 8 9 10 }
--  OUTPUT: C={ 1 2 3 5 7 9 10 } size 7 min 1
--  OUTPUT: precondition caught
--  OUTPUT: invariant caught
--  OUTPUT: segments total 9
--  OUTPUT: extended total 14 last hi 25
--  OUTPUT: shifted total 14 lo2 6
--  OUTPUT: predicate caught, total still 14
--  OUTPUT: precondition 2 caught

--  TEST: run -gnatX0 -gnatp -O2 -gnata
--  OUTPUT: A={ 1 3 5 7 8 9 } B={ 2 3 10 } C={ 1 2 3 5 7 8 9 10 }
--  OUTPUT: C={ 1 2 3 5 7 9 10 } size 7 min 1
--  OUTPUT: precondition caught
--  OUTPUT: invariant caught
--  OUTPUT: segments total 9
--  OUTPUT: extended total 14 last hi 25
--  OUTPUT: shifted total 14 lo2 6
--  OUTPUT: predicate caught, total still 14
--  OUTPUT: precondition 2 caught
