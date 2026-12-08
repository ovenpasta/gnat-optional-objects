--  Non-interference corpus (review6/corpus/src/c07_matrix.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Sparse matrix as a 2-D array of optional cells; rows also as optional
--  arrays. Loops over parts with `for E of`, element updates in place,
--  reductions and quantified expressions over optional arrays, clearing
--  other rows while iterating one row.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C07_Matrix is

   type Cell is record
      Value : Float;
      Hits  : Natural := 0;
   end record;

   subtype Opt_Cell is null or Cell;

   type Grid is array (1 .. 4, 1 .. 4) of Opt_Cell;

   type Vector is array (Positive range <>) of Integer;
   type Row_Vec is record
      V : Vector (1 .. 5);
   end record;
   type Rows is array (1 .. 3) of null or Row_Vec;

   type Opt_Vector is array (Positive range <>) of Integer;
   V_Opt : null or Opt_Vector;

   G  : Grid;
   R  : Rows;
   S  : Float := 0.0;
   N  : Natural := 0;

   procedure Touch (C : in out Cell; By : Float) is
   begin
      C.Value := C.Value + By;
      C.Hits := C.Hits + 1;
   end Touch;

   procedure Clear_Row (Rs : in out Rows; I : Positive) is
   begin
      Rs (I) := null;
   end Clear_Row;

   function Row_Sum (X : Row_Vec) return Integer is
     (X.V'Reduce ("+", 0));

begin
   for I in G'Range (1) loop
      G (I, I) := Cell'(Value => Float (I), Hits => 0);
      if I < 4 then
         G (I, I + 1) := Cell'(Value => 0.5, Hits => 0);
      end if;
   end loop;
   for C of G loop
      if C /= null then
         Touch (C, 1.0);
         N := N + 1;
      end if;
   end loop;
   for C of G loop
      if C /= null then
         S := S + C.Value;
      end if;
   end loop;
   Put_Line ("cells:" & N'Image & " sum:" & Integer (S)'Image);
   Touch (G (2, 2), 10.0);
   G (3, 3) := G (2, 2);
   G (2, 2) := null;
   Put_Line ("moved:" & Integer (G (3, 3).Value)'Image & G (3, 3).Hits'Image
             & " gone: " & Boolean'Image (G (2, 2) = null));

   for I in R'Range loop
      R (I) := Row_Vec'(V => [for J in 1 .. 5 => I * J]);
   end loop;
   for E of R (2).V loop
      E := E + 1;
   end loop;
   for E of R (1).V loop
      if E > 2 then
         Clear_Row (R, 3);
      end if;
   end loop;
   Put_Line ("row sums:" & Row_Sum (R (1))'Image & Row_Sum (R (2))'Image
             & " row3 null: " & Boolean'Image (R (3) = null));
   Put_Line ("all positive: "
             & Boolean'Image (for all E of R (2).V => E > 0)
             & " some even: "
             & Boolean'Image (for some E of R (1).V => E mod 2 = 0));
   Put_Line ("max:" & Integer'Image (R (2).V'Reduce (Integer'Max, 0)));

   V_Opt := Opt_Vector'(1 .. 6 => 3);
   for E of V_Opt loop
      E := E * 2;
   end loop;
   for I in V_Opt'Range loop
      V_Opt (I) := V_Opt (I) + I;
   end loop;
   N := 0;
   for E of V_Opt loop
      N := N + E;
   end loop;
   Put_Line ("opt vector:" & N'Image & V_Opt'Length'Image
             & Integer'Image ([for E of V_Opt => E]'Reduce ("+", 0))
             & Boolean'Image (for all E of V_Opt => E >= 7));
   V_Opt := Opt_Vector'(V_Opt (2 .. 3) & V_Opt (5 .. 6));
   Put_Line ("sliced:" & V_Opt'Length'Image & V_Opt (V_Opt'First)'Image);
   V_Opt := null;
   G := (others => (others => null));
   R (1) := R (2);
   R (2) := null;
   Put_Line ("final:" & Row_Sum (R (1))'Image);
end Opt_Corpus_C07_Matrix;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: cells: 7 sum: 19
--  OUTPUT: moved: 13 2 gone: TRUE
--  OUTPUT: row sums: 15 35 row3 null: TRUE
--  OUTPUT: all positive: TRUE some even: TRUE
--  OUTPUT: max: 11
--  OUTPUT: opt vector: 57 6 57TRUE
--  OUTPUT: sliced: 4 8
--  OUTPUT: final: 35

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: cells: 7 sum: 19
--  OUTPUT: moved: 13 2 gone: TRUE
--  OUTPUT: row sums: 15 35 row3 null: TRUE
--  OUTPUT: all positive: TRUE some even: TRUE
--  OUTPUT: max: 11
--  OUTPUT: opt vector: 57 6 57TRUE
--  OUTPUT: sliced: 4 8
--  OUTPUT: final: 35

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: cells: 7 sum: 19
--  OUTPUT: moved: 13 2 gone: TRUE
--  OUTPUT: row sums: 15 35 row3 null: TRUE
--  OUTPUT: all positive: TRUE some even: TRUE
--  OUTPUT: max: 11
--  OUTPUT: opt vector: 57 6 57TRUE
--  OUTPUT: sliced: 4 8
--  OUTPUT: final: 35

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: cells: 7 sum: 19
--  OUTPUT: moved: 13 2 gone: TRUE
--  OUTPUT: row sums: 15 35 row3 null: TRUE
--  OUTPUT: all positive: TRUE some even: TRUE
--  OUTPUT: max: 11
--  OUTPUT: opt vector: 57 6 57TRUE
--  OUTPUT: sliced: 4 8
--  OUTPUT: final: 35
