--  Corpus 2 (tools/review7/c/src/d40_pheap.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Priority scheduler on a pairing heap: each heap node has an optional
--  first child and an optional next sibling; merge links two heaps, pop
--  does the two-pass pairing of the children list. A leftist heap of
--  deadline-ordered jobs (with rank) is kept alongside; jobs migrate from
--  one heap to the other. Results are checked against sorted order.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D40_Pheap is

   type Job is record
      Id       : Natural;
      Priority : Integer;
      Deadline : Natural;
   end record;

   ------------------------------------------------------------------
   type PNode is record
      Item    : Job;
      Child   : null or PNode;   --  first child
      Sibling : null or PNode;   --  next sibling in parent's child list
   end record;
   subtype Pairing is null or PNode;

   function Meld (A, B : Pairing) return Pairing is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif A.Item.Priority <= B.Item.Priority then
         declare
            R : PNode := A;
            C : PNode := B;
         begin
            C.Sibling := R.Child;
            R.Child := C;
            return R;
         end;
      else
         return Meld (B, A);
      end if;
   end Meld;

   procedure Insert (H : in out Pairing; J : Job) is
   begin
      H := Meld (H, PNode'(Item => J, Child => null, Sibling => null));
   end Insert;

   function Merge_Pairs (L : Pairing) return Pairing is
   begin
      if L = null or else L.Sibling = null then
         return L;
      end if;
      declare
         A    : PNode := L;
         B    : PNode := L.Sibling;
         Rest : constant Pairing := B.Sibling;
      begin
         A.Sibling := null;
         B.Sibling := null;
         return Meld (Meld (A, B), Merge_Pairs (Rest));
      end;
   end Merge_Pairs;

   procedure Pop (H : in out Pairing; J : out Job) is
   begin
      J := H.Item;
      H := Merge_Pairs (H.Child);
   end Pop;

   function Size (H : Pairing) return Natural is
     (if H = null then 0 else 1 + Size (H.Child) + Size (H.Sibling));

   ------------------------------------------------------------------
   type LNode is record
      Item        : Job;
      Rank        : Positive := 1;
      Left, Right : null or LNode;
   end record;
   subtype Leftist is null or LNode;

   function Rank (H : Leftist) return Natural is (if H = null then 0 else H.Rank);

   function Union (A, B : Leftist) return Leftist is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif B.Item.Deadline < A.Item.Deadline then
         return Union (B, A);
      end if;
      declare
         R : LNode := A;
      begin
         R.Right := Union (R.Right, B);
         if Rank (R.Left) < Rank (R.Right) then
            declare
               Tmp : constant Leftist := R.Left;
            begin
               R.Left := R.Right;
               R.Right := Tmp;
            end;
         end if;
         R.Rank := Rank (R.Right) + 1;
         return R;
      end;
   end Union;

   procedure Take_Earliest (H : in out Leftist; J : out Job) is
   begin
      J := H.Item;
      H := Union (H.Left, H.Right);
   end Take_Earliest;

   function Leftist_Ok (H : Leftist) return Boolean is
     (H = null
      or else (Rank (H.Left) >= Rank (H.Right)
               and then H.Rank = Rank (H.Right) + 1
               and then (H.Left = null or else H.Left.Item.Deadline >= H.Item.Deadline)
               and then (H.Right = null or else H.Right.Item.Deadline >= H.Item.Deadline)
               and then Leftist_Ok (H.Left) and then Leftist_Ok (H.Right)));

   ------------------------------------------------------------------
   PH      : Pairing;
   LH      : Leftist;
   J       : Job;
   Last    : Integer;
   Ordered : Boolean := True;
   Done    : Natural := 0;
   Missed  : Natural := 0;
   Clock   : Natural := 0;
begin
   for I in 1 .. 300 loop
      Insert (PH, Job'(Id => I, Priority => (I * 7919) mod 1000,
                       Deadline => (I * 104729) mod 5000));
   end loop;
   Put_Line ("pairing size" & Size (PH)'Image);

   --  Pop half by priority, checking order
   Last := Integer'First;
   for I in 1 .. 150 loop
      Pop (PH, J);
      Ordered := Ordered and then J.Priority >= Last;
      Last := J.Priority;
      --  Re-queue every 10th job into the deadline heap
      if J.Id mod 10 = 0 then
         LH := Union (LH, LNode'(Item => J, others => <>));
      end if;
   end loop;
   Put_Line ("popped in order " & Ordered'Image & " remaining" & Size (PH)'Image
             & " last priority" & Last'Image);

   --  Move the rest into the leftist heap
   while PH /= null loop
      Pop (PH, J);
      LH := Union (LH, LNode'(Item => J, others => <>));
   end loop;
   Put_Line ("leftist ok " & Leftist_Ok (LH)'Image & " rank" & Rank (LH)'Image);

   --  Run jobs by earliest deadline: each takes (Id mod 7) + 1 time units
   Last := -1;
   Ordered := True;
   while LH /= null loop
      Take_Earliest (LH, J);
      Ordered := Ordered and then J.Deadline >= Last;
      Last := J.Deadline;
      Clock := Clock + J.Id mod 7 + 1;
      if Clock > J.Deadline then
         Missed := Missed + 1;
      end if;
      Done := Done + 1;
      if Done mod 40 = 0 then
         exit when not Leftist_Ok (LH);
      end if;
   end loop;
   Put_Line ("ran" & Done'Image & " jobs, deadline order " & Ordered'Image
             & " missed" & Missed'Image & " clock" & Clock'Image);

   --  Two heaps melded and a heap melded with a copy of itself
   for I in 1 .. 20 loop
      Insert (PH, Job'(I, 100 - I, 0));
   end loop;
   declare
      Copy : constant Pairing := PH;
   begin
      PH := Meld (PH, Copy);
   end;
   Pop (PH, J);
   Put_Line ("doubled size" & Size (PH)'Image & " top id" & J.Id'Image);
   Pop (PH, J);
   Put_Line ("second top id" & J.Id'Image);
   PH := null;
end Opt_Corpus2_D40_Pheap;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: pairing size 300
--  OUTPUT: popped in order TRUE remaining 150 last priority 504
--  OUTPUT: leftist ok TRUE rank 5
--  OUTPUT: ran 164 jobs, deadline order TRUE missed 0 clock 668
--  OUTPUT: doubled size 39 top id 20
--  OUTPUT: second top id 20

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: pairing size 300
--  OUTPUT: popped in order TRUE remaining 150 last priority 504
--  OUTPUT: leftist ok TRUE rank 5
--  OUTPUT: ran 164 jobs, deadline order TRUE missed 0 clock 668
--  OUTPUT: doubled size 39 top id 20
--  OUTPUT: second top id 20

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: pairing size 300
--  OUTPUT: popped in order TRUE remaining 150 last priority 504
--  OUTPUT: leftist ok TRUE rank 5
--  OUTPUT: ran 164 jobs, deadline order TRUE missed 0 clock 668
--  OUTPUT: doubled size 39 top id 20
--  OUTPUT: second top id 20

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: pairing size 300
--  OUTPUT: popped in order TRUE remaining 150 last priority 504
--  OUTPUT: leftist ok TRUE rank 5
--  OUTPUT: ran 164 jobs, deadline order TRUE missed 0 clock 668
--  OUTPUT: doubled size 39 top id 20
--  OUTPUT: second top id 20
