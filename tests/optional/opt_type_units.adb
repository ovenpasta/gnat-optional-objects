--  Types declared with a null inclusion, used by other units: with clause,
--  child unit, subunit, library instance, local instances, and formal private
--  types (the type is the actual).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Type_Units_P.Ch; with Opt_Type_Units_I; with Opt_Type_Units_G;
procedure Opt_Type_Units is
   package G2 is new Opt_Type_Units_G (Lim => 10);
   use Opt_Type_Units_P, Opt_Type_Units_I;
   R : Opt_Type_Units_P.Ch.RR;
   A : Opt_Type_Units_P.N := 9;
   function Img (B : Boolean) return String is (B'Image);
   generic
      type F is private;
      with function "=" (L, R : F) return Boolean is <>;
   package GP is
      X, Y : F;
      function Eq (A, B : F) return Boolean is (A = B);
      type AA is array (1 .. 2) of F;
      type RF is record C : F; end record;
      Z : RF;
   end GP;
   package I1 is new GP (Opt_Type_Units_P.N);
   package I2 is new GP (Opt_Type_Units_P.T);
begin
   Put_Line (Img (R.F = Two) & Img (R.G = null) & Img
     (Opt_Type_Units_P.Nest.W /= null));
   Opt_Type_Units_P.Q (A); Put_Line (Img (A = 1));
   Put_Line (Img (Opt_Type_Units_P.Ch.F (null) = null) & Img
     (Opt_Type_Units_P.Ch.F (2) = Three));
   Bump (S); Put_Line (Img (S = 10));
   Bump (S); Put_Line (Img (S = null));
   Put_Line (Img (Is_Mi (Opt_Type_Units_I.T)) & Img (U = null) & Img (Get
     (3) = 3));
   declare use G2; begin
      Bump (G2.S); Put_Line (Img (G2.S = 17));
   end;
   declare use I1; begin
      Put_Line (Img (I1.X = I1.Y) & Img (I1.Eq (3, 3)) & Img (I1.Eq
        (3, null)) & Img (Z.C = null));
      I2.X := Two;
      Put_Line (Img (I2.Eq (Two, I2.X)) & Img (I2.Eq (One, Two)) & Img
        (I2.Z.C = null));
   end;
   begin
      Put_Line (Img (Opt_Type_Units_P.Ch.F (7) = null));
   exception when Constraint_Error => Put_Line ("CE"); end;
end Opt_Type_Units;

--  TEST: run -gnatX0 -gnata -gnatws
--  WITH: support/opt_type_units_p.ads support/opt_type_units_p.adb
--  WITH: support/opt_type_units_p-q.adb
--  WITH: support/opt_type_units_p-ch.ads support/opt_type_units_g.ads
--  WITH: support/opt_type_units_g.adb
--  WITH: support/opt_type_units_i.ads
--  OUTPUT: TRUETRUETRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUETRUETRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUETRUEFALSETRUE
--  OUTPUT: TRUEFALSETRUE
--  OUTPUT: CE
