--  Corpus 2 (tools/review7/c/src/d25_sparse.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Sparse matrices: each row is an optional sorted list of (column, value)
--  entries, a matrix is an array of null or Entry_Node (one list per row).
--  Set/get with insertion and deletion of zero entries, addition,
--  transposition, multiplication, matrix-vector product, scaling rows in
--  place, row swaps, identity and equality checks.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D25_Sparse is

   N : constant := 6;
   subtype Index is Positive range 1 .. N;

   type Entry_Node is record
      Col  : Index;
      Val  : Integer;
      Next : null or Entry_Node;
   end record;
   subtype Row is null or Entry_Node;

   type Matrix is array (Index) of null or Entry_Node;
   type Vector is array (Index) of Integer;

   procedure Set_In_Row (R : in out Row; C : Index; V : Integer) is
   begin
      if R = null or else C < R.Col then
         if V /= 0 then
            R := Entry_Node'(C, V, R);
         end if;
      elsif C = R.Col then
         if V = 0 then
            R := R.Next;
         else
            R.Val := V;
         end if;
      else
         Set_In_Row (R.Next, C, V);
      end if;
   end Set_In_Row;

   procedure Set (M : in out Matrix; I, J : Index; V : Integer) is
   begin
      Set_In_Row (M (I), J, V);
   end Set;

   function Get_In_Row (R : Row; C : Index) return Integer is
     (if R = null or else R.Col > C then 0
      elsif R.Col = C then R.Val
      else Get_In_Row (R.Next, C));

   function Get (M : Matrix; I, J : Index) return Integer is
     (Get_In_Row (M (I), J));

   function Add_Rows (A, B : Row) return Row is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif A.Col < B.Col then
         return Entry_Node'(A.Col, A.Val, Add_Rows (A.Next, B));
      elsif B.Col < A.Col then
         return Entry_Node'(B.Col, B.Val, Add_Rows (A, B.Next));
      elsif A.Val + B.Val = 0 then
         return Add_Rows (A.Next, B.Next);
      else
         return Entry_Node'(A.Col, A.Val + B.Val, Add_Rows (A.Next, B.Next));
      end if;
   end Add_Rows;

   function "+" (A, B : Matrix) return Matrix is
     ([for I in Index => Add_Rows (A (I), B (I))]);

   function Transpose (A : Matrix) return Matrix is
      T : Matrix;
   begin
      for I in reverse Index loop
         declare
            Cur : Row := A (I);
         begin
            while Cur /= null loop
               --  rows are visited in reverse, so prepending keeps order
               T (Cur.Col) := Entry_Node'(I, Cur.Val, T (Cur.Col));
               Cur := Cur.Next;
            end loop;
         end;
      end loop;
      return T;
   end Transpose;

   function "*" (A, B : Matrix) return Matrix is
      Bt : constant Matrix := Transpose (B);
      C  : Matrix;
      function Dot (X, Y : Row) return Integer is
        (if X = null or else Y = null then 0
         elsif X.Col = Y.Col then X.Val * Y.Val + Dot (X.Next, Y.Next)
         elsif X.Col < Y.Col then Dot (X.Next, Y)
         else Dot (X, Y.Next));
   begin
      for I in Index loop
         for J in Index loop
            Set (C, I, J, Dot (A (I), Bt (J)));
         end loop;
      end loop;
      return C;
   end "*";

   function "*" (A : Matrix; X : Vector) return Vector is
      R : Vector := [others => 0];
   begin
      for I in Index loop
         declare
            Cur : Row := A (I);
         begin
            while Cur /= null loop
               R (I) := R (I) + Cur.Val * X (Cur.Col);
               Cur := Cur.Next;
            end loop;
         end;
      end loop;
      return R;
   end "*";

   procedure Scale (R : in out Row; F : Integer) is
   begin
      if R /= null then
         R.Val := R.Val * F;
         Scale (R.Next, F);
      end if;
   end Scale;

   function Nonzeros (M : Matrix) return Natural is
      function Len (R : Row) return Natural is
        (if R = null then 0 else 1 + Len (R.Next));
   begin
      return S : Natural := 0 do
         for R of M loop
            S := S + Len (R);
         end loop;
      end return;
   end Nonzeros;

   function Identity return Matrix is
     ([for I in Index => Entry_Node'(I, 1, null)]);

   procedure Print (Title : String; M : Matrix) is
   begin
      Put_Line (Title & " (nnz" & Nonzeros (M)'Image & ")");
      for I in Index loop
         for J in Index loop
            Put (Get (M, I, J)'Image);
         end loop;
         New_Line;
      end loop;
   end Print;

   A, B, C : Matrix;
   X : constant Vector := [1, 2, 3, 4, 5, 6];
   Y : Vector;
begin
   for I in Index loop
      Set (A, I, I, 2);
      if I < N then
         Set (A, I, I + 1, -1);
         Set (A, I + 1, I, -1);
      end if;
   end loop;
   Set (B, 1, 6, 7);
   Set (B, 3, 3, -2);
   Set (B, 6, 1, 1);
   Set (B, 2, 2, 5);
   Set (B, 2, 2, 0);              --  deletes the entry
   Print ("A", A);
   Print ("B", B);
   C := A + B;
   Print ("A+B", C);
   Print ("A*B", A * B);
   Print ("(A*B)^T = B^T*A^T: "
          & Boolean'Image (Transpose (A * B) = Transpose (B) * Transpose (A)), C);
   Put_Line ("A*I = A: " & Boolean'Image (A * Identity = A));
   Y := A * X;
   Put ("A*x:");
   for V of Y loop
      Put (V'Image);
   end loop;
   New_Line;

   Scale (C (2), 10);
   declare
      Tmp : constant Row := C (1);
   begin
      C (1) := C (6);
      C (6) := Tmp;
   end;
   C (4) := C (4).Next;            --  drop first entry of row 4
   C (5).Next.Next := null;        --  truncate row 5
   Print ("edited", C);
   C := C + C;
   Set (C, 3, 3, 0);
   Print ("doubled", C);
   A := [others => null];
   B := A;
   Put_Line ("empty nnz" & Nonzeros (B)'Image);
end Opt_Corpus2_D25_Sparse;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: A (nnz 16)
--  OUTPUT:  2-1 0 0 0 0
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 2-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  0 0 0 0-1 2
--  OUTPUT: B (nnz 3)
--  OUTPUT:  0 0 0 0 0 7
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0-2 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  1 0 0 0 0 0
--  OUTPUT: A+B (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*B (nnz 7)
--  OUTPUT:  0 0 0 0 0 14
--  OUTPUT:  0 0 2 0 0-7
--  OUTPUT:  0 0-4 0 0 0
--  OUTPUT:  0 0 2 0 0 0
--  OUTPUT: -1 0 0 0 0 0
--  OUTPUT:  2 0 0 0 0 0
--  OUTPUT: (A*B)^T = B^T*A^T: TRUE (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*I = A: TRUE
--  OUTPUT: A*x: 0 0 0 0 0 7
--  OUTPUT: edited (nnz 15)
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: -10 20-10 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0 0 2-1 0
--  OUTPUT:  0 0 0-1 2 0
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: doubled (nnz 15)
--  OUTPUT:  2 0 0 0-2 4
--  OUTPUT: -20 40-20 0 0 0
--  OUTPUT:  0-2 0-2 0 0
--  OUTPUT:  0 0 0 4-2 0
--  OUTPUT:  0 0 0-2 4 0
--  OUTPUT:  4-2 0 0 0 14
--  OUTPUT: empty nnz 0

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: A (nnz 16)
--  OUTPUT:  2-1 0 0 0 0
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 2-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  0 0 0 0-1 2
--  OUTPUT: B (nnz 3)
--  OUTPUT:  0 0 0 0 0 7
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0-2 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  1 0 0 0 0 0
--  OUTPUT: A+B (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*B (nnz 7)
--  OUTPUT:  0 0 0 0 0 14
--  OUTPUT:  0 0 2 0 0-7
--  OUTPUT:  0 0-4 0 0 0
--  OUTPUT:  0 0 2 0 0 0
--  OUTPUT: -1 0 0 0 0 0
--  OUTPUT:  2 0 0 0 0 0
--  OUTPUT: (A*B)^T = B^T*A^T: TRUE (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*I = A: TRUE
--  OUTPUT: A*x: 0 0 0 0 0 7
--  OUTPUT: edited (nnz 15)
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: -10 20-10 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0 0 2-1 0
--  OUTPUT:  0 0 0-1 2 0
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: doubled (nnz 15)
--  OUTPUT:  2 0 0 0-2 4
--  OUTPUT: -20 40-20 0 0 0
--  OUTPUT:  0-2 0-2 0 0
--  OUTPUT:  0 0 0 4-2 0
--  OUTPUT:  0 0 0-2 4 0
--  OUTPUT:  4-2 0 0 0 14
--  OUTPUT: empty nnz 0

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: A (nnz 16)
--  OUTPUT:  2-1 0 0 0 0
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 2-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  0 0 0 0-1 2
--  OUTPUT: B (nnz 3)
--  OUTPUT:  0 0 0 0 0 7
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0-2 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  1 0 0 0 0 0
--  OUTPUT: A+B (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*B (nnz 7)
--  OUTPUT:  0 0 0 0 0 14
--  OUTPUT:  0 0 2 0 0-7
--  OUTPUT:  0 0-4 0 0 0
--  OUTPUT:  0 0 2 0 0 0
--  OUTPUT: -1 0 0 0 0 0
--  OUTPUT:  2 0 0 0 0 0
--  OUTPUT: (A*B)^T = B^T*A^T: TRUE (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*I = A: TRUE
--  OUTPUT: A*x: 0 0 0 0 0 7
--  OUTPUT: edited (nnz 15)
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: -10 20-10 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0 0 2-1 0
--  OUTPUT:  0 0 0-1 2 0
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: doubled (nnz 15)
--  OUTPUT:  2 0 0 0-2 4
--  OUTPUT: -20 40-20 0 0 0
--  OUTPUT:  0-2 0-2 0 0
--  OUTPUT:  0 0 0 4-2 0
--  OUTPUT:  0 0 0-2 4 0
--  OUTPUT:  4-2 0 0 0 14
--  OUTPUT: empty nnz 0

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: A (nnz 16)
--  OUTPUT:  2-1 0 0 0 0
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 2-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  0 0 0 0-1 2
--  OUTPUT: B (nnz 3)
--  OUTPUT:  0 0 0 0 0 7
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0-2 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  0 0 0 0 0 0
--  OUTPUT:  1 0 0 0 0 0
--  OUTPUT: A+B (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*B (nnz 7)
--  OUTPUT:  0 0 0 0 0 14
--  OUTPUT:  0 0 2 0 0-7
--  OUTPUT:  0 0-4 0 0 0
--  OUTPUT:  0 0 2 0 0 0
--  OUTPUT: -1 0 0 0 0 0
--  OUTPUT:  2 0 0 0 0 0
--  OUTPUT: (A*B)^T = B^T*A^T: TRUE (nnz 17)
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: -1 2-1 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0-1 2-1 0
--  OUTPUT:  0 0 0-1 2-1
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: A*I = A: TRUE
--  OUTPUT: A*x: 0 0 0 0 0 7
--  OUTPUT: edited (nnz 15)
--  OUTPUT:  1 0 0 0-1 2
--  OUTPUT: -10 20-10 0 0 0
--  OUTPUT:  0-1 0-1 0 0
--  OUTPUT:  0 0 0 2-1 0
--  OUTPUT:  0 0 0-1 2 0
--  OUTPUT:  2-1 0 0 0 7
--  OUTPUT: doubled (nnz 15)
--  OUTPUT:  2 0 0 0-2 4
--  OUTPUT: -20 40-20 0 0 0
--  OUTPUT:  0-2 0-2 0 0
--  OUTPUT:  0 0 0 4-2 0
--  OUTPUT:  0 0 0-2 4 0
--  OUTPUT:  4-2 0 0 0 14
--  OUTPUT: empty nnz 0
