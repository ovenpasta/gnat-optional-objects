--  Scalar optionals (null or Integer, Boolean, Float, enumeration...), inline
--  representation: declarations, components, parameters, results, null,
--  conversions, equality, assignment

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Basic is
   type Color is (Red, Green, Blue);
   type Byte is mod 256;
   type Fx is delta 0.25 range -10.0 .. 10.0;
   type Small is range -5 .. 5;

   subtype Opt_Int is null or Integer;
   type Rec is record
      A : null or Integer;
      B : null or Boolean;
      F : null or Float;
      C : null or Color;
   end record;
   type Arr is array (1 .. 3) of null or Color;

   function Image (X : null or Integer) return String is
   begin
      if X = null then
         return "null";
      else
         return Integer'Image (X);
      end if;
   end Image;

   function Bit (B : Boolean) return String is (if B then "1" else "0");

   procedure Init (X : out null or Integer; V : Integer) is
   begin
      X := V;
   end Init;

   procedure Clear (X : in out null or Integer) is
   begin
      X := null;
   end Clear;

   procedure Incr (X : in out Integer) is
   begin
      X := X + 1;
   end Incr;

   procedure Set (X : out Integer) is
   begin
      X := 42;
   end Set;

   function Ret (V : Integer) return null or Integer is
   begin
      if V < 0 then
         return null;
      end if;
      return V;
   end Ret;

   function Value (X : null or Integer) return Integer is
   begin
      return X;
   end Value;

   procedure P (X : null or Integer) is
   begin
      Put_Line ("opt " & Image (X));
   end P;

   procedure P (X : String) is
   begin
      Put_Line ("str " & X);
   end P;

   procedure Def (X : null or Integer := 5) is
   begin
      P (X);
   end Def;

   X, Y : null or Integer;
   Z    : Opt_Int := 7;
   W    : null or Integer := null;
   I    : Integer;
   Bo   : null or Boolean;
   Fl   : null or Float;
   Co   : null or Color;
   By   : null or Byte;
   Fi   : null or Fx;
   Sm   : null or Small;
   Ch   : null or Character := 'a';
   LL   : null or Long_Integer := 1;
   R1, R2 : Rec;
   A1, A2 : Arr;
begin
   P (X);
   P (5);
   P (null);
   P ("hello");
   Def;
   Def (null);
   Put_Line (Image (Z) & Image (W));
   Put_Line (Bit (X = null) & Bit (null = X) & Bit (X /= null)
             & Bit (X = Y) & Bit (X = 5) & Bit (5 = X) & Bit (X /= 5));
   X := 5;
   Put_Line (Bit (X = null) & Bit (null = X) & Bit (X /= null)
             & Bit (X = Y) & Bit (X = 5) & Bit (5 = X) & Bit (X /= 5));
   I := 5;
   Y := I;
   Put_Line (Bit (X = Y) & Bit (X /= Y) & Bit (X = I) & Bit (I = X));
   I := Y;
   Put_Line (I'Image & Value (X)'Image);
   Y := X;
   X := null;
   Put_Line (Image (X) & Image (Y));
   Init (X, 3);
   P (X);
   Clear (X);
   P (X);
   X := 10;
   Incr (X);
   P (X);
   Set (X);
   P (X);
   P (Ret (1));
   P (Ret (-1));
   I := Ret (9);
   Put_Line (I'Image);
   Put_Line (Bit (Ret (-1) = null) & Bit (Ret (4) = 4));
   X := (if I > 0 then 1 else null);
   P (X);
   X := (if I < 0 then 1 else null);
   P (X);
   X := (case I is when 9 => Y, when others => null);
   P (X);

   Bo := False;
   Put_Line (Bit (Bo = null) & Bit (Bo = False) & Bit (Bo = True));
   if Bo then
      Put_Line ("bad");
   end if;
   Bo := True;
   if Bo then
      Put_Line ("good");
   end if;
   Fl := 1.5;
   Put_Line (Bit (Fl = 1.5) & Bit (Fl /= null));
   Co := Green;
   Put_Line (Bit (Co = Green) & Bit (Co = Red) & Bit (null = Co));
   By := 255;
   Fi := 1.25;
   Sm := -5;
   Put_Line (Bit (By = 255) & Bit (Fi = 1.25) & Bit (Sm = -5)
             & Bit (Ch = 'a') & Bit (LL = 1));
   Put_Line (Bit (X in null) & Bit (X in Integer) & Bit (X not in null)
             & Bit (Co in Color) & Bit (Co not in Color));

   Put_Line (Bit (R1 = R2) & Bit (R1 /= R2) & Bit (A1 = A2));
   --  different garbage behind null components
   R1.A := 5;
   R1.A := null;
   R2.A := 9;
   R2.A := null;
   R1.C := Blue;
   R1.C := null;
   A1 (2) := Blue;
   A1 (2) := null;
   A2 (2) := Green;
   A2 (2) := null;
   Put_Line (Bit (R1 = R2) & Bit (R1 /= R2) & Bit (A1 = A2) & Bit (A1 /= A2));
   R1 := (A => 1, B => True, F => 2.5, C => Red);
   R2 := R1;
   Put_Line (Bit (R1 = R2) & Bit (R1.A = R2.A) & Bit (R1.B = True));
   R2.C := null;
   Put_Line (Bit (R1 = R2) & Bit (R1.C = R2.C));
   A1 := (Red, null, Blue);
   A2 := (1 => Red, 3 => Blue, others => null);
   Put_Line (Bit (A1 = A2) & Bit (A1 (1) = Red) & Bit (A1 (2) = null));
   I := R1.A;
   Co := A1 (3);
   Put_Line (I'Image & Bit (Co = Blue));
   --  Every row of the value table for Boolean, Float and an enumeration
   declare
      BX, BY : null or Boolean;
      FX, FY : null or Float;
      CX, CY : null or Color;
      B      : Boolean := True;
      F      : Float := 2.5;
      C      : Color := Blue;
   begin
      Put_Line (Bit (BX = null) & Bit (BX = BY) & Bit (BX = B) & Bit (B /= BX)
                & Bit (FX = null) & Bit (FX = FY) & Bit (FX = F)
                & Bit (F /= FX)
                & Bit (CX = null) & Bit (CX = CY) & Bit (CX = C)
                & Bit (C /= CX));
      BX := B;
      FX := F;
      CX := C;
      Put_Line (Bit (BX /= null) & Bit (BX = BY) & Bit (BX = True)
                & Bit (FX /= null) & Bit (FX = FY) & Bit (2.5 = FX)
                & Bit (CX /= null) & Bit (CX = CY) & Bit (Blue = CX));
      BY := BX;
      FY := FX;
      CY := CX;
      B := BY;
      F := FY;
      C := CY;
      Put_Line (Bit (BX = BY) & Bit (FX = FY) & Bit (CX = CY) & Bit (B)
                & " " & F'Image & " " & C'Image);
      BX := null;
      FX := null;
      CX := null;
      Put_Line (Bit (BX = null) & Bit (FX = null) & Bit (CX = null)
                & Bit (BX = BY) & Bit (FX /= FY) & Bit (CX = Blue));
   end;
end Opt_Scalar_Basic;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT: str hello
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT:  7null
--  OUTPUT: 1101001
--  OUTPUT: 0010110
--  OUTPUT: 1011
--  OUTPUT:  5 5
--  OUTPUT: null 5
--  OUTPUT: opt  3
--  OUTPUT: opt null
--  OUTPUT: opt  11
--  OUTPUT: opt  42
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT:  9
--  OUTPUT: 11
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: 010
--  OUTPUT: good
--  OUTPUT: 11
--  OUTPUT: 100
--  OUTPUT: 11111
--  OUTPUT: 01110
--  OUTPUT: 101
--  OUTPUT: 1010
--  OUTPUT: 111
--  OUTPUT: 00
--  OUTPUT: 111
--  OUTPUT:  11
--  OUTPUT: 110111011101
--  OUTPUT: 101101101
--  OUTPUT: 1111  2.50000E+00 BLUE
--  OUTPUT: 111010
--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT: str hello
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT:  7null
--  OUTPUT: 1101001
--  OUTPUT: 0010110
--  OUTPUT: 1011
--  OUTPUT:  5 5
--  OUTPUT: null 5
--  OUTPUT: opt  3
--  OUTPUT: opt null
--  OUTPUT: opt  11
--  OUTPUT: opt  42
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT:  9
--  OUTPUT: 11
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: 010
--  OUTPUT: good
--  OUTPUT: 11
--  OUTPUT: 100
--  OUTPUT: 11111
--  OUTPUT: 01110
--  OUTPUT: 101
--  OUTPUT: 1010
--  OUTPUT: 111
--  OUTPUT: 00
--  OUTPUT: 111
--  OUTPUT:  11
--  OUTPUT: 110111011101
--  OUTPUT: 101101101
--  OUTPUT: 1111  2.50000E+00 BLUE
--  OUTPUT: 111010
--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT: str hello
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT:  7null
--  OUTPUT: 1101001
--  OUTPUT: 0010110
--  OUTPUT: 1011
--  OUTPUT:  5 5
--  OUTPUT: null 5
--  OUTPUT: opt  3
--  OUTPUT: opt null
--  OUTPUT: opt  11
--  OUTPUT: opt  42
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT:  9
--  OUTPUT: 11
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: 010
--  OUTPUT: good
--  OUTPUT: 11
--  OUTPUT: 100
--  OUTPUT: 11111
--  OUTPUT: 01110
--  OUTPUT: 101
--  OUTPUT: 1010
--  OUTPUT: 111
--  OUTPUT: 00
--  OUTPUT: 111
--  OUTPUT:  11
--  OUTPUT: 110111011101
--  OUTPUT: 101101101
--  OUTPUT: 1111  2.50000E+00 BLUE
--  OUTPUT: 111010
--  TEST: run -gnatX0 -gnatp
--  VALGRIND
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT: str hello
--  OUTPUT: opt  5
--  OUTPUT: opt null
--  OUTPUT:  7null
--  OUTPUT: 1101001
--  OUTPUT: 0010110
--  OUTPUT: 1011
--  OUTPUT:  5 5
--  OUTPUT: null 5
--  OUTPUT: opt  3
--  OUTPUT: opt null
--  OUTPUT: opt  11
--  OUTPUT: opt  42
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT:  9
--  OUTPUT: 11
--  OUTPUT: opt  1
--  OUTPUT: opt null
--  OUTPUT: opt  5
--  OUTPUT: 010
--  OUTPUT: good
--  OUTPUT: 11
--  OUTPUT: 100
--  OUTPUT: 11111
--  OUTPUT: 01110
--  OUTPUT: 101
--  OUTPUT: 1010
--  OUTPUT: 111
--  OUTPUT: 00
--  OUTPUT: 111
--  OUTPUT:  11
--  OUTPUT: 110111011101
--  OUTPUT: 101101101
--  OUTPUT: 1111  2.50000E+00 BLUE
--  OUTPUT: 111010
