--  Library-level instances of a generic unit with optional types of types
--  declared in other units: used to crash the compiler

--  TEST: run -gnatX0
--  WITH: support/opt_li_types.ads support/opt_li_other.ads
--  WITH: support/opt_li_g.ads support/opt_li_g.adb
--  WITH: support/opt_li_inst.ads support/opt_li_inst_2.ads
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  1 2 s 1FALSE
--  OUTPUT:  5 6 s 5FALSE
--  OUTPUT:  1 7

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_li_types.ads support/opt_li_other.ads
--  WITH: support/opt_li_g.ads support/opt_li_g.adb
--  WITH: support/opt_li_inst.ads support/opt_li_inst_2.ads
--  OUTPUT: null
--  OUTPUT:  1 2 s 1FALSE
--  OUTPUT:  5 6 s 5FALSE
--  OUTPUT:  1 7

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Li_Inst;
with Opt_Li_Inst_2;
with Opt_Li_Other;
with Opt_Li_Types;

procedure Opt_Generic_Library_Inst is
   X : null or Opt_Li_Other.S;
begin
   Put_Line (Opt_Li_Inst.Image);
   Opt_Li_Inst.Set (Opt_Li_Other.S'(C => 9), 1);
   Put_Line (Opt_Li_Inst.Image);
   Opt_Li_Inst_2.Set (Opt_Li_Types.R'(C => 7), 5);
   Put_Line (Opt_Li_Inst_2.Image);
   X := Opt_Li_Inst.X;
   Opt_Li_Inst.X := null;
   Put_Line (X.C'Image & Opt_Li_Inst_2.Z.C'Image);
   Opt_Li_Inst.Y   := null;
   Opt_Li_Inst.Z   := null;
   Opt_Li_Inst.A   := null;
   Opt_Li_Inst_2.X := null;
   Opt_Li_Inst_2.Y := null;
   Opt_Li_Inst_2.Z := null;
   Opt_Li_Inst_2.A := null;
end Opt_Generic_Library_Inst;
