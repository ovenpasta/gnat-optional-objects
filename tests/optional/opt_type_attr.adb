--  Attributes of types declared with a null inclusion, of their subtypes and
--  of subtypes null or V: those of the values. A null operand raises
--  Constraint_Error (AI22-0152-1, 3.2.3), and the attributes of static
--  subtypes are static.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Type_Attr_P; use Opt_Type_Attr_P;
procedure Opt_Type_Attr is

   --  Static expressions

   C1 : constant := I'Pos (I'Last) + I3'Pos (I3'First);
   C2 : constant := M'Modulus + E'Pos (Blue) + E'Width;
   C3 : constant := F'Digits + D'Scale + D'Digits + X'Fore + X'Aft;
   C4 : constant := X'Small + X'Delta + D'Delta;
   C5 : constant := OP3'Pos (OP3'Last) * 10 + OP'Pos (OP'First);
   C6 : constant := I'Pos (I'Base'Last);
   C7 : constant := E'Enum_Rep (Blue) + E'Pos (E'Enum_Val (1));
   type S1 is range 0 .. I'Pos (I'Max (3, I'Succ (4)));
   Lit : constant String := I'Image (3) & E'Image (Red);

   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   Evals : Natural := 0;

   function Id (N : I) return I is
   begin
      Evals := Evals + 1;
      return N;
   end Id;

   Nul_I : I;
   Nul_E : E;
   Nul_M : M;
   Nul_F : F;
   Nul_X : X;
   Nul_D : D;
   Nul_P : OP;
   I1    : I := 5;
   E1    : E := Green;
   M1    : M := 15;
   F1    : F := 2.75;
   X1    : X := 1.5;
   D1    : D := 1.25;
   P1    : OP := 4;

   generic
      with procedure P;
      Name : String;
   procedure Raises;

   procedure Raises is
   begin
      P;
      Put_Line ("no exception: " & Name);
   exception
      when Constraint_Error => null;
   end Raises;

   Int : Integer;
begin
   Check ("C1", C1 = 105);
   Check ("C2", C2 = 16 + 2 + 5);
   Check ("C3", C3 = 6 + 2 + 8 + 2 + 1);
   Check ("C4", C4 = 0.51);
   Check ("C5", C5 = 61);
   Check ("C6", C6 >= 127);
   Check ("C7", C7 = 3);
   Check ("S1", S1'Last = 5);
   Check ("Lit", Lit = " 3RED");

   --  Subtypes, and constraints of V

   Check ("sub", I3'First = 5 and then I3'Last = 7 and then E2'First = Green
     and then I'First = 1 and then I'Last = 100 and then I3'Range_Length = 3);
   Check ("op", OP'Last = 9 and then OP3'First = 3
     and then OInt'Last = Integer'Last);
   Check ("base", I'Base'First < 0 and then OP'Base'Last >= 127);
   Check ("not null", NI'Last = 100 and then NI'Succ (4) = 5);

   --  Operations with values that are not known at compile time

   Check ("succ", I'Succ (I1) = 6 and then I'Pred (I1) = 4);
   Check ("e", E'Succ (E1) = Blue and then E'Pos (E1) = 1
     and then E'Val (Integer (I1) - 2) = 'x');
   Check ("m", M'Succ (M1) = 0 and then M'Mod (-1) = 15);
   Check ("minmax", I'Max (I1, 9) = 9 and then I'Min (I1, 9) = 5
     and then I'Max (I1, NI'(4)) = 5);
   Check ("f", F'Truncation (F1) = 2.0 and then F'Rounding (F1) = 3.0
     and then F'Floor (F1) = 2.0 and then F'Ceiling (F1) = 3.0
     and then F'Fraction (F1) > 0.0 and then F'Exponent (F1) = 2
     and then F'Copy_Sign (F1, -1.0) = -2.75
     and then F'Machine (F1) = 2.75 and then F'Model (F1) = 2.75);
   Check ("d", D'Round (1.257) = 1.26);
   Check ("x", X'First = -8.0 and then X'Succ (X1) = 1.75);
   Check ("rep", E'Enum_Rep (E1) = 1 and then E'Enum_Val (2) = Blue);
   Check ("p", OP'Succ (P1) = 5 and then OP3'Succ (7) = 8);
   Check ("ren", Next (I1) = 6);

   I1 := I'Succ (I1);
   E1 := E'Pred (E1);
   Check ("assign", I1 = 6 and then E1 = Red);

   Int := 0;
   for J in I3'Range loop
      Int := Int + Integer (J);
   end loop;
   for J in E2'Range loop
      Int := Int + E'Pos (J);
   end loop;
   for J in OP3'First .. OP3'Last loop
      Int := Int + 100;
   end loop;
   Check ("loop", Int = 18 + 3 + 400);
   declare
      A : array (E'Range) of I := (others => 2);
      B : constant array (NI range I3'Range) of E := (Red, others => null);
   begin
      A (Red) := null;
      Check ("array", A'Length = 4 and then A (Red) = null
        and then A (Green) = 2 and then B (5) = Red and then B (7) = null);
   end;
   Check ("in", 5 in I3'Range and then not (4 in I3'Range));

   --  The operand is evaluated once. I'Base is wider than I: no check for an
   --  attribute, but one for the assignment.

   Check ("once", I'Succ (Id (7)) = 8 and then Evals = 1);
   Check ("base value", Integer (I'Succ (I'Last)) = 101);

   --  Images: that of null is NULL (4.10)

   Evals := 0;
   Put_Line (I'Image (Id (7)) & I'Image (Id (null)) & Evals'Image);
   Put_Line (I'Image (null) & E'Image (E1) & E'Image (Nul_E)
     & E'Image ('x') & OP'Image (P1) & OP'Image (Nul_P) & Img (I1)
     & Img (null));
   Put_Line (F'Image (F1) & F'Image (Nul_F) & X'Image (X1) & X'Image (Nul_X)
     & D'Image (D1) & D'Image (Nul_D) & M'Image (M1) & M'Image (Nul_M));
   Check ("wide", E'Wide_Image (Nul_E) = "NULL"
     and then I'Wide_Wide_Image (I1) = " 6"
     and then I'Wide_Wide_Image (Nul_I) = "NULL");

   --  Values: null for the string null, ignoring the case and the leading and
   --  trailing spaces (3.5)

   I1 := I'Value (" 12 ");
   E1 := E'Value ("green");
   P1 := OP'Value ("3");
   F1 := F'Value ("1.5");
   Check ("value", I1 = 12 and then E1 = Green and then P1 = 3
     and then F1 = 1.5 and then E'Value ("'x'") = 'x' and then Val ("4") = 4);
   I1 := I'Value ("null");
   E1 := E'Value (" NULL ");
   P1 := OP'Wide_Value ("Null");
   F1 := F'Wide_Wide_Value ("nULL");
   X1 := X'Value ("NULL");
   M1 := M'Value (I'Image (I1));
   Check ("null value", I1 = null and then E1 = null and then P1 = null
     and then F1 = null and then X1 = null and then M1 = null
     and then Val ("Null") = null);
   E1 := E'Wide_Value (" blue");
   Check ("wide value", E1 = Blue);

   declare
      procedure P1a is begin Nul_I := I'Succ (Nul_I); end P1a;
      procedure P2 is begin Nul_I := I'Max (3, Nul_I); end P2;
      procedure P3 is begin Int := E'Pos (Nul_E); end P3;
      procedure P4 is begin Nul_F := F'Truncation (Nul_F); end P4;
      procedure P5 is begin Nul_X := X'Pred (Nul_X); end P5;
      procedure P6 is begin Int := E'Enum_Rep (Nul_E); end P6;
      procedure P7 is begin Nul_P := OP'Min (Nul_P, 2); end P7;
      procedure P8 is begin Nul_I := Next (Nul_I); end P8;
      procedure P9 is begin I1 := 100; I1 := I'Succ (I1); end P9;
      procedure P10 is begin I1 := I'Value ("101"); end P10;
      procedure P11 is begin I1 := I'Value ("nul"); end P11;
      procedure P12 is begin Int := 4; E1 := E'Val (Int); end P12;
      procedure P13 is begin I1 := I'Value (""); end P13;
      procedure P14 is S : I3; begin S := I3'Value ("8"); end P14;
      procedure R1 is new Raises (P1a, "Succ");
      procedure R2 is new Raises (P2, "Max");
      procedure R3 is new Raises (P3, "Pos");
      procedure R4 is new Raises (P4, "Truncation");
      procedure R5 is new Raises (P5, "Pred");
      procedure R6 is new Raises (P6, "Enum_Rep");
      procedure R7 is new Raises (P7, "Min");
      procedure R8 is new Raises (P8, "Next");
      procedure R9 is new Raises (P9, "Succ (100)");
      procedure R10 is new Raises (P10, "Value 101");
      procedure R11 is new Raises (P11, "Value nul");
      procedure R12 is new Raises (P12, "Val 4");
      procedure R13 is new Raises (P13, "Value empty");
      procedure R14 is new Raises (P14, "I3'Value 8");
   begin
      R1; R2; R3; R4; R5; R6; R7; R8; R9; R10; R11; R12; R13; R14;
   end;
   Put_Line ("done");
end Opt_Type_Attr;

--  TEST: run -gnatX0 -gnata -gnatws
--  WITH: support/opt_type_attr_p.ads
--  OUTPUT:  7NULL 2
--  OUTPUT: NULLREDNULL'x' 4NULL 6NULL
--  OUTPUT:  2.75000E+00NULL 1.5NULL 1.25NULL 15NULL
--  OUTPUT: done
--  TEST: run -gnatX0 -O2 -gnatws
--  WITH: support/opt_type_attr_p.ads
--  OUTPUT:  7NULL 2
--  OUTPUT: NULLREDNULL'x' 4NULL 6NULL
--  OUTPUT:  2.75000E+00NULL 1.5NULL 1.25NULL 15NULL
--  OUTPUT: done
