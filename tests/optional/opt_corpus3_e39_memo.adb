--  Review 8 corpus program (tools/review8/c/src/e39_memo.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Memoisation tables made of optional records: an array indexed by the
--  argument whose elements are null until computed. Fibonacci with
--  big-number digits lists, edit distance with an optional back-pointer
--  record per cell (alignment reconstruction), Collatz chain lengths with
--  a cache, and partition counts with an optional list of parts.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E39_Memo is

   --  big natural numbers as digit lists, least significant first

   type Digit_Node is record
      D    : Natural range 0 .. 9;
      Next : null or Digit_Node;
   end record;

   subtype Big is null or Digit_Node;

   function Add (A, B : Big; Carry : Natural := 0) return Big is
      DA : constant Natural := (if A = null then 0 else A.D);
      DB : constant Natural := (if B = null then 0 else B.D);
      S  : constant Natural := DA + DB + Carry;
   begin
      if A = null and then B = null and then Carry = 0 then
         return null;
      end if;
      return Digit_Node'(D    => S mod 10,
                         Next => Add ((if A = null then null else A.Next),
                                      (if B = null then null else B.Next),
                                      S / 10));
   end Add;

   function Image (B : Big) return String is
     (if B = null then "" else Image (B.Next) & Character'Val (48 + B.D));

   function Digits_Of (B : Big) return Natural is
     (if B = null then 0 else 1 + Digits_Of (B.Next));

   type Fib_Entry is record
      Value : Big;
      Calls : Positive := 1;
   end record;

   Fib_Table : array (0 .. 120) of null or Fib_Entry;
   Computed  : Natural := 0;

   function Fib (N : Natural) return Big is
   begin
      if Fib_Table (N) /= null then
         Fib_Table (N).Calls := Fib_Table (N).Calls + 1;
         return Fib_Table (N).Value;
      end if;
      declare
         R : Big;
      begin
         if N < 2 then
            R := Digit_Node'(D => N, Next => null);
         else
            R := Add (Fib (N - 1), Fib (N - 2));
         end if;
         Fib_Table (N) := Fib_Entry'(Value => R, Calls => 1);
         Computed := Computed + 1;
         return R;
      end;
   end Fib;

   --  edit distance with back pointers

   type Move is (Match, Subst, Insert, Delete);

   type Cell is record
      Cost : Natural;
      How  : Move;
   end record;

   function Align (A, B : String) return String is
      type Grid is array (0 .. A'Length, 0 .. B'Length) of null or Cell;
      G : Grid;

      function D (I, J : Natural) return Natural is
      begin
         if G (I, J) = null then
            if I = 0 then
               G (I, J) := Cell'(Cost => J, How => Insert);
            elsif J = 0 then
               G (I, J) := Cell'(Cost => I, How => Delete);
            else
               declare
                  Same : constant Boolean := A (A'First + I - 1) = B (B'First + J - 1);
                  C_Diag : constant Natural := D (I - 1, J - 1) + (if Same then 0 else 1);
                  C_Ins  : constant Natural := D (I, J - 1) + 1;
                  C_Del  : constant Natural := D (I - 1, J) + 1;
               begin
                  if C_Diag <= C_Ins and then C_Diag <= C_Del then
                     G (I, J) := Cell'(Cost => C_Diag, How => (if Same then Match else Subst));
                  elsif C_Ins <= C_Del then
                     G (I, J) := Cell'(Cost => C_Ins, How => Insert);
                  else
                     G (I, J) := Cell'(Cost => C_Del, How => Delete);
                  end if;
               end;
            end if;
         end if;
         return G (I, J).Cost;
      end D;

      function Trace (I, J : Natural) return String is
      begin
         if I = 0 then
            return (1 .. J => '+');
         elsif J = 0 then
            return (1 .. I => '-');
         end if;
         case G (I, J).How is
            when Match  => return Trace (I - 1, J - 1) & "=";
            when Subst  => return Trace (I - 1, J - 1) & "~";
            when Insert => return Trace (I, J - 1) & "+";
            when Delete => return Trace (I - 1, J) & "-";
         end case;
      end Trace;

      Dist : constant Natural := D (A'Length, B'Length);
      Filled : Natural := 0;
   begin
      for I in G'Range (1) loop
         for J in G'Range (2) loop
            if G (I, J) /= null then
               Filled := Filled + 1;
            end if;
         end loop;
      end loop;
      return A & " -> " & B & ":" & Dist'Image & " " & Trace (A'Length, B'Length)
        & " (cells" & Filled'Image & ")";
   end Align;

   --  Collatz chain lengths with a cache for small arguments

   type Chain_Info is record
      Length : Positive;
      Peak   : Positive;
   end record;

   Collatz_Cache : array (1 .. 1000) of null or Chain_Info;
   Hits : Natural := 0;

   function Chain (N : Positive) return Chain_Info is
      Result : Chain_Info;
   begin
      if N <= Collatz_Cache'Last and then Collatz_Cache (N) /= null then
         Hits := Hits + 1;
         return Collatz_Cache (N);
      end if;
      if N = 1 then
         Result := (Length => 1, Peak => 1);
      else
         declare
            Rest : constant Chain_Info :=
              Chain (if N mod 2 = 0 then N / 2 else 3 * N + 1);
         begin
            Result := (Length => Rest.Length + 1, Peak => Positive'Max (N, Rest.Peak));
         end;
      end if;
      if N <= Collatz_Cache'Last then
         Collatz_Cache (N) := Result;
      end if;
      return Result;
   end Chain;

   --  partitions: count and the lexicographically largest partition list

   type Part is record
      Size : Positive;
      Next : null or Part;
   end record;

   type Partition_Info is record
      Count   : Natural;
      Example : null or Part;   --  one partition (largest parts first)
   end record;

   Part_Memo : array (0 .. 40, 0 .. 40) of null or Partition_Info;

   function Partitions (N, Max : Natural) return Partition_Info is
   begin
      if Part_Memo (N, Max) /= null then
         return Part_Memo (N, Max);
      end if;
      declare
         R : Partition_Info := (Count => 0, Example => null);
      begin
         if N = 0 then
            R.Count := 1;
         else
            for K in reverse 1 .. Natural'Min (N, Max) loop
               declare
                  Sub : constant Partition_Info := Partitions (N - K, K);
               begin
                  if R.Count = 0 and then Sub.Count > 0 then
                     R.Example := Part'(Size => K, Next => Sub.Example);
                  end if;
                  R.Count := R.Count + Sub.Count;
               end;
            end loop;
         end if;
         Part_Memo (N, Max) := R;
         return R;
      end;
   end Partitions;

   function Parts_Image (P : null or Part) return String is
     (if P = null then "" elsif P.Next = null then P.Size'Image
      else P.Size'Image & " +" & Parts_Image (P.Next));

   Best : Positive := 1;
   Best_Info : Chain_Info := (1, 1);
begin
   for N in Natural range 0 .. 12 loop
      Put (Image (Fib (N)) & " ");
   end loop;
   New_Line;
   declare
      F100 : constant Big := Fib (100);
   begin
      Put_Line ("fib 100 = " & Image (F100) & " (" & Digits_Of (F100)'Image & " digits)");
   end;
   Put_Line ("fib 120 = " & Image (Fib (120)));
   Put_Line ("computed" & Computed'Image & " calls on 50:" & Fib_Table (50).Calls'Image);

   Put_Line (Align ("kitten", "sitting"));
   Put_Line (Align ("flaw", "lawn"));
   Put_Line (Align ("intention", "execution"));
   Put_Line (Align ("", "abc"));

   for N in 1 .. 999 loop
      declare
         I : constant Chain_Info := Chain (N);
      begin
         if I.Length > Best_Info.Length then
            Best := N;
            Best_Info := I;
         end if;
      end;
   end loop;
   Put_Line ("longest collatz below 1000:" & Best'Image & " length" & Best_Info.Length'Image
             & " peak" & Best_Info.Peak'Image & " hits" & Hits'Image);

   for N in Natural range 1 .. 8 loop
      declare
         P : constant Partition_Info := Partitions (N, N);
      begin
         Put_Line ("p(" & N'Image & ") =" & P.Count'Image & " e.g." & Parts_Image (P.Example));
      end;
   end loop;
   Put_Line ("p( 40) =" & Partitions (40, 40).Count'Image);
   Put_Line ("p(7,3) example:" & Parts_Image (Partitions (7, 3).Example));

   --  clear part of the tables and recompute
   for N in 50 .. 120 loop
      Fib_Table (N) := null;
   end loop;
   Computed := 0;
   Put_Line ("fib 90 = " & Image (Fib (90)) & " recomputed" & Computed'Image);
end Opt_Corpus3_E39_Memo;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: 0 1 1 2 3 5 8 13 21 34 55 89 144 
--  OUTPUT: fib 100 = 354224848179261915075 ( 21 digits)
--  OUTPUT: fib 120 = 5358359254990966640871840
--  OUTPUT: computed 121 calls on 50: 2
--  OUTPUT: kitten -> sitting: 3 ~===~=+ (cells 56)
--  OUTPUT: flaw -> lawn: 2 -===+ (cells 25)
--  OUTPUT: intention -> execution: 5 ~~~~~==== (cells 100)
--  OUTPUT:  -> abc: 3 +++ (cells 1)
--  OUTPUT: longest collatz below 1000: 871 length 179 peak 190996 hits 998
--  OUTPUT: p( 1) = 1 e.g. 1
--  OUTPUT: p( 2) = 2 e.g. 2
--  OUTPUT: p( 3) = 3 e.g. 3
--  OUTPUT: p( 4) = 5 e.g. 4
--  OUTPUT: p( 5) = 7 e.g. 5
--  OUTPUT: p( 6) = 11 e.g. 6
--  OUTPUT: p( 7) = 15 e.g. 7
--  OUTPUT: p( 8) = 22 e.g. 8
--  OUTPUT: p( 40) = 37338
--  OUTPUT: p(7,3) example: 3 + 3 + 1
--  OUTPUT: fib 90 = 2880067194370816120 recomputed 41

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: 0 1 1 2 3 5 8 13 21 34 55 89 144 
--  OUTPUT: fib 100 = 354224848179261915075 ( 21 digits)
--  OUTPUT: fib 120 = 5358359254990966640871840
--  OUTPUT: computed 121 calls on 50: 2
--  OUTPUT: kitten -> sitting: 3 ~===~=+ (cells 56)
--  OUTPUT: flaw -> lawn: 2 -===+ (cells 25)
--  OUTPUT: intention -> execution: 5 ~~~~~==== (cells 100)
--  OUTPUT:  -> abc: 3 +++ (cells 1)
--  OUTPUT: longest collatz below 1000: 871 length 179 peak 190996 hits 998
--  OUTPUT: p( 1) = 1 e.g. 1
--  OUTPUT: p( 2) = 2 e.g. 2
--  OUTPUT: p( 3) = 3 e.g. 3
--  OUTPUT: p( 4) = 5 e.g. 4
--  OUTPUT: p( 5) = 7 e.g. 5
--  OUTPUT: p( 6) = 11 e.g. 6
--  OUTPUT: p( 7) = 15 e.g. 7
--  OUTPUT: p( 8) = 22 e.g. 8
--  OUTPUT: p( 40) = 37338
--  OUTPUT: p(7,3) example: 3 + 3 + 1
--  OUTPUT: fib 90 = 2880067194370816120 recomputed 41
