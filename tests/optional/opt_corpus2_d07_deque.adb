--  Corpus 2 (tools/review7/c/src/d07_deque.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Double-ended queue built from two optional stacks (front, reversed back)
--  inside a record; rebalancing moves half of one stack to the other by
--  reversal. Used as a sliding-window maximum, a palindrome checker and a
--  work-stealing simulation over an array of deques.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D07_Deque is

   type Cell is record
      V    : Integer;
      Next : null or Cell;
   end record;
   subtype Stack is null or Cell;

   type Deque is record
      Front, Back : Stack;
      NF, NB      : Natural := 0;
   end record;

   function Length (D : Deque) return Natural is (D.NF + D.NB);
   function Is_Empty (D : Deque) return Boolean is (Length (D) = 0);

   procedure Push (S : in out Stack; V : Integer) is
   begin
      S := Cell'(V, S);
   end Push;

   function Pop (S : in out Stack) return Integer is
      V : constant Integer := S.V;
   begin
      S := S.Next;
      return V;
   end Pop;

   function Reverse_Of (S : Stack) return Stack is
      R   : Stack;
      Cur : Stack := S;
   begin
      while Cur /= null loop
         R := Cell'(Cur.V, R);
         Cur := Cur.Next;
      end loop;
      return R;
   end Reverse_Of;

   --  move the bottom half of From onto the bottom of To (To is empty)
   procedure Rebalance (From : in out Stack; NFrom : in out Natural;
                        To   : in out Stack; NTo   : in out Natural) is
      Keep : constant Natural := (NFrom + 1) / 2;
      Top  : Stack;
   begin
      for I in 1 .. Keep loop
         Push (Top, Pop (From));
      end loop;
      --  From now holds the bottom half; it becomes To, reversed
      To := Reverse_Of (From);
      NTo := NFrom - Keep;
      From := Reverse_Of (Top);
      NFrom := Keep;
   end Rebalance;

   procedure Push_Front (D : in out Deque; V : Integer) is
   begin
      Push (D.Front, V);
      D.NF := D.NF + 1;
   end Push_Front;

   procedure Push_Back (D : in out Deque; V : Integer) is
   begin
      Push (D.Back, V);
      D.NB := D.NB + 1;
   end Push_Back;

   function Pop_Front (D : in out Deque) return Integer is
   begin
      if D.Front = null then
         Rebalance (D.Back, D.NB, D.Front, D.NF);
      end if;
      D.NF := D.NF - 1;
      return Pop (D.Front);
   end Pop_Front;

   function Pop_Back (D : in out Deque) return Integer is
   begin
      if D.Back = null then
         Rebalance (D.Front, D.NF, D.Back, D.NB);
      end if;
      D.NB := D.NB - 1;
      return Pop (D.Back);
   end Pop_Back;

   function Peek_Front (D : Deque) return Integer is
     (if D.Front /= null then D.Front.V
      else (declare
               R : constant Stack := Reverse_Of (D.Back);
            begin R.V));

   function Peek_Back (D : Deque) return Integer is
     (if D.Back /= null then D.Back.V
      else (declare
               R : constant Stack := Reverse_Of (D.Front);
            begin R.V));

   type Int_Array is array (Positive range <>) of Integer;

   function Window_Max (A : Int_Array; W : Positive) return Int_Array is
      Res : Int_Array (A'First .. A'Last - W + 1);
      Idx : Deque;   --  indices, values decreasing
      Dummy : Integer;
   begin
      for I in A'Range loop
         while not Is_Empty (Idx) and then Peek_Front (Idx) <= I - W loop
            Dummy := Pop_Front (Idx);
         end loop;
         while not Is_Empty (Idx) and then A (Peek_Back (Idx)) <= A (I) loop
            Dummy := Pop_Back (Idx);
         end loop;
         Push_Back (Idx, I);
         if I >= A'First + W - 1 then
            Res (I - W + 1) := A (Peek_Front (Idx));
         end if;
      end loop;
      return Res;
   end Window_Max;

   function Palindrome (S : String) return Boolean is
      D : Deque;
   begin
      for C of S loop
         if C /= ' ' then
            Push_Back (D, Character'Pos (C));
         end if;
      end loop;
      while Length (D) > 1 loop
         if Pop_Front (D) /= Pop_Back (D) then
            return False;
         end if;
      end loop;
      return True;
   end Palindrome;

   type Deque_Array is array (1 .. 4) of Deque;
   Workers : Deque_Array;
   Done    : array (1 .. 4) of Natural := (others => 0);
   Stolen  : Natural := 0;
   Sum     : Integer := 0;
begin
   declare
      R : constant Int_Array :=
        Window_Max ((1, 3, -1, -3, 5, 3, 6, 7, 2, 2, 9, 0, 1), 3);
   begin
      Put ("window max:");
      for V of R loop
         Put (V'Image);
      end loop;
      New_Line;
   end;
   Put_Line ("palindromes: " & Palindrome ("never odd or even")'Image & " "
             & Palindrome ("abca")'Image & " " & Palindrome ("x")'Image);

   --  work stealing: worker 1 gets all the jobs
   for J in 1 .. 37 loop
      Push_Back (Workers (1), J);
   end loop;
   for Round in 1 .. 20 loop
      for W in Workers'Range loop
         if not Is_Empty (Workers (W)) then
            Sum := Sum + Pop_Back (Workers (W));
            Done (W) := Done (W) + 1;
         else
            --  steal from the front of the longest other deque
            declare
               Victim : Natural := 0;
            begin
               for V in Workers'Range loop
                  if V /= W and then Length (Workers (V)) > 1
                    and then (Victim = 0
                              or else Length (Workers (V)) > Length (Workers (Victim)))
                  then
                     Victim := V;
                  end if;
               end loop;
               if Victim /= 0 then
                  Push_Back (Workers (W), Pop_Front (Workers (Victim)));
                  Stolen := Stolen + 1;
               end if;
            end;
         end if;
      end loop;
   end loop;
   Put ("done per worker:");
   for D of Done loop
      Put (D'Image);
   end loop;
   New_Line;
   Put_Line ("stolen" & Stolen'Image & " sum" & Sum'Image
             & " all empty " & Boolean'Image (for all W of Workers => Is_Empty (W))
             & " left in 1:" & Length (Workers (1))'Image);
   declare
      Copy : Deque := Workers (1);
   begin
      Push_Front (Copy, 100);
      Put_Line ("copy len" & Length (Copy)'Image & " orig len"
                & Length (Workers (1))'Image & " front" & Pop_Front (Copy)'Image);
      Workers := (others => (null, null, 0, 0));
      Put_Line ("copy still" & Length (Copy)'Image);
   end;
end Opt_Corpus2_D07_Deque;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: window max: 3 3 5 5 6 7 7 7 9 9 9
--  OUTPUT: palindromes: TRUE FALSE TRUE
--  OUTPUT: done per worker: 16 7 7 7
--  OUTPUT: stolen 21 sum 703 all empty TRUE left in 1: 0
--  OUTPUT: copy len 1 orig len 0 front 100
--  OUTPUT: copy still 0

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: window max: 3 3 5 5 6 7 7 7 9 9 9
--  OUTPUT: palindromes: TRUE FALSE TRUE
--  OUTPUT: done per worker: 16 7 7 7
--  OUTPUT: stolen 21 sum 703 all empty TRUE left in 1: 0
--  OUTPUT: copy len 1 orig len 0 front 100
--  OUTPUT: copy still 0

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: window max: 3 3 5 5 6 7 7 7 9 9 9
--  OUTPUT: palindromes: TRUE FALSE TRUE
--  OUTPUT: done per worker: 16 7 7 7
--  OUTPUT: stolen 21 sum 703 all empty TRUE left in 1: 0
--  OUTPUT: copy len 1 orig len 0 front 100
--  OUTPUT: copy still 0

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: window max: 3 3 5 5 6 7 7 7 9 9 9
--  OUTPUT: palindromes: TRUE FALSE TRUE
--  OUTPUT: done per worker: 16 7 7 7
--  OUTPUT: stolen 21 sum 703 all empty TRUE left in 1: 0
--  OUTPUT: copy len 1 orig len 0 front 100
--  OUTPUT: copy still 0
