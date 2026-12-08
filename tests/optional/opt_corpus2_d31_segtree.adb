--  Corpus 2 (tools/review7/c/src/d31_segtree.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  SWITCHES: -gnatwJ
--  Segment tree over an index range built as a recursive optional tree
--  (each node covers Lo .. Hi, children cover the halves): point update via
--  in out recursion, range sum / range min queries, lazy range add with
--  propagation pushed into children, and an interval list of booked
--  ranges kept as an optional sorted list with overlap detection.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D31_Segtree is

   type Seg is record
      Lo, Hi : Integer;
      Sum    : Long_Integer := 0;
      Min    : Long_Integer := 0;
      Lazy   : Long_Integer := 0;
      Left   : null or Seg;
      Right  : null or Seg;
   end record;

   subtype Seg_Tree is null or Seg;

   type Value_Array is array (Positive range <>) of Long_Integer;

   function Build (A : Value_Array; Lo, Hi : Integer) return Seg is
   begin
      if Lo = Hi then
         return Seg'(Lo => Lo, Hi => Hi, Sum => A (Lo), Min => A (Lo),
                     others => <>);
      end if;
      declare
         Mid : constant Integer := (Lo + Hi) / 2;
         L   : constant Seg := Build (A, Lo, Mid);
         R   : constant Seg := Build (A, Mid + 1, Hi);
      begin
         return Seg'(Lo => Lo, Hi => Hi, Sum => L.Sum + R.Sum,
                     Min => Long_Integer'Min (L.Min, R.Min), Lazy => 0,
                     Left => L, Right => R);
      end;
   end Build;

   procedure Apply (S : in out Seg; Delta_V : Long_Integer) is
   begin
      S.Sum := S.Sum + Delta_V * Long_Integer (S.Hi - S.Lo + 1);
      S.Min := S.Min + Delta_V;
      S.Lazy := S.Lazy + Delta_V;
   end Apply;

   procedure Push (S : in out Seg) is
   begin
      if S.Lazy /= 0 and then S.Left /= null then
         Apply (S.Left, S.Lazy);
         Apply (S.Right, S.Lazy);
         S.Lazy := 0;
      end if;
   end Push;

   procedure Pull (S : in out Seg) is
   begin
      S.Sum := S.Left.Sum + S.Right.Sum;
      S.Min := Long_Integer'Min (S.Left.Min, S.Right.Min);
   end Pull;

   procedure Range_Add (S : in out Seg; Lo, Hi : Integer; D : Long_Integer) is
   begin
      if Hi < S.Lo or else Lo > S.Hi then
         return;
      elsif Lo <= S.Lo and then S.Hi <= Hi then
         Apply (S, D);
      else
         Push (S);
         Range_Add (S.Left, Lo, Hi, D);
         Range_Add (S.Right, Lo, Hi, D);
         Pull (S);
      end if;
   end Range_Add;

   procedure Set (S : in out Seg; I : Integer; V : Long_Integer) is
   begin
      if S.Lo = S.Hi then
         S.Sum := V;
         S.Min := V;
         S.Lazy := 0;
         return;
      end if;
      Push (S);
      if I <= S.Left.Hi then
         Set (S.Left, I, V);
      else
         Set (S.Right, I, V);
      end if;
      Pull (S);
   end Set;

   function Sum (S : Seg_Tree; Lo, Hi : Integer; Pending : Long_Integer := 0)
     return Long_Integer
   is
   begin
      if S = null or else Hi < S.Lo or else Lo > S.Hi then
         return 0;
      elsif Lo <= S.Lo and then S.Hi <= Hi then
         return S.Sum + Pending * Long_Integer (S.Hi - S.Lo + 1);
      else
         return Sum (S.Left, Lo, Hi, Pending + S.Lazy)
              + Sum (S.Right, Lo, Hi, Pending + S.Lazy);
      end if;
   end Sum;

   function Min (S : Seg_Tree; Lo, Hi : Integer; Pending : Long_Integer := 0)
     return Long_Integer
   is
   begin
      if S = null or else Hi < S.Lo or else Lo > S.Hi then
         return Long_Integer'Last;
      elsif Lo <= S.Lo and then S.Hi <= Hi then
         return S.Min + Pending;
      else
         return Long_Integer'Min (Min (S.Left, Lo, Hi, Pending + S.Lazy),
                                  Min (S.Right, Lo, Hi, Pending + S.Lazy));
      end if;
   end Min;

   --  Brute-force reference
   N   : constant := 64;
   Ref : Value_Array (1 .. N);
   T   : Seg_Tree;

   function Ref_Sum (Lo, Hi : Integer) return Long_Integer is
      R : Long_Integer := 0;
   begin
      for I in Lo .. Hi loop
         R := R + Ref (I);
      end loop;
      return R;
   end Ref_Sum;

   function Ref_Min (Lo, Hi : Integer) return Long_Integer is
     ([for I in Lo .. Hi => Ref (I)]'Reduce (Long_Integer'Min, Long_Integer'Last));

   --  Booked intervals
   type Booking is record
      From, To : Integer;
      Next     : null or Booking;
   end record;
   subtype Bookings is null or Booking;

   function Overlaps (B : Bookings; From, To : Integer) return Boolean is
     (B /= null
      and then ((From <= B.To and then B.From <= To)
                or else Overlaps (B.Next, From, To)));

   procedure Book (B : in out Bookings; From, To : Integer; Ok : out Boolean) is
   begin
      if B = null or else To < B.From then
         Ok := not Overlaps (B, From, To);
         if Ok then
            B := Booking'(From, To, B);
         end if;
      elsif From > B.To then
         Book (B.Next, From, To, Ok);
      else
         Ok := False;
      end if;
   end Book;

   Errors : Natural := 0;
   Seed   : Natural := 7;
   function Rand (M : Positive) return Natural is
   begin
      Seed := (Seed * 75 + 74) mod 65537;
      return Seed mod M;
   end Rand;
   Bk   : Bookings;
   Ok   : Boolean;
   Nb   : Natural := 0;
begin
   for I in Ref'Range loop
      Ref (I) := Long_Integer ((I * 31) mod 17) - 5;
   end loop;
   T := Build (Ref, 1, N);
   for Step in 1 .. 300 loop
      declare
         A : constant Integer := 1 + Rand (N);
         B : constant Integer := 1 + Rand (N);
         Lo : constant Integer := Integer'Min (A, B);
         Hi : constant Integer := Integer'Max (A, B);
      begin
         case Step mod 3 is
            when 0 =>
               Range_Add (T, Lo, Hi, Long_Integer (Rand (11)) - 5);
               declare
                  D : constant Long_Integer := Sum (T, Lo, Lo) - Ref (Lo);
               begin
                  for I in Lo .. Hi loop
                     Ref (I) := Ref (I) + D;
                  end loop;
               end;
            when 1 =>
               Set (T, Lo, Long_Integer (Rand (100)));
               Ref (Lo) := Sum (T, Lo, Lo);
            when others =>
               if Sum (T, Lo, Hi) /= Ref_Sum (Lo, Hi)
                 or else Min (T, Lo, Hi) /= Ref_Min (Lo, Hi)
               then
                  Errors := Errors + 1;
               end if;
         end case;
      end;
   end loop;
   Put_Line ("segment tree mismatches:" & Errors'Image
             & " total" & Sum (T, 1, N)'Image & " ref" & Ref_Sum (1, N)'Image
             & " min" & Min (T, 1, N)'Image);

   for I in 1 .. 60 loop
      declare
         F : constant Integer := Rand (500);
      begin
         Book (Bk, F, F + Rand (20), Ok);
         if Ok then
            Nb := Nb + 1;
         end if;
      end;
   end loop;
   declare
      Cur    : Bookings := Bk;
      Sorted : Boolean := True;
      Count  : Natural := 0;
   begin
      while Cur /= null loop
         Count := Count + 1;
         if Cur.Next /= null and then Cur.Next.From <= Cur.To then
            Sorted := False;
         end if;
         Cur := Cur.Next;
      end loop;
      Put_Line ("booked" & Nb'Image & " listed" & Count'Image
                & " disjoint " & Sorted'Image);
   end;
   T := null;
   Bk := null;
end Opt_Corpus2_D31_Segtree;


--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: segment tree mismatches: 0 total 3045 ref 3045 min-1
--  OUTPUT: booked 24 listed 24 disjoint TRUE

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: segment tree mismatches: 0 total 3045 ref 3045 min-1
--  OUTPUT: booked 24 listed 24 disjoint TRUE

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: segment tree mismatches: 0 total 3045 ref 3045 min-1
--  OUTPUT: booked 24 listed 24 disjoint TRUE

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: segment tree mismatches: 0 total 3045 ref 3045 min-1
--  OUTPUT: booked 24 listed 24 disjoint TRUE
