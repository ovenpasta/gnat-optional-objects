--  Review 8 corpus program (tools/review8/c/src/e14_contracts.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  SWITCHES: -gnata
--  Contracts over records with optional parts, assertions enabled:
--  a sorted-list ADT (private type, Type_Invariant), Pre/Post with 'Old
--  and 'Result on optionals, Contract_Cases, a Dynamic_Predicate subtype
--  of a record holding an optional history, a Static_Predicate on an
--  enumeration used in the records, Loop_Invariant / Assert in loops, and
--  checked failures (Assertion_Error) that are handled.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Assertions; use Ada.Assertions;

procedure Opt_Corpus3_E14_Contracts is

   ----------------------------------------------------------------
   package Sorted_Lists is
      type List is private;
      function Empty return List;
      function Length (L : List) return Natural;
      function Member (L : List; V : Integer) return Boolean;
      function First (L : List) return Integer with Pre => Length (L) > 0;
      function Last (L : List) return Integer with Pre => Length (L) > 0;
      procedure Add (L : in out List; V : Integer)
        with Post => Member (L, V)
                     and then Length (L) = Length (L'Old)
                                           + (if Member (L'Old, V) then 0 else 1);
      procedure Remove (L : in out List; V : Integer)
        with Pre  => Member (L, V),
             Post => not Member (L, V) and then Length (L) = Length (L'Old) - 1;
      function Merge (A, B : List) return List
        with Post => Length (Merge'Result) <= Length (A) + Length (B)
                     and then (for all I in -100 .. 100 =>
                                 Member (Merge'Result, I) = (Member (A, I) or Member (B, I)));
      procedure Pop_First (L : in out List; V : out Integer)
        with Pre  => Length (L) > 0,
             Post => V = First (L'Old) and then Length (L) = Length (L'Old) - 1;
      function Image (L : List) return String;
   private
      type Cell is record
         V    : Integer;
         Next : null or Cell;
      end record;
      subtype Chain is null or Cell;
      function Sorted (C : Chain) return Boolean is
        (C = null or else C.Next = null
         or else (C.V < C.Next.V and then Sorted (C.Next)));
      function Count (C : Chain) return Natural is
        (if C = null then 0 else 1 + Count (C.Next));
      type List is record
         Head : Chain;
         Size : Natural := 0;
      end record
        with Type_Invariant => Sorted (List.Head) and then List.Size = Count (List.Head);
   end Sorted_Lists;

   package body Sorted_Lists is
      function Empty return List is ((Head => null, Size => 0));
      function Length (L : List) return Natural is (L.Size);

      function Mem (C : Chain; V : Integer) return Boolean is
        (C /= null and then C.V <= V and then (C.V = V or else Mem (C.Next, V)));

      function Member (L : List; V : Integer) return Boolean is (Mem (L.Head, V));
      function First (L : List) return Integer is (L.Head.V);

      function Last (L : List) return Integer is
         Cur : Chain := L.Head;
      begin
         while Cur.Next /= null loop
            Cur := Cur.Next;
         end loop;
         return Cur.V;
      end Last;

      procedure Ins (C : in out Chain; V : Integer; Added : out Boolean)
        with Post => Sorted (C)
      is
      begin
         if C = null or else V < C.V then
            C := Cell'(V => V, Next => C);
            Added := True;
         elsif C.V = V then
            Added := False;
         else
            Ins (C.Next, V, Added);
         end if;
      end Ins;

      procedure Add (L : in out List; V : Integer) is
         Added : Boolean;
      begin
         Ins (L.Head, V, Added);
         if Added then
            L.Size := L.Size + 1;
         end if;
      end Add;

      procedure Del (C : in out Chain; V : Integer) is
      begin
         if C.V = V then
            C := C.Next;
         else
            Del (C.Next, V);
         end if;
      end Del;

      procedure Remove (L : in out List; V : Integer) is
      begin
         Del (L.Head, V);
         L.Size := L.Size - 1;
      end Remove;

      function Merge (A, B : List) return List is
         R   : List := A;
         Cur : Chain := B.Head;
      begin
         while Cur /= null loop
            pragma Loop_Invariant (Length (R) >= Length (A));
            Add (R, Cur.V);
            Cur := Cur.Next;
         end loop;
         return R;
      end Merge;

      procedure Pop_First (L : in out List; V : out Integer) is
      begin
         V := L.Head.V;
         L.Head := L.Head.Next;
         L.Size := L.Size - 1;
      end Pop_First;

      function Image (L : List) return String is
         function Img (C : Chain) return String is
           (if C = null then "" else C.V'Image & Img (C.Next));
      begin
         return "{" & Img (L.Head) & " } #" & L.Size'Image;
      end Image;
   end Sorted_Lists;

   use Sorted_Lists;

   ----------------------------------------------------------------
   --  accounts: a Dynamic_Predicate over a record with an optional history

   type Level is (Bronze, Silver, Gold, Platinum, Banned);
   subtype Active_Level is Level
     with Static_Predicate => Active_Level in Bronze | Silver | Gold | Platinum;

   type Entry_Rec is record
      Delta_Amt : Integer;
      Next      : null or Entry_Rec;
   end record;

   subtype History is null or Entry_Rec;

   function Total (H : History) return Integer is
     (if H = null then 0 else H.Delta_Amt + Total (H.Next));

   function Entries (H : History) return Natural is
     (if H = null then 0 else 1 + Entries (H.Next));

   type Account is record
      Lvl     : Level := Bronze;
      Balance : Integer := 0;
      Hist    : History;
   end record;

   subtype Consistent_Account is Account
     with Dynamic_Predicate => Consistent_Account.Balance = Total (Consistent_Account.Hist)
                               and then Consistent_Account.Lvl in Active_Level;

   procedure Post_Entry (A : in out Consistent_Account; Amount : Integer)
     with Pre  => A.Balance + Amount >= 0,
          Post => A.Balance = A.Balance'Old + Amount
                  and then Entries (A.Hist) = Entries (A.Hist'Old) + 1
                  and then A.Hist.Delta_Amt = Amount
   is
   begin
      --  update history and balance in one aggregate so the predicate holds
      A := (Lvl => A.Lvl, Balance => A.Balance + Amount,
            Hist => Entry_Rec'(Delta_Amt => Amount, Next => A.Hist));
   end Post_Entry;

   function Grade (A : Account) return Level
     with Contract_Cases =>
       (A.Lvl = Banned          => Grade'Result = Banned,
        (A.Lvl /= Banned and then A.Balance >= 1000) => Grade'Result = Platinum,
        (A.Lvl /= Banned and then (A.Balance in 500 .. 999)) => Grade'Result = Gold,
        (A.Lvl /= Banned and then A.Balance < 500) =>
          Grade'Result in Bronze | Silver)
   is
   begin
      if A.Lvl = Banned then
         return Banned;
      elsif A.Balance >= 1000 then
         return Platinum;
      elsif A.Balance >= 500 then
         return Gold;
      elsif Entries (A.Hist) > 3 then
         return Silver;
      else
         return Bronze;
      end if;
   end Grade;

   function Largest_Entry (H : History) return Integer
     with Pre  => H /= null,
          Post => Largest_Entry'Result >= H.Delta_Amt
   is
      Best : Integer := H.Delta_Amt;
      Cur  : History := H.Next;
      Seen : Natural := 1;
   begin
      while Cur /= null loop
         pragma Loop_Invariant (Seen >= 1 and then Best >= H.Delta_Amt);
         Best := Integer'Max (Best, Cur.Delta_Amt);
         Seen := Seen + 1;
         Cur := Cur.Next;
      end loop;
      pragma Assert (Seen = Entries (H));
      return Best;
   end Largest_Entry;

   type Int_Array is array (Positive range <>) of Integer;

   L1, L2, L3 : List := Empty;
   V : Integer;
   Acc : Consistent_Account := (Lvl => Bronze, Balance => 0, Hist => null);
begin
   for X of Int_Array'(5, 3, 9, 1, 7, 3) loop
      Add (L1, X);
   end loop;
   for X of Int_Array'(2, 3, 4, 10) loop
      Add (L2, X);
   end loop;
   Put_Line ("l1 " & Image (L1) & " first" & First (L1)'Image & " last" & Last (L1)'Image);
   Put_Line ("l2 " & Image (L2));
   L3 := Merge (L1, L2);
   Put_Line ("merge " & Image (L3));
   Remove (L3, 9);
   Remove (L3, 1);
   Pop_First (L3, V);
   Put_Line ("after remove/pop " & Image (L3) & " popped" & V'Image);

   begin
      Remove (L3, 42);
      Put_Line ("not reached");
   exception
      when Assertion_Error =>
         Put_Line ("precondition of Remove caught");
   end;
   begin
      Put_Line ("first of empty" & First (Empty)'Image);
   exception
      when Assertion_Error =>
         Put_Line ("precondition of First caught");
   end;

   --  copies of the list are independent
   declare
      Saved : constant List := L3;
   begin
      while Length (L3) > 0 loop
         Pop_First (L3, V);
      end loop;
      Put_Line ("drained " & Image (L3) & " saved " & Image (Saved));
      L3 := Saved;
   end;

   for Amount of Int_Array'(100, 250, -50, 300, 20) loop
      Post_Entry (Acc, Amount);
      pragma Assert (Acc.Balance = Total (Acc.Hist));
   end loop;
   Put_Line ("balance" & Acc.Balance'Image & " entries" & Entries (Acc.Hist)'Image
             & " grade " & Grade (Acc)'Image & " largest" & Largest_Entry (Acc.Hist)'Image);
   Post_Entry (Acc, 400);
   Put_Line ("grade after deposit " & Grade (Acc)'Image);

   begin
      Post_Entry (Acc, -5000);
   exception
      when Assertion_Error =>
         Put_Line ("overdraw refused by precondition, balance" & Acc.Balance'Image);
   end;

   --  breaking the predicate through a plain Account object
   declare
      pragma Unsuppress (Predicate_Check);   --  -gnatp would suppress it
      Raw : Account := Account (Acc);
   begin
      Raw.Balance := Raw.Balance + 1;
      declare
         Checked : constant Consistent_Account := Raw;
      begin
         Put_Line ("not reached" & Checked.Balance'Image);
      end;
   exception
      when Assertion_Error =>
         Put_Line ("predicate violation caught");
   end;

   declare
      B : Account := (Lvl => Banned, Balance => 2000, Hist => null);
   begin
      Put_Line ("banned grade " & Grade (B)'Image);
      B.Lvl := Silver;
      Put_Line ("unbanned grade " & Grade (B)'Image);
      begin
         Put_Line ("largest of empty" & Largest_Entry (B.Hist)'Image);
      exception
         when Assertion_Error =>
            Put_Line ("precondition of Largest_Entry caught");
      end;
   end;
end Opt_Corpus3_E14_Contracts;

--  TEST: run -gnatX0 -gnatwJ -gnata
--  OUTPUT: l1 { 1 3 5 7 9 } # 5 first 1 last 9
--  OUTPUT: l2 { 2 3 4 10 } # 4
--  OUTPUT: merge { 1 2 3 4 5 7 9 10 } # 8
--  OUTPUT: after remove/pop { 3 4 5 7 10 } # 5 popped 2
--  OUTPUT: precondition of Remove caught
--  OUTPUT: precondition of First caught
--  OUTPUT: drained { } # 0 saved { 3 4 5 7 10 } # 5
--  OUTPUT: balance 620 entries 5 grade GOLD largest 300
--  OUTPUT: grade after deposit PLATINUM
--  OUTPUT: overdraw refused by precondition, balance 1020
--  OUTPUT: predicate violation caught
--  OUTPUT: banned grade BANNED
--  OUTPUT: unbanned grade PLATINUM
--  OUTPUT: precondition of Largest_Entry caught

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: l1 { 1 3 5 7 9 } # 5 first 1 last 9
--  OUTPUT: l2 { 2 3 4 10 } # 4
--  OUTPUT: merge { 1 2 3 4 5 7 9 10 } # 8
--  OUTPUT: after remove/pop { 3 4 5 7 10 } # 5 popped 2
--  OUTPUT: precondition of Remove caught
--  OUTPUT: precondition of First caught
--  OUTPUT: drained { } # 0 saved { 3 4 5 7 10 } # 5
--  OUTPUT: balance 620 entries 5 grade GOLD largest 300
--  OUTPUT: grade after deposit PLATINUM
--  OUTPUT: overdraw refused by precondition, balance 1020
--  OUTPUT: predicate violation caught
--  OUTPUT: banned grade BANNED
--  OUTPUT: unbanned grade PLATINUM
--  OUTPUT: precondition of Largest_Entry caught
