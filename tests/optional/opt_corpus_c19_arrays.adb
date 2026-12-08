--  Non-interference corpus (review6/corpus/src/c19_arrays.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Optional arrays: `null or Arr` objects iterated with for E of, updated
--  in place, passed (whole or slices) to subprograms by reference,
--  replaced by functions of themselves (X := F (X)), reduction and
--  quantified expressions over them and over array parts of optional
--  records, a histogram stored as an optional array in a record.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C19_Arrays is

   type Arr is array (Positive range <>) of Integer;
   subtype Opt_Arr is null or Arr;

   type Stats is record
      Samples : Opt_Arr;
      Histo   : Opt_Arr;
      Label   : Character;
   end record;

   function Squares (N : Natural) return Opt_Arr is
     (if N = 0 then null else Opt_Arr'(Arr'[for I in 1 .. N => I * I]));

   function Reversed (A : Opt_Arr) return Opt_Arr is
     (if A = null then null
      else Arr'[for I in A'Range => A (A'Last - I + A'First)]);

   function Filter_Even (A : Arr) return Opt_Arr is
      Count : constant Natural := [for E of A => (if E mod 2 = 0 then 1 else 0)]'Reduce ("+", 0);
      R     : Arr (1 .. Count);
      J     : Natural := 0;
   begin
      if Count = 0 then
         return null;
      end if;
      for E of A loop
         if E mod 2 = 0 then
            J := J + 1;
            R (J) := E;
         end if;
      end loop;
      return R;
   end Filter_Even;

   procedure Scale (A : in out Arr; F : Integer) is
   begin
      for E of A loop
         E := E * F;
      end loop;
   end Scale;

   procedure Fill_Histo (S : in out Stats; Buckets : Positive) is
   begin
      S.Histo := Arr'(1 .. Buckets => 0);
      for E of S.Samples loop
         S.Histo (1 + (abs E) mod Buckets) := S.Histo (1 + (abs E) mod Buckets) + 1;
      end loop;
   end Fill_Histo;

   function Arr_Image (A : Arr) return String is
     (if A'Length = 0 then ""
      else A (A'First)'Image & Arr_Image (A (A'First + 1 .. A'Last)));

   function Image (A : Opt_Arr) return String is
     (if A = null then "null" else Arr_Image (A (A'Range)));

   X  : Opt_Arr;
   S  : null or Stats;
   Total : Integer := 0;
begin
   X := Squares (6);
   Put_Line ("squares:" & Image (X));
   for E of X loop
      E := E - 1;
   end loop;
   Put_Line ("minus one:" & Image (X));
   X := Reversed (X);
   Put_Line ("reversed:" & Image (X));
   X := Filter_Even (X);
   Put_Line ("even:" & Image (X));
   Scale (X, 3);
   Scale (X (2 .. X'Last), -1);
   Put_Line ("scaled:" & Image (X));
   Put_Line ("all /=0: " & Boolean'Image (for all E of X => E /= 0)
             & " some <0: " & Boolean'Image (for some E of X => E < 0)
             & " max:" & Integer'Image ([for E of X => E]'Reduce (Integer'Max, Integer'First)));
   X := Opt_Arr'(X (X'Range) & X (1 .. 1));
   X := Filter_Even (X);
   Put_Line ("X := F (X):" & Image (X) & " len" & X'Length'Image);
   X := Filter_Even (Arr'(1, 3, 5));
   Put_Line ("no evens: " & Image (X));

   S := Stats'(Samples => Squares (9), Histo => null, Label => 's');
   Fill_Histo (S, 4);
   Put_Line ("histo:" & Image (S.Histo));
   for H of S.Histo loop
      Total := Total + H;
      if H = 0 then
         S.Samples := null;   --  releases a sibling, not the iterated part
      end if;
   end loop;
   Put_Line ("total:" & Total'Image & " samples " & Image (S.Samples));
   S.Samples := S.Histo;
   Scale (S.Samples, 10);
   S.Histo := Reversed (S.Samples);
   Put_Line ("samples:" & Image (S.Samples) & " histo:" & Image (S.Histo));
   Put_Line ("sum of parts:" & Integer'Image
     (S.Samples (S.Samples'Range)'Reduce ("+", 0)
      + S.Histo (1 .. 2)'Reduce ("+", 0)));
   Put_Line ("all <= 50: " & Boolean'Image (for all E of S.Histo => E <= 50));
   S.Histo := Filter_Even (S.Histo (S.Histo'Range));
   Put_Line ("filtered histo:" & Image (S.Histo));
   S := null;
end Opt_Corpus_C19_Arrays;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: squares: 1 4 9 16 25 36
--  OUTPUT: minus one: 0 3 8 15 24 35
--  OUTPUT: reversed: 35 24 15 8 3 0
--  OUTPUT: even: 24 8 0
--  OUTPUT: scaled: 72-24 0
--  OUTPUT: all /=0: FALSE some <0: TRUE max: 72
--  OUTPUT: X := F (X): 72-24 0 72 len 4
--  OUTPUT: no evens: null
--  OUTPUT: histo: 4 5 0 0
--  OUTPUT: total: 9 samples null
--  OUTPUT: samples: 40 50 0 0 histo: 0 0 50 40
--  OUTPUT: sum of parts: 90
--  OUTPUT: all <= 50: TRUE
--  OUTPUT: filtered histo: 0 0 50 40

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: squares: 1 4 9 16 25 36
--  OUTPUT: minus one: 0 3 8 15 24 35
--  OUTPUT: reversed: 35 24 15 8 3 0
--  OUTPUT: even: 24 8 0
--  OUTPUT: scaled: 72-24 0
--  OUTPUT: all /=0: FALSE some <0: TRUE max: 72
--  OUTPUT: X := F (X): 72-24 0 72 len 4
--  OUTPUT: no evens: null
--  OUTPUT: histo: 4 5 0 0
--  OUTPUT: total: 9 samples null
--  OUTPUT: samples: 40 50 0 0 histo: 0 0 50 40
--  OUTPUT: sum of parts: 90
--  OUTPUT: all <= 50: TRUE
--  OUTPUT: filtered histo: 0 0 50 40

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: squares: 1 4 9 16 25 36
--  OUTPUT: minus one: 0 3 8 15 24 35
--  OUTPUT: reversed: 35 24 15 8 3 0
--  OUTPUT: even: 24 8 0
--  OUTPUT: scaled: 72-24 0
--  OUTPUT: all /=0: FALSE some <0: TRUE max: 72
--  OUTPUT: X := F (X): 72-24 0 72 len 4
--  OUTPUT: no evens: null
--  OUTPUT: histo: 4 5 0 0
--  OUTPUT: total: 9 samples null
--  OUTPUT: samples: 40 50 0 0 histo: 0 0 50 40
--  OUTPUT: sum of parts: 90
--  OUTPUT: all <= 50: TRUE
--  OUTPUT: filtered histo: 0 0 50 40

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: squares: 1 4 9 16 25 36
--  OUTPUT: minus one: 0 3 8 15 24 35
--  OUTPUT: reversed: 35 24 15 8 3 0
--  OUTPUT: even: 24 8 0
--  OUTPUT: scaled: 72-24 0
--  OUTPUT: all /=0: FALSE some <0: TRUE max: 72
--  OUTPUT: X := F (X): 72-24 0 72 len 4
--  OUTPUT: no evens: null
--  OUTPUT: histo: 4 5 0 0
--  OUTPUT: total: 9 samples null
--  OUTPUT: samples: 40 50 0 0 histo: 0 0 50 40
--  OUTPUT: sum of parts: 90
--  OUTPUT: all <= 50: TRUE
--  OUTPUT: filtered histo: 0 0 50 40
