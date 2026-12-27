--  null or T for a type T that is private in a nested package without any
--  subprogram, body or object: the program did not link when the full view of
--  T is elementary, or derived from a private type (the bodies of the
--  subprograms of the wrapper are built when T is frozen, which happens after
--  the null inclusion then, and were not built for these kinds). The values
--  come from the defaults of the types.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Psl_P;
procedure Opt_Private_Scalar_Link is

   package Int is
      type T is private;
   private
      type T is range 1 .. 30 with Default_Value => 7;
   end Int;
   package Modular is
      type T is private;
   private
      type T is mod 16 with Default_Value => 9;
   end Modular;
   package Flt is
      type T is private;
   private
      type T is digits 6;  --  no value to copy: only null
   end Flt;
   package Fix is
      type T is private;
   private
      type T is delta 0.25 range 0.0 .. 9.0 with Default_Value => 1.5;
   end Fix;
   package Enum is
      type T is private;
   private
      type T is (A, B, C) with Default_Value => C;
   end Enum;
   package Enum_Rep is
      type T is private;
   private
      type T is (A, B, C) with Default_Value => B;
      for T use (A => 3, B => 50, C => 900);
   end Enum_Rep;
   package Acc is
      type T is private;
   private
      type T is access Integer;
   end Acc;
   package Acc_Subp is
      type T is private;
   private
      type T is access procedure;
   end Acc_Subp;
   package Der is
      type T is private;
   private
      type T is new Integer range 1 .. 9 with Default_Value => 3;
   end Der;
   package Rec is
      type T is private;
   private
      type T is record I : Integer := 4; end record;
   end Rec;
   package Arr is
      type T is private;
   private
      type T is array (1 .. 2) of Rec.T;
   end Arr;
   package Der_Num is
      type T is private;
   private
      type T is new Opt_Psl_P.Hidden;
   end Der_Num;
   package Der_Enum is
      type T is private;
   private
      type T is new Opt_Psl_P.Hidden_Enum;
   end Der_Enum;
   package Der_Acc is
      type T is private;
   private
      type T is new Opt_Psl_P.Hidden_Acc;
   end Der_Acc;
   package Der_Rec is
      type T is private;
   private
      type T is new Opt_Psl_P.Hidden_Rec;
   end Der_Rec;

   --  Not private, but derived from a private type of another package

   package Vis is
      type Num is new Opt_Psl_P.Hidden;
      type Enum is new Opt_Psl_P.Hidden_Enum;
      type Acc is new Opt_Psl_P.Hidden_Acc;
      type Rec is new Opt_Psl_P.Hidden_Rec;
   end Vis;

   --  A package without body in each instance

   generic
   package Gen is
      type T is private;
      type Opt is private;
   private
      type T is range 1 .. 5 with Default_Value => 2;
      package Sub is
         type U is private;
      private
         type U is (X, Y) with Default_Value => Y;
      end Sub;
      type Opt is record
         F : null or Sub.U;
      end record;
   end Gen;
   package I1 is new Gen;
   package I2 is new Gen;

   generic
      type T is private;
      Name : String;
   procedure Check;

   procedure Check is
      type R is record
         F : null or T;
      end record;
      V    : T;  --  the default value
      pragma Warnings (Off, V);
      X, Y : null or T;
      Z    : R;
      Ok   : Boolean := X = null and then Z.F = null and then X = Y;
   begin
      X := V;
      Ok := Ok and then X /= null and then X = V and then X /= Y;
      Y := X;
      X := null;
      Ok := Ok and then X = null and then Y = V;
      Z.F := Y;
      Y := Z.F;
      Ok := Ok and then Z.F = Y;
      Put_Line (Name & (if Ok then " ok" else " WRONG"));
   end Check;

   --  The null inclusions that freeze nothing by themselves

   N1 : null or Int.T;
   N2 : null or Modular.T;
   N3 : null or Flt.T;
   N4 : null or Fix.T;
   N5 : null or Enum.T;
   N6 : null or Enum_Rep.T;
   N7 : null or Acc.T;
   N8 : null or Acc_Subp.T;
   N9 : null or Der.T;
   N10 : null or Rec.T;
   N11 : null or Arr.T;
   N12 : null or Der_Num.T;
   N13 : null or Der_Enum.T;
   N14 : null or Der_Acc.T;
   N15 : null or Der_Rec.T;
   N16 : null or Vis.Num;
   N17 : null or Vis.Enum;
   N18 : null or Vis.Acc;
   N19 : null or Vis.Rec;
   N20 : null or I1.T;
   N21 : null or I2.T;
   N22 : null or I2.Opt;
   N23 : null or Opt_Psl_P.Hidden;
   N24 : null or Opt_Psl_P.Inner.Num;

   procedure C1 is new Check (Int.T, "Int");
   procedure C2 is new Check (Modular.T, "Modular");
   procedure C4 is new Check (Fix.T, "Fix");
   procedure C5 is new Check (Enum.T, "Enum");
   procedure C6 is new Check (Enum_Rep.T, "Enum_Rep");
   procedure C7 is new Check (Acc.T, "Acc");
   procedure C8 is new Check (Acc_Subp.T, "Acc_Subp");
   procedure C9 is new Check (Der.T, "Der");
   procedure C10 is new Check (Rec.T, "Rec");
   procedure C11 is new Check (Arr.T, "Arr");
   procedure C12 is new Check (Der_Num.T, "Der_Num");
   procedure C13 is new Check (Der_Enum.T, "Der_Enum");
   procedure C14 is new Check (Der_Acc.T, "Der_Acc");
   procedure C15 is new Check (Der_Rec.T, "Der_Rec");
   procedure C16 is new Check (Vis.Num, "Vis.Num");
   procedure C17 is new Check (Vis.Enum, "Vis.Enum");
   procedure C18 is new Check (Vis.Acc, "Vis.Acc");
   procedure C19 is new Check (Vis.Rec, "Vis.Rec");
   procedure C20 is new Check (I1.T, "I1.T");
   procedure C21 is new Check (I2.T, "I2.T");
   procedure C22 is new Check (I2.Opt, "I2.Opt");
   procedure C23 is new Check (Opt_Psl_P.Hidden, "Hidden");
   procedure C24 is new Check (Opt_Psl_P.Inner.Num, "Inner.Num");

   package Late is
      type T is private;
   private
      type T is mod 8 with Default_Value => 6;
   end Late;

   procedure In_Subunit is separate;
begin
   C1;
   C2;
   C4;
   C5;
   C6;
   C7;
   C8;
   C9;
   C10;
   C11;
   C12;
   C13;
   C14;
   C15;
   C16;
   C17;
   C18;
   C19;
   C20;
   C21;
   C22;
   C23;
   C24;
   if N1 = null
     and then N2 = null
     and then N3 = null
     and then N4 = null
     and then N5 = null
     and then N6 = null
     and then N7 = null
     and then N8 = null
     and then N9 = null
     and then N10 = null
     and then N11 = null
     and then N12 = null
     and then N13 = null
     and then N14 = null
     and then N15 = null
     and then N16 = null
     and then N17 = null
     and then N18 = null
     and then N19 = null
     and then N20 = null
     and then N21 = null
     and then N22 = null
     and then N23 = null
   then
      declare
         use Opt_Psl_P;
         use Opt_Psl_P.Inner;
      begin
         if N24 = null and then In_Lib = null and then In_Lib_E = null then
            Put_Line ("all null");
         end if;
      end;
   end if;
   In_Subunit;
end Opt_Private_Scalar_Link;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_psl_p.ads support/opt_private_scalar_link-in_subunit.adb
--  OUTPUT: Int ok
--  OUTPUT: Modular ok
--  OUTPUT: Fix ok
--  OUTPUT: Enum ok
--  OUTPUT: Enum_Rep ok
--  OUTPUT: Acc ok
--  OUTPUT: Acc_Subp ok
--  OUTPUT: Der ok
--  OUTPUT: Rec ok
--  OUTPUT: Arr ok
--  OUTPUT: Der_Num ok
--  OUTPUT: Der_Enum ok
--  OUTPUT: Der_Acc ok
--  OUTPUT: Der_Rec ok
--  OUTPUT: Vis.Num ok
--  OUTPUT: Vis.Enum ok
--  OUTPUT: Vis.Acc ok
--  OUTPUT: Vis.Rec ok
--  OUTPUT: I1.T ok
--  OUTPUT: I2.T ok
--  OUTPUT: I2.Opt ok
--  OUTPUT: Hidden ok
--  OUTPUT: Inner.Num ok
--  OUTPUT: all null
--  OUTPUT: subunit ok
--  VALGRIND

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_psl_p.ads support/opt_private_scalar_link-in_subunit.adb
--  OUTPUT: Int ok
--  OUTPUT: Modular ok
--  OUTPUT: Fix ok
--  OUTPUT: Enum ok
--  OUTPUT: Enum_Rep ok
--  OUTPUT: Acc ok
--  OUTPUT: Acc_Subp ok
--  OUTPUT: Der ok
--  OUTPUT: Rec ok
--  OUTPUT: Arr ok
--  OUTPUT: Der_Num ok
--  OUTPUT: Der_Enum ok
--  OUTPUT: Der_Acc ok
--  OUTPUT: Der_Rec ok
--  OUTPUT: Vis.Num ok
--  OUTPUT: Vis.Enum ok
--  OUTPUT: Vis.Acc ok
--  OUTPUT: Vis.Rec ok
--  OUTPUT: I1.T ok
--  OUTPUT: I2.T ok
--  OUTPUT: I2.Opt ok
--  OUTPUT: Hidden ok
--  OUTPUT: Inner.Num ok
--  OUTPUT: all null
--  OUTPUT: subunit ok
--  VALGRIND

--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_psl_p.ads support/opt_private_scalar_link-in_subunit.adb
--  OUTPUT: Int ok
--  OUTPUT: Modular ok
--  OUTPUT: Fix ok
--  OUTPUT: Enum ok
--  OUTPUT: Enum_Rep ok
--  OUTPUT: Acc ok
--  OUTPUT: Acc_Subp ok
--  OUTPUT: Der ok
--  OUTPUT: Rec ok
--  OUTPUT: Arr ok
--  OUTPUT: Der_Num ok
--  OUTPUT: Der_Enum ok
--  OUTPUT: Der_Acc ok
--  OUTPUT: Der_Rec ok
--  OUTPUT: Vis.Num ok
--  OUTPUT: Vis.Enum ok
--  OUTPUT: Vis.Acc ok
--  OUTPUT: Vis.Rec ok
--  OUTPUT: I1.T ok
--  OUTPUT: I2.T ok
--  OUTPUT: I2.Opt ok
--  OUTPUT: Hidden ok
--  OUTPUT: Inner.Num ok
--  OUTPUT: all null
--  OUTPUT: subunit ok
--  VALGRIND

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_psl_p.ads support/opt_private_scalar_link-in_subunit.adb
--  OUTPUT: Int ok
--  OUTPUT: Modular ok
--  OUTPUT: Fix ok
--  OUTPUT: Enum ok
--  OUTPUT: Enum_Rep ok
--  OUTPUT: Acc ok
--  OUTPUT: Acc_Subp ok
--  OUTPUT: Der ok
--  OUTPUT: Rec ok
--  OUTPUT: Arr ok
--  OUTPUT: Der_Num ok
--  OUTPUT: Der_Enum ok
--  OUTPUT: Der_Acc ok
--  OUTPUT: Der_Rec ok
--  OUTPUT: Vis.Num ok
--  OUTPUT: Vis.Enum ok
--  OUTPUT: Vis.Acc ok
--  OUTPUT: Vis.Rec ok
--  OUTPUT: I1.T ok
--  OUTPUT: I2.T ok
--  OUTPUT: I2.Opt ok
--  OUTPUT: Hidden ok
--  OUTPUT: Inner.Num ok
--  OUTPUT: all null
--  OUTPUT: subunit ok
--  VALGRIND

--  TEST: run -gnatX0 -O2 -gnatN
--  WITH: support/opt_psl_p.ads support/opt_private_scalar_link-in_subunit.adb
--  OUTPUT: Int ok
--  OUTPUT: Modular ok
--  OUTPUT: Fix ok
--  OUTPUT: Enum ok
--  OUTPUT: Enum_Rep ok
--  OUTPUT: Acc ok
--  OUTPUT: Acc_Subp ok
--  OUTPUT: Der ok
--  OUTPUT: Rec ok
--  OUTPUT: Arr ok
--  OUTPUT: Der_Num ok
--  OUTPUT: Der_Enum ok
--  OUTPUT: Der_Acc ok
--  OUTPUT: Der_Rec ok
--  OUTPUT: Vis.Num ok
--  OUTPUT: Vis.Enum ok
--  OUTPUT: Vis.Acc ok
--  OUTPUT: Vis.Rec ok
--  OUTPUT: I1.T ok
--  OUTPUT: I2.T ok
--  OUTPUT: I2.Opt ok
--  OUTPUT: Hidden ok
--  OUTPUT: Inner.Num ok
--  OUTPUT: all null
--  OUTPUT: subunit ok
--  VALGRIND
