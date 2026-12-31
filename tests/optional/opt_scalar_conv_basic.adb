--  Conversions between null or S1, S1, null or S2 and S2 for scalar types that
--  are related by derivation or numeric: the value is converted as usual, and
--  null converts to null

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Conv_Basic is
   subtype Opt_Int is null or Integer;
   subtype Opt_Flt is null or Float;
   type T is new Integer range 0 .. 9;
   subtype Opt_T is null or T;
   type M is mod 256;
   subtype Opt_M is null or M;
   type Fx is delta 0.25 range -10.0 .. 10.0;
   subtype Opt_Fx is null or Fx;
   type E1 is (A, B, C);
   type E2 is new E1;
   for E2 use (3, 5, 9);
   subtype Opt_E1 is null or E1;
   subtype Opt_E2 is null or E2;

   type Rec is record I : Integer; end record;
   subtype Opt_Rec is null or Rec;

   Calls, Bad : Natural := 0;

   procedure Check (Name : String; Cond : Boolean) is
   begin
      if not Cond then
         Bad := Bad + 1;
         Put_Line ("BAD " & Name);
      end if;
   end Check;

   function F (X : Opt_Int) return Opt_Int is
   begin
      Calls := Calls + 1;
      return X;
   end F;

   function Over return Opt_Int is (5);
   function Over return Opt_Rec is ((I => 1));

   X  : Opt_Int := 3;
   Xf : Opt_Flt;
   Xt : Opt_T;
   Xm : Opt_M;
   Xx : Opt_Fx;
   X1 : Opt_E1 := B;
   X2 : Opt_E2;
   I  : Integer;
   Fl : Float;
   Q  : Fx := 1.5;
begin
   --  Integer (X) was rejected before conversions were supported

   I := Integer (X);           Check ("same type", I = 3);
   Fl := Float (X);            Check ("to float", Fl = 3.0);
   Xf := Opt_Flt (X);          Check ("int to float", Xf = 3.0);
   Xt := Opt_T (X);            Check ("derived", Xt = 3);
   X := Opt_Int (Xt);          Check ("parent", X = 3);
   Xm := Opt_M (X);            Check ("modular", Xm = 3);
   Xf := 2.6;
   X := Opt_Int (Xf);          Check ("rounding", X = 3);
   Xf := -2.5;
   X := Opt_Int (Xf);          Check ("rounding away", X = -3);
   I := Integer (Xf);          Check ("rounding, scalar", I = -3);
   X := Opt_Int (2.5);         Check ("literal", X = 3);
   X := Opt_Int (Q * Q);       Check ("universal fixed", X = 2);
   Xx := Opt_Fx (Q * Q);       Check ("fixed", Xx = 2.25);
   Xx := Opt_Fx (X);           Check ("int to fixed", Xx = 2.0);
   X2 := Opt_E2 (X1);          Check ("representation", X2 = B);
   X1 := Opt_E1 (E2'(C));      Check ("representation, scalar", X1 = C);
   Check ("to an enumeration", E1 (X2) = B);

   X := null;                  Xf := 1.0;
   Xf := Opt_Flt (X);          Check ("null", Xf = null);
   X1 := null;
   X2 := Opt_E2 (X1);          Check ("null enumeration", X2 = null);

   Xf := Opt_Flt (F (null));   Check ("null call", Xf = null and Calls = 1);
   Xf := Opt_Flt (F (8));      Check ("call", Xf = 8.0 and Calls = 2);
   Fl := Float (F (9));        Check ("scalar call", Fl = 9.0 and Calls = 3);

   Check ("overloaded", Integer (Opt_Int'(Over)) = 5
     and then Opt_Flt (Opt_Int'(Over)) = 5.0);
   Check ("qualified", Opt_Flt'(Opt_Flt (Opt_Int'(4))) = 4.0
     and then Opt_Int (Opt_M (Opt_Int'(4))) = 4);
   Put_Line ("done" & Bad'Image);
end Opt_Scalar_Conv_Basic;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: done 0

--  TEST: run -gnatX0 -O2 -gnatn
--  OUTPUT: done 0

--  TEST: run -gnatX0 -O2 -gnatN
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnatVa -gnata -O1
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: done 0
