--  "null or S" in templates, S being "not null T" for a type T declared with
--  a null inclusion: this is T itself, for T declared outside of the generic
--  unit, in it, or in an enclosing one; formal packages.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Type_Gen_G, Opt_Type_Gen_P; use Opt_Type_Gen_P;
procedure Opt_Type_Gen is
   package G is new Opt_Type_Gen_G (4);
   package G2 is new G.In1 (E, Q);
   use G, G2;
   T1 : T := G.A;
   generic with package FP is new G.In1 (<>); package Gf is
      Ok : Boolean := FP."=" (FP.X, FP.D);
      S : FP.M := FP.N;
   end Gf;
   package G3 is new Gf (G2);
   generic type F is private; function Id (X : F) return F;
   function Id (X : F) return F is
      Y : F := X; type A is array (1 .. 3) of F;
      Z : A := (others => X);
   begin
      if Z /= A'(others => Y) then raise Program_Error; end if;
      return Z (2);
   end Id;
   function IdT is new Id (T);
   function IdE is new Id (E);
   generic type F is private; package Bad is X : null or F; end Bad;
   function Fk (X : null or MV) return null or V is (if X = R1 then
     1 else null);
   Pf : Fn := Fk'Unrestricted_Access;
begin
   Put_Line (Boolean'Image (T1 = 4 and A = 4 and B = 2 and C = 7));
   Put_Line (Boolean'Image (G.F (3, 9) = Q));
   Put_Line (Boolean'Image (G2.X = Q and G2.Z = 4 and G3.S = R2 and G3.Ok));
   Put_Line (Boolean'Image (IdT (null) = null and IdT (3) = 3 and IdE
     (P) = P));
   Put_Line (Boolean'Image (Pf (R1) = 1 and Pf (null) = null));
   begin B := T1; Put_Line
     ("bad"); exception when Constraint_Error => Put_Line ("CE"); end;
end Opt_Type_Gen;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_type_gen_p.ads support/opt_type_gen_g.ads
--  WITH: support/opt_type_gen_g.adb
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: CE
--  TEST: run -gnatX0 -gnata -O2 -gnatN
--  WITH: support/opt_type_gen_p.ads support/opt_type_gen_g.ads
--  WITH: support/opt_type_gen_g.adb
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: CE
