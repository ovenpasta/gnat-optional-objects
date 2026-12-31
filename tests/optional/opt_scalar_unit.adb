--  Scalar optionals across compilation units: the optional types of a
--  predefined type and of a type of another unit are one type everywhere;
--  also used from a generic unit

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Unit_P; use Opt_Scalar_Unit_P;
with Opt_Scalar_Unit_Q; use Opt_Scalar_Unit_Q;

procedure Opt_Scalar_Unit is
   Mine : null or Integer;
   C    : null or Color;
   M    : Maybe := 4;
   A, B : Pairs;

   generic
   procedure Gen;

   procedure Gen is
      L : null or Integer;
      I : Integer;
   begin
      Total := null;
      Put_Line (Boolean'Image (Total = null));
      Total := 5;
      I := Total;
      L := Total;
      Put_Line (Boolean'Image (L = Total) & Boolean'Image (L = 5) & I'Image);
      L := null;
      Total := L;
      Put_Line (Boolean'Image (Total = null));
   end Gen;

   procedure Inst is new Gen;
begin
   P (Mine);
   P (Total);
   P (M);
   P (null);
   P (7);
   Forward (Other);
   Mine := Other;
   Other := Total;
   Total := Mine;
   P (Total);
   P (Other);
   Put_Line (Boolean'Image (Other = null) & Boolean'Image (Mine = Total)
             & Boolean'Image (Mine = Other) & Boolean'Image (Flag = True)
             & Boolean'Image (Hue = null));
   Fill (C, Mine);
   Put_Line (Boolean'Image (C = Blue) & Boolean'Image (Mine = null));
   P (F (0));
   P (F (2));
   D;
   D (null);
   Put_Line (Boolean'Image (A = B));
   A (2).R := 1;
   Put_Line (Boolean'Image (A = B));
   A (2).R := null;
   B (1).L := 6;
   B (1).L := null;
   Put_Line (Boolean'Image (A = B) & Boolean'Image (A (1) /= B (1)));
   Inst;
end Opt_Scalar_Unit;

--  TEST: run -gnatX0
--  WITH: support/opt_scalar_unit_p.ads support/opt_scalar_unit_p.adb
--  WITH: support/opt_scalar_unit_q.ads support/opt_scalar_unit_q.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT: null
--  OUTPUT:  4
--  OUTPUT: null
--  OUTPUT:  7
--  OUTPUT:  8
--  OUTPUT:  8
--  OUTPUT: null
--  OUTPUT: TRUETRUEFALSETRUETRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: null
--  OUTPUT:  2
--  OUTPUT:  3
--  OUTPUT: null
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUEFALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUETRUE 5
--  OUTPUT: TRUE
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_scalar_unit_p.ads support/opt_scalar_unit_p.adb
--  WITH: support/opt_scalar_unit_q.ads support/opt_scalar_unit_q.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT: null
--  OUTPUT:  4
--  OUTPUT: null
--  OUTPUT:  7
--  OUTPUT:  8
--  OUTPUT:  8
--  OUTPUT: null
--  OUTPUT: TRUETRUEFALSETRUETRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: null
--  OUTPUT:  2
--  OUTPUT:  3
--  OUTPUT: null
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUEFALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUETRUE 5
--  OUTPUT: TRUE
--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_scalar_unit_p.ads support/opt_scalar_unit_p.adb
--  WITH: support/opt_scalar_unit_q.ads support/opt_scalar_unit_q.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT: null
--  OUTPUT:  4
--  OUTPUT: null
--  OUTPUT:  7
--  OUTPUT:  8
--  OUTPUT:  8
--  OUTPUT: null
--  OUTPUT: TRUETRUEFALSETRUETRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: null
--  OUTPUT:  2
--  OUTPUT:  3
--  OUTPUT: null
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUEFALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUETRUE 5
--  OUTPUT: TRUE
--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_scalar_unit_p.ads support/opt_scalar_unit_p.adb
--  WITH: support/opt_scalar_unit_q.ads support/opt_scalar_unit_q.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT: null
--  OUTPUT:  4
--  OUTPUT: null
--  OUTPUT:  7
--  OUTPUT:  8
--  OUTPUT:  8
--  OUTPUT: null
--  OUTPUT: TRUETRUEFALSETRUETRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: null
--  OUTPUT:  2
--  OUTPUT:  3
--  OUTPUT: null
--  OUTPUT: TRUE
--  OUTPUT: FALSE
--  OUTPUT: TRUEFALSE
--  OUTPUT: TRUE
--  OUTPUT: TRUETRUE 5
--  OUTPUT: TRUE
