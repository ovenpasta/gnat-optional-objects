--  "type T is null or <scalar type definition>": all the kinds of definition,
--  declared in both parts of a package, in its body and in a block; objects
--  (null by default), components, arrays, parameters of all modes, results,
--  assignment, equality, literals, conversions, qualified expressions,
--  memberships and subtypes.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Type_Decl_P; use Opt_Type_Decl_P;
procedure Opt_Type_Decl is
   procedure P (S : String; B : Boolean) is
   begin Put_Line (S & " " & B'Image); end P;
   X : Opt_Type_Decl_P.Rating;
   Y : Opt_Type_Decl_P.Rating := 3;
   C : Opt_Type_Decl_P.Color := Opt_Type_Decl_P.Low;
   B : Opt_Type_Decl_P.Byte := 200;
   F : Opt_Type_Decl_P.Flt := 1.5;
   Fi : Opt_Type_Decl_P.Fix := 2.5;
   D : Opt_Type_Decl_P.Dec := 3.14;
   A : Opt_Type_Decl_P.Arr (1 .. 3) := (1, null, 3);
   R : Opt_Type_Decl_P.Rec;
   I : Integer;
   V : Opt_Type_Decl_P.Val := 4;
begin
   P ("1", X = null);
   P ("2", Y = 3);
   P ("3", Y /= 3);
   P ("4", C = Opt_Type_Decl_P.Low);
   P ("5", C /= Opt_Type_Decl_P.Mid);
   P ("6", X = Y);
   X := Y;
   P ("7", X = Y);
   P ("8", A (2) = null and A (3) = 3);
   P ("9", R.R = null and R.C = Opt_Type_Decl_P.High and R.D = 1.25);
   I := Integer (Y);
   Put_Line (I'Image);
   Y := Opt_Type_Decl_P.Rating (I + 1);
   V := Opt_Type_Decl_P.Val (Y);
   Put_Line (Integer (V)'Image & Opt_Type_Decl_P.Val'Image (V) & V'Image);
   Opt_Type_Decl_P.Set (X, C, 5);
   P ("10", X = null and C = Opt_Type_Decl_P.Mid);
   Opt_Type_Decl_P.Set (X, C, 5);
   P ("11", X = 5 and Opt_Type_Decl_P.Pass (X) = Opt_Type_Decl_P.Rating'(5));
   P ("12", X in Opt_Type_Decl_P.Rating and X in Opt_Type_Decl_P.Good);
   P ("13", Opt_Type_Decl_P.Def = 2);
   P ("14", F = 1.5 and Fi = 2.5 and D = 3.14 and B = 200);
   P ("15", R = R and A = A);
   declare
      use Opt_Type_Decl_P;
      type T is null or (Aa, Bb);
      Z : T := Bb;
   begin
      P ("16", C = Mid and Z = Bb and Z /= Aa and Z /= null);
      Z := null;
      P ("17", Z = null);
   end;
   begin
      Y := Opt_Type_Decl_P.Rating (I + 5); P ("bad", Y = 1);
   exception when Constraint_Error => Put_Line ("CE1"); end;
   declare
      G : Opt_Type_Decl_P.Good;
   begin
      P ("18", G = null);
      Y := 1; G := Y; P ("bad", G = 1);
   exception when Constraint_Error => Put_Line ("CE2"); end;
   begin
      Y := null; V := Y;  P ("bad", V = 1);
   exception when Constraint_Error => Put_Line ("CE3"); end;
end Opt_Type_Decl;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_type_decl_p.ads support/opt_type_decl_p.adb
--  OUTPUT: 1 TRUE
--  OUTPUT: 2 TRUE
--  OUTPUT: 3 FALSE
--  OUTPUT: 4 TRUE
--  OUTPUT: 5 TRUE
--  OUTPUT: 6 FALSE
--  OUTPUT: 7 TRUE
--  OUTPUT: 8 TRUE
--  OUTPUT: 9 TRUE
--  OUTPUT:  3
--  OUTPUT:  4 4 4
--  OUTPUT: 10 TRUE
--  OUTPUT: 11 TRUE
--  OUTPUT: 12 TRUE
--  OUTPUT: 13 TRUE
--  OUTPUT: 14 TRUE
--  OUTPUT: 15 TRUE
--  OUTPUT: 16 TRUE
--  OUTPUT: 17 TRUE
--  OUTPUT: CE1
--  OUTPUT: 18 TRUE
--  OUTPUT: CE2
--  OUTPUT: CE3
