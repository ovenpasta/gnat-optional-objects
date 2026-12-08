--  Non-interference corpus (review6/corpus/src/c04_hash.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Hash table as an array of optional chains, keys are wrapped strings
--  (discriminated record). Insert, lookup, update in place through a
--  procedure taking the value by reference, remove, rehash into a larger
--  table, statistics with quantified and reduction expressions.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C04_Hash is

   type Key_Str (Len : Natural) is record
      S : String (1 .. Len);
   end record;

   type Entry_Rec;

   type Entry_Rec is record
      Key   : null or Key_Str;
      Value : Integer;
      Next  : null or Entry_Rec;
   end record;

   subtype Bucket is null or Entry_Rec;
   type Table is array (Natural range <>) of Bucket;

   function Hash (S : String; Size : Positive) return Natural is
      H : Natural := 7;
   begin
      for C of S loop
         H := (H * 31 + Character'Pos (C)) mod 100_003;
      end loop;
      return H mod Size;
   end Hash;

   procedure Insert (B : in out Bucket; K : String; V : Integer) is
   begin
      if B = null then
         B := Entry_Rec'(Key => Key_Str'(K'Length, K), Value => V,
                         Next => null);
      elsif B.Key.S = K then
         B.Value := V;
      else
         Insert (B.Next, K, V);
      end if;
   end Insert;

   procedure Put (T : in out Table; K : String; V : Integer) is
   begin
      Insert (T (Hash (K, T'Length)), K, V);
   end Put;

   function Find (B : Bucket; K : String) return Bucket is
     (if B = null then null
      elsif B.Key.S = K then B
      else Find (B.Next, K));

   function Get (T : Table; K : String; Default : Integer := -1)
     return Integer
   is
      E : constant Bucket := Find (T (Hash (K, T'Length)), K);
   begin
      return (if E = null then Default else E.Value);
   end Get;

   procedure Add_To (V : in out Integer; D : Integer) is
   begin
      V := V + D;
   end Add_To;

   procedure Increment (B : in out Bucket; K : String) is
   begin
      if B = null then
         Insert (B, K, 1);
      elsif B.Key.S = K then
         Add_To (B.Value, 1);
      else
         Increment (B.Next, K);
      end if;
   end Increment;

   procedure Remove (B : in out Bucket; K : String) is
   begin
      if B = null then
         null;
      elsif B.Key.S = K then
         B := B.Next;
      else
         Remove (B.Next, K);
      end if;
   end Remove;

   function Chain_Length (B : Bucket) return Natural is
     (if B = null then 0 else 1 + Chain_Length (B.Next));

   procedure Rehash (From : Table; To : in out Table) is
      Cur : Bucket;
   begin
      for B of From loop
         Cur := B;
         while Cur /= null loop
            Put (To, Cur.Key.S, Cur.Value);
            Cur := Cur.Next;
         end loop;
      end loop;
   end Rehash;

   Words : constant String :=
     "the quick brown fox jumps over the lazy dog the end fox";
   Small : Table (0 .. 2);
   Large : Table (0 .. 10);
   First : Positive := Words'First;
begin
   for I in Words'Range loop
      if Words (I) = ' ' or else I = Words'Last then
         declare
            W : constant String :=
              Words (First .. (if I = Words'Last then I else I - 1));
         begin
            Increment (Small (Hash (W, Small'Length)), W);
         end;
         First := I + 1;
      end if;
   end loop;
   Put_Line ("the:" & Get (Small, "the")'Image & " fox:"
             & Get (Small, "fox")'Image & " cat:" & Get (Small, "cat")'Image);
   Put_Line ("chains:" & Chain_Length (Small (0))'Image
             & Chain_Length (Small (1))'Image
             & Chain_Length (Small (2))'Image);
   Put_Line ("total:" & Natural'Image
     ([for B of Small => Chain_Length (B)]'Reduce ("+", 0)));
   Remove (Small (Hash ("the", 3)), "the");
   Remove (Small (Hash ("dog", 3)), "dog");
   Put (Small, "fox", 10);
   Rehash (Small, Large);
   Small := (others => null);
   Put_Line ("after rehash fox:" & Get (Large, "fox")'Image
             & " the:" & Get (Large, "the")'Image
             & " lazy:" & Get (Large, "lazy")'Image);
   Put_Line ("all chains short: "
             & Boolean'Image (for all B of Large => Chain_Length (B) <= 3));
   Put_Line ("some empty: "
             & Boolean'Image (for some B of Large => B = null));
   for B of Large loop
      if B /= null then
         Add_To (B.Value, 1000);
      end if;
   end loop;
   Put_Line ("bumped quick:" & Get (Large, "quick")'Image);
   for I in Large'Range loop
      if I mod 2 = 0 then
         Large (I) := null;
      end if;
   end loop;
   Put_Line ("left:" & Natural'Image
     ([for B of Large => Chain_Length (B)]'Reduce ("+", 0)));
end Opt_Corpus_C04_Hash;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: the: 3 fox: 2 cat:-1
--  OUTPUT: chains: 4 3 2
--  OUTPUT: total: 9
--  OUTPUT: after rehash fox: 10 the:-1 lazy: 1
--  OUTPUT: all chains short: TRUE
--  OUTPUT: some empty: TRUE
--  OUTPUT: bumped quick: 1001
--  OUTPUT: left: 2

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: the: 3 fox: 2 cat:-1
--  OUTPUT: chains: 4 3 2
--  OUTPUT: total: 9
--  OUTPUT: after rehash fox: 10 the:-1 lazy: 1
--  OUTPUT: all chains short: TRUE
--  OUTPUT: some empty: TRUE
--  OUTPUT: bumped quick: 1001
--  OUTPUT: left: 2

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: the: 3 fox: 2 cat:-1
--  OUTPUT: chains: 4 3 2
--  OUTPUT: total: 9
--  OUTPUT: after rehash fox: 10 the:-1 lazy: 1
--  OUTPUT: all chains short: TRUE
--  OUTPUT: some empty: TRUE
--  OUTPUT: bumped quick: 1001
--  OUTPUT: left: 2

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: the: 3 fox: 2 cat:-1
--  OUTPUT: chains: 4 3 2
--  OUTPUT: total: 9
--  OUTPUT: after rehash fox: 10 the:-1 lazy: 1
--  OUTPUT: all chains short: TRUE
--  OUTPUT: some empty: TRUE
--  OUTPUT: bumped quick: 1001
--  OUTPUT: left: 2
