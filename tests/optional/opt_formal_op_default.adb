--  A subprogram of the ancestor of a formal derived type, called with null
--  removed (see opt_formal_op): the omitted actuals have the default
--  expressions of the name that is called, which may be a renaming with other
--  ones and with other names of the formals; they are evaluated once

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_formal_dflt_p.ads support/opt_formal_dflt_p.adb
--  VALGRIND
--  OUTPUT: done

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_formal_dflt_p.ads support/opt_formal_dflt_p.adb
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Formal_Dflt_P; use Opt_Formal_Dflt_P;
procedure Opt_Formal_Op_Default is
   procedure Check (Name : String; Value, Expected, Count : Integer) is
   begin
      if Value /= Expected or else Calls /= Count then
         Put_Line ("FAILED " & Name & Value'Image & Calls'Image);
      end if;
      Calls := 0;
   end Check;

   generic
      type T is new K;
      Name : String;
   package G is
      function Ra
        (L : T; M : Integer := Next (7); N : Integer := 8) return T renames F;
      function Rb
        (N : T; L : Integer := 2; M : Integer := Next (3)) return T renames F;
      function Rc
        (N : T; L : Integer := 4; M : Integer := Next (9)) return T renames Rb;
      procedure Rp (M : T; L : out Integer; O : Integer := 2) renames P;
      procedure Test;
   end G;

   package body G is
      procedure Test is
         X : constant T := 1;
         O : Integer;
      begin
         Check (Name & " F", Integer (F (X)), 156, 2);
         Check (Name & " F named", Integer (F (N => 3, L => X)), 153, 1);
         Check (Name & " Ra", Integer (Ra (X)), 178, 1);
         Check (Name & " Ra named", Integer (Ra (N => 1, L => X)), 171, 1);
         Check (Name & " Rb", Integer (Rb (X)), 123, 1);
         Check (Name & " Rb named", Integer (Rb (M => 1, N => X)), 121, 0);
         Check (Name & " Rc", Integer (Rc (X)), 149, 1);
         P (X, O);
         Check (Name & " P", O, 104, 1);
         Rp (X, O);
         Check (Name & " Rp", O, 102, 0);
         Rp (L => O, M => X);
         Check (Name & " Rp named", O, 102, 0);
      end Test;
   end G;

   type D is new K;
   package G1 is new G (K, "K");
   package G2 is new G (D, "D");
begin
   G1.Test;
   G2.Test;
   Check ("outside", Integer (G2.Ra (1)), 178, 1);
   Put_Line ("done");
end Opt_Formal_Op_Default;
