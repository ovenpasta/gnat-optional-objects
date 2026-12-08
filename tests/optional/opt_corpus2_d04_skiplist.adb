--  Corpus 2 (tools/review7/c/src/d04_skiplist.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Deterministic skip-list-like ordered set: an "express lane" level of
--  sparse sample keys, each owning the run of base keys up to the next
--  sample as an optional list. Search walks the lanes; insertion splits
--  runs that become too long (moving the tail of a run into a new lane
--  node); deletion merges a short run into its predecessor.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D04_Skiplist is

   Max_Run : constant := 6;

   type Cell is record
      Key  : Integer;
      Next : null or Cell;
   end record;
   subtype Run is null or Cell;

   type Lane is record
      First  : Integer;      --  smallest key of this lane's run
      Length : Natural := 0;
      Items  : Run;
      Next   : null or Lane;
   end record;
   subtype Lanes is null or Lane;

   function Run_Length (R : Run) return Natural is
     (if R = null then 0 else 1 + Run_Length (R.Next));

   procedure Run_Insert (R : in out Run; K : Integer; Added : out Boolean) is
   begin
      if R = null or else K < R.Key then
         R := Cell'(Key => K, Next => R);
         Added := True;
      elsif K = R.Key then
         Added := False;
      else
         Run_Insert (R.Next, K, Added);
      end if;
   end Run_Insert;

   procedure Run_Delete (R : in out Run; K : Integer; Removed : out Boolean) is
   begin
      if R = null or else K < R.Key then
         Removed := False;
      elsif K = R.Key then
         R := R.Next;
         Removed := True;
      else
         Run_Delete (R.Next, K, Removed);
      end if;
   end Run_Delete;

   --  cut R after N cells; the rest is returned in Tail
   procedure Cut (R : in out Run; N : Positive; Tail : out Run) is
   begin
      if N = 1 then
         Tail := R.Next;
         R.Next := null;
      else
         Cut (R.Next, N - 1, Tail);
      end if;
   end Cut;

   procedure Append (R : in out Run; Tail : Run) is
   begin
      if R = null then
         R := Tail;
      else
         Append (R.Next, Tail);
      end if;
   end Append;

   procedure Insert (L : in out Lanes; K : Integer) is
      Added : Boolean;
   begin
      if L = null then
         L := Lane'(First => K, Length => 1, Items => Cell'(K, null),
                    Next => null);
      elsif K < L.First then
         --  new smallest key: goes to the front of the first lane
         Run_Insert (L.Items, K, Added);
         L.First := K;
         L.Length := L.Length + 1;
      elsif L.Next /= null and then K >= L.Next.First then
         Insert (L.Next, K);
         return;
      else
         Run_Insert (L.Items, K, Added);
         if Added then
            L.Length := L.Length + 1;
         end if;
      end if;
      if L.Length > Max_Run then
         declare
            Tail : Run;
            Half : constant Positive := L.Length / 2;
         begin
            Cut (L.Items, Half, Tail);
            L.Next := Lane'(First  => Tail.Key,
                            Length => L.Length - Half,
                            Items  => Tail,
                            Next   => L.Next);
            L.Length := Half;
         end;
      end if;
   end Insert;

   procedure Delete (L : in out Lanes; K : Integer) is
      Removed : Boolean;
   begin
      if L = null then
         return;
      elsif L.Next /= null and then K >= L.Next.First then
         Delete (L.Next, K);
         --  merge a short follower into this lane
         if L.Next /= null and then L.Next.Length < 2 then
            Append (L.Items, L.Next.Items);
            L.Length := L.Length + L.Next.Length;
            L.Next := L.Next.Next;
         end if;
         return;
      end if;
      Run_Delete (L.Items, K, Removed);
      if Removed then
         L.Length := L.Length - 1;
         if L.Items = null then
            L := L.Next;
         else
            L.First := L.Items.Key;
         end if;
      end if;
   end Delete;

   function Contains (L : Lanes; K : Integer) return Boolean is
      Cur : Lanes := L;
   begin
      while Cur /= null and then Cur.Next /= null and then K >= Cur.Next.First loop
         Cur := Cur.Next;
      end loop;
      if Cur = null then
         return False;
      end if;
      declare
         C : Run := Cur.Items;
      begin
         while C /= null and then C.Key < K loop
            C := C.Next;
         end loop;
         return C /= null and then C.Key = K;
      end;
   end Contains;

   function Check (L : Lanes) return Boolean is
     (L = null
      or else (L.Length = Run_Length (L.Items)
               and then L.Items /= null
               and then L.First = L.Items.Key
               and then L.Length <= Max_Run
               and then (L.Next = null or else L.Next.First > L.First)
               and then Check (L.Next)));

   function Total (L : Lanes) return Natural is
     (if L = null then 0 else L.Length + Total (L.Next));

   function Lane_Count (L : Lanes) return Natural is
     (if L = null then 0 else 1 + Lane_Count (L.Next));

   procedure Show (L : Lanes) is
      Cur : Lanes := L;
   begin
      while Cur /= null loop
         Put (" [" & Cur.First'Image & ":" & Cur.Length'Image & "]");
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Show;

   S : Lanes;
   Hits : Natural := 0;
begin
   for I in 1 .. 60 loop
      Insert (S, (I * 31) mod 97);
   end loop;
   Put_Line ("total" & Total (S)'Image & " lanes" & Lane_Count (S)'Image
             & " ok " & Check (S)'Image);
   Show (S);
   for K in 0 .. 96 loop
      if Contains (S, K) then
         Hits := Hits + 1;
      end if;
   end loop;
   Put_Line ("hits" & Hits'Image);
   Insert (S, -5);
   Insert (S, 1000);
   Insert (S, 31);
   Put_Line ("total" & Total (S)'Image & " ok " & Check (S)'Image);
   for I in 1 .. 60 loop
      if I mod 4 /= 0 then
         Delete (S, (I * 31) mod 97);
      end if;
   end loop;
   Put_Line ("after deletes total" & Total (S)'Image & " lanes"
             & Lane_Count (S)'Image & " ok " & Check (S)'Image);
   Show (S);
   declare
      Copy : constant Lanes := S;
   begin
      while S /= null loop
         Delete (S, S.First);
      end loop;
      Put_Line ("drained; copy total" & Total (Copy)'Image
                & " contains 1000 " & Contains (Copy, 1000)'Image);
   end;
end Opt_Corpus2_D04_Skiplist;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: total 60 lanes 13 ok TRUE
--  OUTPUT:  [ 2: 3] [ 7: 4] [ 15: 5] [ 22: 4] [ 27: 5] [ 34: 4] [ 42: 4] [ 50: 6] [ 58: 5] [ 65: 4] [ 73: 4] [ 81: 6] [ 89: 6]
--  OUTPUT: hits 60
--  OUTPUT: total 62 ok TRUE
--  OUTPUT: after deletes total 17 lanes 8 ok TRUE
--  OUTPUT:  [-5: 3] [ 17: 2] [ 27: 2] [ 38: 2] [ 54: 2] [ 65: 2] [ 81: 2] [ 92: 2]
--  OUTPUT: drained; copy total 17 contains 1000 TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: total 60 lanes 13 ok TRUE
--  OUTPUT:  [ 2: 3] [ 7: 4] [ 15: 5] [ 22: 4] [ 27: 5] [ 34: 4] [ 42: 4] [ 50: 6] [ 58: 5] [ 65: 4] [ 73: 4] [ 81: 6] [ 89: 6]
--  OUTPUT: hits 60
--  OUTPUT: total 62 ok TRUE
--  OUTPUT: after deletes total 17 lanes 8 ok TRUE
--  OUTPUT:  [-5: 3] [ 17: 2] [ 27: 2] [ 38: 2] [ 54: 2] [ 65: 2] [ 81: 2] [ 92: 2]
--  OUTPUT: drained; copy total 17 contains 1000 TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: total 60 lanes 13 ok TRUE
--  OUTPUT:  [ 2: 3] [ 7: 4] [ 15: 5] [ 22: 4] [ 27: 5] [ 34: 4] [ 42: 4] [ 50: 6] [ 58: 5] [ 65: 4] [ 73: 4] [ 81: 6] [ 89: 6]
--  OUTPUT: hits 60
--  OUTPUT: total 62 ok TRUE
--  OUTPUT: after deletes total 17 lanes 8 ok TRUE
--  OUTPUT:  [-5: 3] [ 17: 2] [ 27: 2] [ 38: 2] [ 54: 2] [ 65: 2] [ 81: 2] [ 92: 2]
--  OUTPUT: drained; copy total 17 contains 1000 TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: total 60 lanes 13 ok TRUE
--  OUTPUT:  [ 2: 3] [ 7: 4] [ 15: 5] [ 22: 4] [ 27: 5] [ 34: 4] [ 42: 4] [ 50: 6] [ 58: 5] [ 65: 4] [ 73: 4] [ 81: 6] [ 89: 6]
--  OUTPUT: hits 60
--  OUTPUT: total 62 ok TRUE
--  OUTPUT: after deletes total 17 lanes 8 ok TRUE
--  OUTPUT:  [-5: 3] [ 17: 2] [ 27: 2] [ 38: 2] [ 54: 2] [ 65: 2] [ 81: 2] [ 92: 2]
--  OUTPUT: drained; copy total 17 contains 1000 TRUE
