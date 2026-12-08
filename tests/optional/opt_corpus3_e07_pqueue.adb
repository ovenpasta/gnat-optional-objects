--  Review 8 corpus program (tools/review8/c/src/e07_pqueue.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Priority queues over records with optional parts:
--  * a leftist heap of task records (optional tree), with insert, merge,
--    delete-min, peek, and draining into an optional result list;
--  * a binary heap kept in an array of optional job records, with
--    sift-up/sift-down by swapping through temporaries, decrease-key by
--    linear search, and removal of arbitrary elements;
--  * merging two leftist heaps built from different sources.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E07_Pqueue is

   type Name_Str is new String (1 .. 6);

   type Note is record
      Text : Name_Str;
      Next : null or Note;
   end record;

   type Task_Rec is record
      Prio  : Integer;
      Name  : Name_Str;
      Notes : null or Note;
   end record;

   type Heap_Node is record
      Item        : Task_Rec;
      Rank        : Positive := 1;
      Left, Right : null or Heap_Node;
   end record;
   subtype Heap is null or Heap_Node;

   type Out_Node is record
      Item : Task_Rec;
      Next : null or Out_Node;
   end record;
   subtype Out_List is null or Out_Node;

   function Rank (H : Heap) return Natural is
     (if H = null then 0 else H.Rank);

   function Note_Count (N : null or Note) return Natural is
     (if N = null then 0 else 1 + Note_Count (N.Next));

   procedure Merge (A : in out Heap; B : in out Heap) is
      Tmp : Heap;
   begin
      if B = null then
         return;
      elsif A = null then
         A := B;
         B := null;
         return;
      end if;
      if B.Item.Prio < A.Item.Prio then
         Tmp := A;
         A := B;
         B := Tmp;
      end if;
      Merge (A.Right, B);
      if Rank (A.Left) < Rank (A.Right) then
         Tmp := A.Left;
         A.Left := A.Right;
         A.Right := Tmp;
      end if;
      A.Rank := Rank (A.Right) + 1;
   end Merge;

   procedure Insert (H : in out Heap; T : Task_Rec) is
      Single : Heap := Heap_Node'(Item => T, Rank => 1,
                                  Left => null, Right => null);
   begin
      Merge (H, Single);
   end Insert;

   procedure Delete_Min (H : in out Heap; T : out Task_Rec) is
      L : Heap := H.Left;
      R : Heap := H.Right;
   begin
      T := H.Item;
      Merge (L, R);
      H := L;
   end Delete_Min;

   function Size (H : Heap) return Natural is
     (if H = null then 0 else 1 + Size (H.Left) + Size (H.Right));

   function Check_Leftist (H : Heap) return Boolean is
     (H = null
      or else (Rank (H.Left) >= Rank (H.Right)
               and then (H.Left = null or else H.Left.Item.Prio >= H.Item.Prio)
               and then (H.Right = null
                         or else H.Right.Item.Prio >= H.Item.Prio)
               and then Check_Leftist (H.Left)
               and then Check_Leftist (H.Right)));

   procedure Append (L : in out Out_List; T : Task_Rec) is
   begin
      if L = null then
         L := Out_Node'(Item => T, Next => null);
      else
         Append (L.Next, T);
      end if;
   end Append;

   procedure Drain (H : in out Heap; Into : in out Out_List) is
      T : Task_Rec;
   begin
      while H /= null loop
         Delete_Min (H, T);
         Append (Into, T);
      end loop;
   end Drain;

   procedure Print (L : Out_List) is
      Cur : Out_List := L;
   begin
      while Cur /= null loop
         Put (" " & String (Cur.Item.Name) & ":" &
              Integer'Image (Cur.Item.Prio) & "/" &
              Natural'Image (Note_Count (Cur.Item.Notes)));
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Print;

   function Make (P : Integer; N : Name_Str; Notes : Natural) return Task_Rec
   is
      R : Task_Rec := (Prio => P, Name => N, Notes => null);
   begin
      for I in 1 .. Notes loop
         R.Notes := Note'(Text => Name_Str ("note" & String'(1 .. 2 =>
                                    Character'Val (Character'Pos ('0') + I))),
                          Next => R.Notes);
      end loop;
      return R;
   end Make;

   --  binary heap in an array of optional records

   type Job is record
      Key   : Integer;
      Id    : Positive;
      Notes : null or Note;
   end record;

   Max_Jobs : constant := 32;
   type Slot_Array is array (1 .. Max_Jobs) of null or Job;

   type Bin_Heap is record
      Slots : Slot_Array;
      Count : Natural := 0;
   end record;

   procedure Swap (A, B : in out null or Job) is
      T : constant null or Job := A;
   begin
      A := B;
      B := T;
   end Swap;

   procedure Sift_Up (H : in out Bin_Heap; I : Positive) is
      C : Positive := I;
   begin
      while C > 1 and then H.Slots (C).Key < H.Slots (C / 2).Key loop
         Swap (H.Slots (C), H.Slots (C / 2));
         C := C / 2;
      end loop;
   end Sift_Up;

   procedure Sift_Down (H : in out Bin_Heap; I : Positive) is
      C     : Positive := I;
      Child : Positive;
   begin
      loop
         Child := 2 * C;
         exit when Child > H.Count;
         if Child < H.Count
           and then H.Slots (Child + 1).Key < H.Slots (Child).Key
         then
            Child := Child + 1;
         end if;
         exit when H.Slots (C).Key <= H.Slots (Child).Key;
         Swap (H.Slots (C), H.Slots (Child));
         C := Child;
      end loop;
   end Sift_Down;

   procedure Push (H : in out Bin_Heap; J : Job) is
   begin
      H.Count := H.Count + 1;
      H.Slots (H.Count) := J;
      Sift_Up (H, H.Count);
   end Push;

   function Pop (H : in out Bin_Heap) return Job is
      Result : constant Job := H.Slots (1);
   begin
      H.Slots (1) := H.Slots (H.Count);
      H.Slots (H.Count) := null;
      H.Count := H.Count - 1;
      if H.Count > 0 then
         Sift_Down (H, 1);
      end if;
      return Result;
   end Pop;

   function Find (H : Bin_Heap; Id : Positive) return Natural is
   begin
      for I in 1 .. H.Count loop
         if H.Slots (I).Id = Id then
            return I;
         end if;
      end loop;
      return 0;
   end Find;

   procedure Decrease_Key (H : in out Bin_Heap; Id : Positive; K : Integer) is
      I : constant Natural := Find (H, Id);
   begin
      if I /= 0 and then K < H.Slots (I).Key then
         H.Slots (I).Key := K;
         Sift_Up (H, I);
      end if;
   end Decrease_Key;

   procedure Remove (H : in out Bin_Heap; Id : Positive) is
      I : constant Natural := Find (H, Id);
   begin
      if I = 0 then
         return;
      end if;
      H.Slots (I) := H.Slots (H.Count);
      H.Slots (H.Count) := null;
      H.Count := H.Count - 1;
      if I <= H.Count then
         Sift_Down (H, I);
         Sift_Up (H, I);
      end if;
   end Remove;

   function Valid (H : Bin_Heap) return Boolean is
   begin
      for I in 2 .. H.Count loop
         if H.Slots (I).Key < H.Slots (I / 2).Key then
            return False;
         end if;
      end loop;
      for I in H.Count + 1 .. Max_Jobs loop
         if H.Slots (I) /= null then
            return False;
         end if;
      end loop;
      return True;
   end Valid;

   H1, H2 : Heap;
   Result : Out_List;
   BH     : Bin_Heap;
   Seed   : Natural := 17;

   function Next_Rand return Natural is
   begin
      Seed := (Seed * 1103 + 12345) mod 10007;
      return Seed;
   end Next_Rand;

begin
   Insert (H1, Make (5, "alpha ", 1));
   Insert (H1, Make (3, "beta  ", 2));
   Insert (H1, Make (8, "gamma ", 0));
   Insert (H1, Make (1, "delta ", 3));
   Insert (H1, Make (9, "eps   ", 1));
   for I in 1 .. 10 loop
      Insert (H2, Make (Next_Rand mod 50, Name_Str ("rnd" & String'(1 .. 3 =>
               Character'Val (Character'Pos ('a') + I))), I mod 3));
   end loop;
   Put_Line ("sizes:" & Size (H1)'Image & Size (H2)'Image &
             " leftist: " & Check_Leftist (H1)'Image &
             " " & Check_Leftist (H2)'Image);
   Put_Line ("min1: " & String (H1.Item.Name) & H1.Item.Prio'Image);
   declare
      T : Task_Rec;
   begin
      Delete_Min (H1, T);
      Put_Line ("popped: " & String (T.Name) & " notes" &
                Note_Count (T.Notes)'Image);
   end;
   Merge (H1, H2);
   Put_Line ("merged size:" & Size (H1)'Image & " h2 null: " &
             Boolean'Image (H2 = null) & " leftist: " &
             Check_Leftist (H1)'Image);
   Drain (H1, Result);
   Put ("drained:");
   Print (Result);
   Put_Line ("heap empty: " & Boolean'Image (H1 = null));

   --  binary heap
   for I in 1 .. 20 loop
      Push (BH, (Key => Next_Rand mod 100, Id => I,
                 Notes => (if I mod 4 = 0
                           then Note'(Text => "four  ", Next => null)
                           else null)));
   end loop;
   Put_Line ("bin valid: " & Valid (BH)'Image & " count" & BH.Count'Image);
   Decrease_Key (BH, 7, -5);
   Decrease_Key (BH, 12, -3);
   Decrease_Key (BH, 3, 1000);
   Remove (BH, 4);
   Remove (BH, 15);
   Remove (BH, 99);
   Put_Line ("bin valid: " & Valid (BH)'Image & " count" & BH.Count'Image);
   Put ("bin order:");
   while BH.Count > 0 loop
      declare
         J : constant Job := Pop (BH);
      begin
         Put (J.Id'Image & "(" & J.Key'Image & (if J.Notes /= null
                                                then "*" else "") & ")");
      end;
   end loop;
   New_Line;
   Put_Line ("bin valid: " & Valid (BH)'Image);
end Opt_Corpus3_E07_Pqueue;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: sizes: 5 10 leftist: TRUE TRUE
--  OUTPUT: min1: delta  1
--  OUTPUT: popped: delta  notes 3
--  OUTPUT: merged size: 14 h2 null: TRUE leftist: TRUE
--  OUTPUT: drained: rndiii: 2/ 2 beta  : 3/ 2 alpha : 5/ 1 gamma : 8/ 0 rndhhh: 9/ 1 eps   : 9/ 1 rndddd: 20/ 0 rndggg: 22/ 0 rndjjj: 22/ 0 rndbbb: 25/ 1 rndkkk: 26/ 1 rndeee: 28/ 1 rndfff: 33/ 2 rndccc: 37/ 2
--  OUTPUT: heap empty: TRUE
--  OUTPUT: bin valid: TRUE count 20
--  OUTPUT: bin valid: TRUE count 18
--  OUTPUT: bin order: 7(-5) 12(-3*) 6( 4) 2( 7) 14( 18) 18( 20) 5( 30) 10( 34) 17( 38) 11( 55) 19( 64) 13( 64) 20( 72*) 16( 76*) 1( 86) 3( 93) 8( 96*) 9( 99)
--  OUTPUT: bin valid: TRUE

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: sizes: 5 10 leftist: TRUE TRUE
--  OUTPUT: min1: delta  1
--  OUTPUT: popped: delta  notes 3
--  OUTPUT: merged size: 14 h2 null: TRUE leftist: TRUE
--  OUTPUT: drained: rndiii: 2/ 2 beta  : 3/ 2 alpha : 5/ 1 gamma : 8/ 0 rndhhh: 9/ 1 eps   : 9/ 1 rndddd: 20/ 0 rndggg: 22/ 0 rndjjj: 22/ 0 rndbbb: 25/ 1 rndkkk: 26/ 1 rndeee: 28/ 1 rndfff: 33/ 2 rndccc: 37/ 2
--  OUTPUT: heap empty: TRUE
--  OUTPUT: bin valid: TRUE count 20
--  OUTPUT: bin valid: TRUE count 18
--  OUTPUT: bin order: 7(-5) 12(-3*) 6( 4) 2( 7) 14( 18) 18( 20) 5( 30) 10( 34) 17( 38) 11( 55) 19( 64) 13( 64) 20( 72*) 16( 76*) 1( 86) 3( 93) 8( 96*) 9( 99)
--  OUTPUT: bin valid: TRUE
