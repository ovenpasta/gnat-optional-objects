--  A type derived, in a generic unit, from a formal type derived from R
--  inherits the subprograms with null or R that the formal type has, also in
--  an instance whose actual inherits them with null or D.

--  TEST: run -gnatX0
--  WITH: support/opt_inherit_m.ads support/opt_inherit_m.adb
--  VALGRIND
--  OUTPUT: local B
--  OUTPUT: local C
--  OUTPUT: BTRUE
--  OUTPUT: BFALSE
--  OUTPUT:  2
--  OUTPUT: local B
--  OUTPUT: local C
--  OUTPUT: BTRUE
--  OUTPUT: BFALSE
--  OUTPUT:  2

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_inherit_m.ads support/opt_inherit_m.adb
--  VALGRIND
--  OUTPUT: local B
--  OUTPUT: local C
--  OUTPUT: BTRUE
--  OUTPUT: BFALSE
--  OUTPUT:  2
--  OUTPUT: local B
--  OUTPUT: local C
--  OUTPUT: BTRUE
--  OUTPUT: BFALSE
--  OUTPUT:  2

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_inherit_m.ads support/opt_inherit_m.adb
--  VALGRIND
--  OUTPUT: local B
--  OUTPUT: local C
--  OUTPUT: BTRUE
--  OUTPUT: BFALSE
--  OUTPUT:  2
--  OUTPUT: local B
--  OUTPUT: local C
--  OUTPUT: BTRUE
--  OUTPUT: BFALSE
--  OUTPUT:  2

with Opt_Inherit_M; with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Formal_2 is
   generic
      type T is new Opt_Inherit_M.R;
   package Gp is
      type U is new T;
      procedure B (X : U; Y : null or U);
      procedure Go;
   end Gp;
   package body Gp is
      procedure B (X : U; Y : null or U) is begin Put_Line ("local B"); end;
      procedure Go is
         V : U; O : null or U; Q : null or Opt_Inherit_M.R;
         procedure C (X : in out U;
         Y : in out null or U) is begin Put_Line ("local C"); end;
      begin
         B (V, O); C (V, O); B (V, Q); C (V, Q);
         Q := G (V);
         declare
            type W is new U;
            VW : W; OW : null or W;
         begin
            B (VW, Q);
         end;
      end;
   end Gp;
   type D is new Opt_Inherit_M.R;
   package I1 is new Gp (Opt_Inherit_M.R);
   package I2 is new Gp (D);
begin
   I1.Go; I2.Go;
end Opt_Inherit_Formal_2;
