--  Review 8 corpus program (tools/review8/c/src/e23_spreadsheet.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  A small spreadsheet: a grid of cells, each with an optional formula
--  AST (variant record with optional operands; references to other cells
--  by row/column index), a cached value and an optional error record.
--  Recalculation evaluates formulas recursively with cycle detection,
--  editing a cell replaces its formula, copy/paste shifts relative refs
--  (rewriting the copied AST in place), and SUM over ranges.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E23_Spreadsheet is

   Rows : constant := 5;
   Cols : constant := 4;
   subtype Row_Idx is Positive range 1 .. Rows;
   subtype Col_Idx is Positive range 1 .. Cols;

   type F_Kind is (F_Const, F_Ref, F_Add, F_Sub, F_Mul, F_Sum, F_Max);

   type Formula (K : F_Kind := F_Const) is record
      case K is
         when F_Const =>
            V : Integer;
         when F_Ref =>
            R : Integer;
            C : Integer;
         when F_Add | F_Sub | F_Mul | F_Max =>
            L, Rt : null or Formula;
         when F_Sum =>
            R1, C1, R2, C2 : Integer;
      end case;
   end record;
   subtype Expr is null or Formula;

   type Err is record
      Code : Character;   --  'C' cycle, 'R' bad ref, 'E' error in input
   end record;

   type State is (Clean, Visiting, Done);

   type Cell is record
      F     : Expr;
      Value : Integer := 0;
      Error : null or Err;
      Mark  : State := Clean;
   end record;

   type Grid is array (Row_Idx, Col_Idx) of Cell;

   G : Grid;

   function Num (V : Integer) return Formula is (K => F_Const, V => V);
   function Ref (R, C : Integer) return Formula is (K => F_Ref, R => R, C => C);
   function Add (A, B : Formula) return Formula is (F_Add, A, B);
   function Sub (A, B : Formula) return Formula is (F_Sub, A, B);
   function Mul (A, B : Formula) return Formula is (F_Mul, A, B);
   function Max (A, B : Formula) return Formula is (F_Max, A, B);
   function Sum (R1, C1, R2, C2 : Integer) return Formula is
     (F_Sum, R1, C1, R2, C2);

   Eval_Failed : exception;

   procedure Compute (R : Row_Idx; C : Col_Idx);

   function Cell_Value (R, C : Integer) return Integer is
   begin
      if R not in Row_Idx or else C not in Col_Idx then
         raise Eval_Failed;
      end if;
      Compute (R, C);
      if G (R, C).Error /= null then
         raise Eval_Failed;
      end if;
      return G (R, C).Value;
   end Cell_Value;

   function Eval (F : Expr) return Integer is
   begin
      if F = null then
         return 0;
      end if;
      case F.K is
         when F_Const => return F.V;
         when F_Ref   => return Cell_Value (F.R, F.C);
         when F_Add   => return Eval (F.L) + Eval (F.Rt);
         when F_Sub   => return Eval (F.L) - Eval (F.Rt);
         when F_Mul   => return Eval (F.L) * Eval (F.Rt);
         when F_Max   => return Integer'Max (Eval (F.L), Eval (F.Rt));
         when F_Sum   =>
            declare
               S : Integer := 0;
            begin
               for I in F.R1 .. F.R2 loop
                  for J in F.C1 .. F.C2 loop
                     S := S + Cell_Value (I, J);
                  end loop;
               end loop;
               return S;
            end;
      end case;
   end Eval;

   procedure Compute (R : Row_Idx; C : Col_Idx) is
   begin
      case G (R, C).Mark is
         when Done =>
            return;
         when Visiting =>
            G (R, C).Error := Err'(Code => 'C');
            return;
         when Clean =>
            G (R, C).Mark := Visiting;
            begin
               G (R, C).Value := Eval (G (R, C).F);
               if G (R, C).Error = null or else G (R, C).Error.Code /= 'C'
               then
                  null;
               end if;
            exception
               when Eval_Failed | Constraint_Error =>
                  if G (R, C).Error = null then
                     G (R, C).Error := Err'(Code => 'E');
                  end if;
            end;
            G (R, C).Mark := Done;
      end case;
   end Compute;

   procedure Recalc is
   begin
      for R in Row_Idx loop
         for C in Col_Idx loop
            G (R, C).Mark := Clean;
            G (R, C).Error := null;
         end loop;
      end loop;
      for R in Row_Idx loop
         for C in Col_Idx loop
            Compute (R, C);
         end loop;
      end loop;
   end Recalc;

   procedure Set (R : Row_Idx; C : Col_Idx; F : Formula) is
   begin
      G (R, C).F := F;
   end Set;

   procedure Shift (F : in out Expr; Dr, Dc : Integer) is
   begin
      if F = null then
         return;
      end if;
      case F.K is
         when F_Const => null;
         when F_Ref =>
            F.R := F.R + Dr;
            F.C := F.C + Dc;
         when F_Add | F_Sub | F_Mul | F_Max =>
            Shift (F.L, Dr, Dc);
            Shift (F.Rt, Dr, Dc);
         when F_Sum =>
            F.R1 := F.R1 + Dr;
            F.R2 := F.R2 + Dr;
            F.C1 := F.C1 + Dc;
            F.C2 := F.C2 + Dc;
      end case;
   end Shift;

   procedure Copy_Paste (R1 : Row_Idx; C1 : Col_Idx; R2 : Row_Idx;
                         C2 : Col_Idx)
   is
      F : Expr := G (R1, C1).F;
   begin
      Shift (F, R2 - R1, C2 - C1);
      G (R2, C2).F := F;
   end Copy_Paste;

   function Image (F : Expr) return String is
   begin
      if F = null then
         return "";
      end if;
      case F.K is
         when F_Const => return F.V'Image;
         when F_Ref =>
            return " " & Character'Val (Character'Pos ('A') + F.C - 1) &
              Integer'Image (F.R) (2 .. Integer'Image (F.R)'Last);
         when F_Add => return " (" & Image (F.L) & " +" & Image (F.Rt) & ")";
         when F_Sub => return " (" & Image (F.L) & " -" & Image (F.Rt) & ")";
         when F_Mul => return " (" & Image (F.L) & " *" & Image (F.Rt) & ")";
         when F_Max => return " max(" & Image (F.L) & "," & Image (F.Rt) & ")";
         when F_Sum =>
            return " sum(" & F.R1'Image & F.C1'Image & " .." & F.R2'Image &
              F.C2'Image & ")";
      end case;
   end Image;

   procedure Show (Title : String) is
   begin
      Put_Line (Title);
      for R in Row_Idx loop
         Put ("  ");
         for C in Col_Idx loop
            if G (R, C).Error /= null then
               Put ("   #" & G (R, C).Error.Code);
            elsif G (R, C).F = null then
               Put ("     .");
            else
               declare
                  S : constant String := G (R, C).Value'Image;
               begin
                  Put ((1 .. 6 - S'Length => ' ') & S);
               end;
            end if;
         end loop;
         New_Line;
      end loop;
   end Show;

begin
   for R in 1 .. 4 loop
      Set (R, 1, Num (R * 10));
      Set (R, 2, Num (R));
      Set (R, 3, Mul (Ref (R, 1), Ref (R, 2)));
   end loop;
   Set (5, 1, Sum (1, 1, 4, 1));
   Set (5, 2, Sum (1, 2, 4, 2));
   Copy_Paste (5, 2, 5, 3);
   Set (1, 4, Max (Ref (5, 3), Num (250)));
   Set (2, 4, Sub (Ref (1, 4), Ref (5, 1)));
   Recalc;
   Show ("sheet 1");
   Put_Line ("C5 =" & Image (G (5, 3).F) & "   D2 =" & Image (G (2, 4).F));

   --  introduce a cycle and a bad reference
   Set (3, 4, Add (Ref (4, 4), Num (1)));
   Set (4, 4, Add (Ref (3, 4), Num (1)));
   Set (4, 2, Add (Ref (9, 9), Num (1)));
   Recalc;
   Show ("sheet 2 (cycle, bad ref)");

   --  fix them
   Set (4, 4, Num (7));
   Set (4, 2, Num (4));
   Recalc;
   Show ("sheet 3 (fixed)");

   --  copy a whole column formula down by editing parts in place
   for R in 2 .. 4 loop
      Copy_Paste (1, 3, R, 3);
   end loop;
   G (1, 3).F.L := Num (1000);
   Recalc;
   Show ("sheet 4");
   Put_Line ("C1 =" & Image (G (1, 3).F) & "   C4 =" & Image (G (4, 3).F));

   --  clear a column
   for R in Row_Idx loop
      G (R, 2) := (others => <>);
   end loop;
   Recalc;
   Show ("sheet 5 (column B cleared)");
end Opt_Corpus3_E23_Spreadsheet;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: sheet 1
--  OUTPUT:       10     1    10   300
--  OUTPUT:       20     2    40   200
--  OUTPUT:       30     3    90     .
--  OUTPUT:       40     4   160     .
--  OUTPUT:      100    10   300     .
--  OUTPUT: C5 = sum( 1 3 .. 4 3)   D2 = ( D1 - A5)
--  OUTPUT: sheet 2 (cycle, bad ref)
--  OUTPUT:       10     1    10   #E
--  OUTPUT:       20     2    40   #E
--  OUTPUT:       30     3    90   #C
--  OUTPUT:       40   #E   #E   #E
--  OUTPUT:      100   #E   #E     .
--  OUTPUT: sheet 3 (fixed)
--  OUTPUT:       10     1    10   300
--  OUTPUT:       20     2    40   200
--  OUTPUT:       30     3    90     8
--  OUTPUT:       40     4   160     7
--  OUTPUT:      100    10   300     .
--  OUTPUT: sheet 4
--  OUTPUT:       10     1  1000  1290
--  OUTPUT:       20     2    40  1190
--  OUTPUT:       30     3    90     8
--  OUTPUT:       40     4   160     7
--  OUTPUT:      100    10  1290     .
--  OUTPUT: C1 = ( 1000 * B1)   C4 = ( A4 * B4)
--  OUTPUT: sheet 5 (column B cleared)
--  OUTPUT:       10     .     0   250
--  OUTPUT:       20     .     0   150
--  OUTPUT:       30     .     0     8
--  OUTPUT:       40     .     0     7
--  OUTPUT:      100     .     0     .

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: sheet 1
--  OUTPUT:       10     1    10   300
--  OUTPUT:       20     2    40   200
--  OUTPUT:       30     3    90     .
--  OUTPUT:       40     4   160     .
--  OUTPUT:      100    10   300     .
--  OUTPUT: C5 = sum( 1 3 .. 4 3)   D2 = ( D1 - A5)
--  OUTPUT: sheet 2 (cycle, bad ref)
--  OUTPUT:       10     1    10   #E
--  OUTPUT:       20     2    40   #E
--  OUTPUT:       30     3    90   #C
--  OUTPUT:       40   #E   #E   #E
--  OUTPUT:      100   #E   #E     .
--  OUTPUT: sheet 3 (fixed)
--  OUTPUT:       10     1    10   300
--  OUTPUT:       20     2    40   200
--  OUTPUT:       30     3    90     8
--  OUTPUT:       40     4   160     7
--  OUTPUT:      100    10   300     .
--  OUTPUT: sheet 4
--  OUTPUT:       10     1  1000  1290
--  OUTPUT:       20     2    40  1190
--  OUTPUT:       30     3    90     8
--  OUTPUT:       40     4   160     7
--  OUTPUT:      100    10  1290     .
--  OUTPUT: C1 = ( 1000 * B1)   C4 = ( A4 * B4)
--  OUTPUT: sheet 5 (column B cleared)
--  OUTPUT:       10     .     0   250
--  OUTPUT:       20     .     0   150
--  OUTPUT:       30     .     0     8
--  OUTPUT:       40     .     0     7
--  OUTPUT:      100     .     0     .
