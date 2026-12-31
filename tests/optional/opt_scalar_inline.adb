--  Front-end inlining (-gnatN) of subprograms that use optional objects: the
--  conversions of an optional object in an inlined body crashed the compiler

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Inline_P; use Opt_Scalar_Inline_P;
procedure Opt_Scalar_Inline is
   X : null or Integer := 3;
   L : null or Integer := 5;
   V : Rec := (X => 1, Z => R'(A => 2));
   W : R;
   I : Integer;

   function Local return Integer with Inline_Always;
   function Local return Integer is
   begin
      return L;
   end Local;

   procedure Check (Name : String; Value, Expected : Boolean) is
   begin
      if Value /= Expected then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

begin
   Check ("Value", Value (X) = 3 and then Value (4) = 4, True);
   Check ("Local", Local = 5, True);
   X := Opt (0);
   Check ("Opt 0", X = null, True);
   X := Opt (7);
   Check ("Opt 7", X = 7, True);
   X := Same (null);
   Check ("Same null", X = null, True);
   I := Same (12);
   Check ("Same 12", I = 12, True);
   Check ("Is_3", Is_3 (3) and then not Is_3 (null), True);
   Check ("Comp", Comp (V) = 1, True);
   Check ("Nulls", Nulls (V), False);
   Check ("Global", Global = 9 and then Global_R = 8, True);
   W := Whole ((A => 6));
   Check ("Whole", W.A = 6, True);
   Swap_Null (X, 7);
   Check ("Swap 7", X = 7, True);
   I := Plain (X);
   Check ("Plain", I = 7, True);
   Put_Line (Image (null) & Image (X) & Image (Global));
   Swap_Null (X, 7);
   Check ("Swap null", X = null, True);
   Reset (V);
   Check ("Reset", Nulls (V), True);

   begin
      I := Value (X);
      Put_Line ("no exception");
   exception
      when Constraint_Error => Put_Line ("CE");
   end;

   begin
      I := Plain (X);
      Put_Line ("no exception");
   exception
      when Constraint_Error => Put_Line ("CE");
   end;

   begin
      I := Comp (V);
      Put_Line ("no exception");
   exception
      when Constraint_Error => Put_Line ("CE");
   end;
end Opt_Scalar_Inline;

--  TEST: run -gnatX0
--  WITH: support/opt_scalar_inline_p.ads support/opt_scalar_inline_p.adb
--  OUTPUT: null 7 9
--  OUTPUT: CE
--  OUTPUT: CE
--  OUTPUT: CE

--  TEST: run -gnatX0 -gnatN
--  WITH: support/opt_scalar_inline_p.ads support/opt_scalar_inline_p.adb
--  OUTPUT: null 7 9
--  OUTPUT: CE
--  OUTPUT: CE
--  OUTPUT: CE

--  TEST: run -gnatX0 -gnatN -O2
--  WITH: support/opt_scalar_inline_p.ads support/opt_scalar_inline_p.adb
--  OUTPUT: null 7 9
--  OUTPUT: CE
--  OUTPUT: CE
--  OUTPUT: CE

--  TEST: run -gnatX0 -gnatN -gnatVa
--  WITH: support/opt_scalar_inline_p.ads support/opt_scalar_inline_p.adb
--  OUTPUT: null 7 9
--  OUTPUT: CE
--  OUTPUT: CE
--  OUTPUT: CE

--  TEST: run -gnatX0 -gnatn -O2
--  WITH: support/opt_scalar_inline_p.ads support/opt_scalar_inline_p.adb
--  OUTPUT: null 7 9
--  OUTPUT: CE
--  OUTPUT: CE
--  OUTPUT: CE
