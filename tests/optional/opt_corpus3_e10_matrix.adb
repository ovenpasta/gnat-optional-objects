--  Review 8 corpus program (tools/review8/c/src/e10_matrix.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  A sparse matrix as a 2-D array of optional cells. Each cell has a value
--  and an optional annotation record (with an optional chain of older
--  annotations). Operations: set/get/clear, fill a region, row and column
--  scaling, row swap through a temporary, transpose (into a new matrix and
--  in place for the square case), sparse multiplication, counting,
--  compaction of annotation histories, and printing.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E10_Matrix is

   N : constant := 6;
   subtype Index is Positive range 1 .. N;

   type Annotation is record
      Tag     : Character;
      Version : Natural;
      Older   : null or Annotation;
   end record;

   type Cell is record
      Value : Integer;
      Note  : null or Annotation;
   end record;
   subtype Opt_Cell is null or Cell;

   type Matrix is array (Index, Index) of Opt_Cell;

   type Row is array (Index) of Opt_Cell;

   procedure Set (M : in out Matrix; I, J : Index; V : Integer) is
   begin
      if V = 0 then
         M (I, J) := null;
      elsif M (I, J) = null then
         M (I, J) := Cell'(Value => V, Note => null);
      else
         M (I, J).Value := V;
      end if;
   end Set;

   function Get (M : Matrix; I, J : Index) return Integer is
     (if M (I, J) = null then 0 else M (I, J).Value);

   procedure Annotate (C : in out Opt_Cell; Tag : Character) is
   begin
      if C = null then
         return;
      end if;
      if C.Note = null then
         C.Note := Annotation'(Tag => Tag, Version => 1, Older => null);
      else
         C.Note := Annotation'(Tag => Tag, Version => C.Note.Version + 1,
                               Older => C.Note);
      end if;
   end Annotate;

   function History_Length (A : null or Annotation) return Natural is
     (if A = null then 0 else 1 + History_Length (A.Older));

   procedure Trim_History (A : in out null or Annotation; Keep : Natural) is
   begin
      if A = null then
         return;
      elsif Keep = 0 then
         A := null;
      else
         Trim_History (A.Older, Keep - 1);
      end if;
   end Trim_History;

   function Count (M : Matrix) return Natural is
      R : Natural := 0;
   begin
      for C of M loop
         if C /= null then
            R := R + 1;
         end if;
      end loop;
      return R;
   end Count;

   procedure Fill (M : in out Matrix; I1, I2, J1, J2 : Index; V : Integer) is
   begin
      for I in I1 .. I2 loop
         for J in J1 .. J2 loop
            Set (M, I, J, V);
         end loop;
      end loop;
   end Fill;

   procedure Scale_Row (M : in out Matrix; I : Index; F : Integer) is
   begin
      for J in Index loop
         if M (I, J) /= null then
            if F = 0 then
               M (I, J) := null;
            else
               M (I, J).Value := M (I, J).Value * F;
            end if;
         end if;
      end loop;
   end Scale_Row;

   procedure Scale_Col (M : in out Matrix; J : Index; F : Integer) is
   begin
      for I in Index loop
         Set (M, I, J, Get (M, I, J) * F);
      end loop;
   end Scale_Col;

   function Get_Row (M : Matrix; I : Index) return Row is
      R : Row;
   begin
      for J in Index loop
         R (J) := M (I, J);
      end loop;
      return R;
   end Get_Row;

   procedure Put_Row (M : in out Matrix; I : Index; R : Row) is
   begin
      for J in Index loop
         M (I, J) := R (J);
      end loop;
   end Put_Row;

   procedure Swap_Rows (M : in out Matrix; A, B : Index) is
      Tmp : constant Row := Get_Row (M, A);
   begin
      Put_Row (M, A, Get_Row (M, B));
      Put_Row (M, B, Tmp);
   end Swap_Rows;

   procedure Swap_Cells (X, Y : in out Opt_Cell) is
      T : constant Opt_Cell := X;
   begin
      X := Y;
      Y := T;
   end Swap_Cells;

   procedure Transpose_In_Place (M : in out Matrix) is
   begin
      for I in Index loop
         for J in I + 1 .. N loop
            Swap_Cells (M (I, J), M (J, I));
         end loop;
      end loop;
   end Transpose_In_Place;

   function Transpose (M : Matrix) return Matrix is
      R : Matrix;
   begin
      for I in Index loop
         for J in Index loop
            R (J, I) := M (I, J);
         end loop;
      end loop;
      return R;
   end Transpose;

   function Multiply (A, B : Matrix) return Matrix is
      R : Matrix;
      S : Integer;
   begin
      for I in Index loop
         for J in Index loop
            S := 0;
            for K in Index loop
               if A (I, K) /= null and then B (K, J) /= null then
                  S := S + A (I, K).Value * B (K, J).Value;
               end if;
            end loop;
            Set (R, I, J, S);
         end loop;
      end loop;
      return R;
   end Multiply;

   function Sum_Notes (M : Matrix) return Natural is
      R : Natural := 0;
   begin
      for I in Index loop
         for J in Index loop
            if M (I, J) /= null then
               R := R + History_Length (M (I, J).Note);
            end if;
         end loop;
      end loop;
      return R;
   end Sum_Notes;

   procedure Print (M : Matrix; Title : String) is
   begin
      Put_Line (Title & " (" & Count (M)'Image & " cells," &
                Sum_Notes (M)'Image & " notes)");
      for I in Index loop
         Put ("  ");
         for J in Index loop
            if M (I, J) = null then
               Put ("    .");
            else
               declare
                  Img : constant String := M (I, J).Value'Image;
               begin
                  Put ((1 .. 4 - Img'Length + 1 => ' ') & Img);
               end;
               if M (I, J).Note /= null then
                  Put (M (I, J).Note.Tag);
               else
                  Put (' ');
               end if;
            end if;
         end loop;
         New_Line;
      end loop;
   end Print;

   A, B, C : Matrix;
   Id      : Matrix;
begin
   for I in Index loop
      Set (Id, I, I, 1);
      for J in Index loop
         if (I + J) mod 3 = 0 then
            Set (A, I, J, I * 10 + J);
         end if;
         if I = J or else I + 1 = J then
            Set (B, I, J, I - J + 2);
         end if;
      end loop;
   end loop;
   Print (A, "A");
   Print (B, "B");

   for I in Index loop
      Annotate (A (I, 3 - (I mod 3)), 'a');
   end loop;
   Annotate (A (1, 2), 'b');
   Annotate (A (1, 2), 'c');
   Annotate (A (1, 2), 'd');
   Print (A, "A annotated");

   C := Multiply (A, Id);
   Put_Line ("A*I = A: " & Boolean'Image (C = A));
   C := Multiply (A, B);
   Print (C, "A*B");

   Swap_Rows (A, 1, 6);
   Print (A, "A rows 1,6 swapped");
   Transpose_In_Place (A);
   Print (A, "A transposed in place");
   Put_Line ("transpose twice = id: " &
             Boolean'Image (Transpose (Transpose (A)) = A));
   A := Transpose (A);

   Scale_Row (A, 2, -1);
   Scale_Col (A, 3, 2);
   Scale_Row (A, 4, 0);
   Fill (A, 5, 6, 5, 6, 7);
   Print (A, "A scaled/filled");

   for I in Index loop
      for J in Index loop
         if A (I, J) /= null then
            Trim_History (A (I, J).Note, 1);
         end if;
      end loop;
   end loop;
   Print (A, "A trimmed");

   declare
      Saved : constant Matrix := A;
   begin
      Fill (A, 1, N, 1, N, 0);
      Print (A, "A cleared");
      A := Saved;
      Print (A, "A restored");
   end;

   B := A;
   Set (B, 1, 1, 99);
   Annotate (B (1, 1), 'z');
   Put_Line ("A(1,1)=" & Get (A, 1, 1)'Image & " B(1,1)=" &
             Get (B, 1, 1)'Image & " equal: " & Boolean'Image (A = B));
end Opt_Corpus3_E10_Matrix;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: A ( 12 cells, 0 notes)
--  OUTPUT:       .   12     .    .   15     .
--  OUTPUT:      21     .    .   24     .    .
--  OUTPUT:       .    .   33     .    .   36 
--  OUTPUT:       .   42     .    .   45     .
--  OUTPUT:      51     .    .   54     .    .
--  OUTPUT:       .    .   63     .    .   66 
--  OUTPUT: B ( 11 cells, 0 notes)
--  OUTPUT:       2     1     .    .    .    .
--  OUTPUT:       .    2     1     .    .    .
--  OUTPUT:       .    .    2     1     .    .
--  OUTPUT:       .    .    .    2     1     .
--  OUTPUT:       .    .    .    .    2     1 
--  OUTPUT:       .    .    .    .    .    2 
--  OUTPUT: A annotated ( 12 cells, 9 notes)
--  OUTPUT:       .   12d    .    .   15     .
--  OUTPUT:      21a    .    .   24     .    .
--  OUTPUT:       .    .   33a    .    .   36 
--  OUTPUT:       .   42a    .    .   45     .
--  OUTPUT:      51a    .    .   54     .    .
--  OUTPUT:       .    .   63a    .    .   66 
--  OUTPUT: A*I = A: FALSE
--  OUTPUT: A*B ( 22 cells, 0 notes)
--  OUTPUT:       .   24    12     .   30    15 
--  OUTPUT:      42    21     .   48    24     .
--  OUTPUT:       .    .   66    33     .   72 
--  OUTPUT:       .   84    42     .   90    45 
--  OUTPUT:     102    51     .  108    54     .
--  OUTPUT:       .    .  126    63     .  132 
--  OUTPUT: A rows 1,6 swapped ( 12 cells, 9 notes)
--  OUTPUT:       .    .   63a    .    .   66 
--  OUTPUT:      21a    .    .   24     .    .
--  OUTPUT:       .    .   33a    .    .   36 
--  OUTPUT:       .   42a    .    .   45     .
--  OUTPUT:      51a    .    .   54     .    .
--  OUTPUT:       .   12d    .    .   15     .
--  OUTPUT: A transposed in place ( 12 cells, 9 notes)
--  OUTPUT:       .   21a    .    .   51a    .
--  OUTPUT:       .    .    .   42a    .   12d
--  OUTPUT:      63a    .   33a    .    .    .
--  OUTPUT:       .   24     .    .   54     .
--  OUTPUT:       .    .    .   45     .   15 
--  OUTPUT:      66     .   36     .    .    .
--  OUTPUT: transpose twice = id: TRUE
--  OUTPUT: A scaled/filled ( 13 cells, 8 notes)
--  OUTPUT:       .    .  126a    .    .   66 
--  OUTPUT:     -21a    .    .  -24     .    .
--  OUTPUT:       .    .   66a    .    .   36 
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:      51a    .    .   54     7     7 
--  OUTPUT:       .   12d    .    .    7     7 
--  OUTPUT: A trimmed ( 13 cells, 5 notes)
--  OUTPUT:       .    .  126a    .    .   66 
--  OUTPUT:     -21a    .    .  -24     .    .
--  OUTPUT:       .    .   66a    .    .   36 
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:      51a    .    .   54     7     7 
--  OUTPUT:       .   12d    .    .    7     7 
--  OUTPUT: A cleared ( 0 cells, 0 notes)
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT: A restored ( 13 cells, 5 notes)
--  OUTPUT:       .    .  126a    .    .   66 
--  OUTPUT:     -21a    .    .  -24     .    .
--  OUTPUT:       .    .   66a    .    .   36 
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:      51a    .    .   54     7     7 
--  OUTPUT:       .   12d    .    .    7     7 
--  OUTPUT: A(1,1)= 0 B(1,1)= 99 equal: FALSE

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: A ( 12 cells, 0 notes)
--  OUTPUT:       .   12     .    .   15     .
--  OUTPUT:      21     .    .   24     .    .
--  OUTPUT:       .    .   33     .    .   36 
--  OUTPUT:       .   42     .    .   45     .
--  OUTPUT:      51     .    .   54     .    .
--  OUTPUT:       .    .   63     .    .   66 
--  OUTPUT: B ( 11 cells, 0 notes)
--  OUTPUT:       2     1     .    .    .    .
--  OUTPUT:       .    2     1     .    .    .
--  OUTPUT:       .    .    2     1     .    .
--  OUTPUT:       .    .    .    2     1     .
--  OUTPUT:       .    .    .    .    2     1 
--  OUTPUT:       .    .    .    .    .    2 
--  OUTPUT: A annotated ( 12 cells, 9 notes)
--  OUTPUT:       .   12d    .    .   15     .
--  OUTPUT:      21a    .    .   24     .    .
--  OUTPUT:       .    .   33a    .    .   36 
--  OUTPUT:       .   42a    .    .   45     .
--  OUTPUT:      51a    .    .   54     .    .
--  OUTPUT:       .    .   63a    .    .   66 
--  OUTPUT: A*I = A: FALSE
--  OUTPUT: A*B ( 22 cells, 0 notes)
--  OUTPUT:       .   24    12     .   30    15 
--  OUTPUT:      42    21     .   48    24     .
--  OUTPUT:       .    .   66    33     .   72 
--  OUTPUT:       .   84    42     .   90    45 
--  OUTPUT:     102    51     .  108    54     .
--  OUTPUT:       .    .  126    63     .  132 
--  OUTPUT: A rows 1,6 swapped ( 12 cells, 9 notes)
--  OUTPUT:       .    .   63a    .    .   66 
--  OUTPUT:      21a    .    .   24     .    .
--  OUTPUT:       .    .   33a    .    .   36 
--  OUTPUT:       .   42a    .    .   45     .
--  OUTPUT:      51a    .    .   54     .    .
--  OUTPUT:       .   12d    .    .   15     .
--  OUTPUT: A transposed in place ( 12 cells, 9 notes)
--  OUTPUT:       .   21a    .    .   51a    .
--  OUTPUT:       .    .    .   42a    .   12d
--  OUTPUT:      63a    .   33a    .    .    .
--  OUTPUT:       .   24     .    .   54     .
--  OUTPUT:       .    .    .   45     .   15 
--  OUTPUT:      66     .   36     .    .    .
--  OUTPUT: transpose twice = id: TRUE
--  OUTPUT: A scaled/filled ( 13 cells, 8 notes)
--  OUTPUT:       .    .  126a    .    .   66 
--  OUTPUT:     -21a    .    .  -24     .    .
--  OUTPUT:       .    .   66a    .    .   36 
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:      51a    .    .   54     7     7 
--  OUTPUT:       .   12d    .    .    7     7 
--  OUTPUT: A trimmed ( 13 cells, 5 notes)
--  OUTPUT:       .    .  126a    .    .   66 
--  OUTPUT:     -21a    .    .  -24     .    .
--  OUTPUT:       .    .   66a    .    .   36 
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:      51a    .    .   54     7     7 
--  OUTPUT:       .   12d    .    .    7     7 
--  OUTPUT: A cleared ( 0 cells, 0 notes)
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT: A restored ( 13 cells, 5 notes)
--  OUTPUT:       .    .  126a    .    .   66 
--  OUTPUT:     -21a    .    .  -24     .    .
--  OUTPUT:       .    .   66a    .    .   36 
--  OUTPUT:       .    .    .    .    .    .
--  OUTPUT:      51a    .    .   54     7     7 
--  OUTPUT:       .   12d    .    .    7     7 
--  OUTPUT: A(1,1)= 0 B(1,1)= 99 equal: FALSE
