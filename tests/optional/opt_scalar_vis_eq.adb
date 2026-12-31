--  Predefined equality of optional types: F = F with F overloaded, one of
--  the functions returning null or T, is the equality of T where that is
--  visible, wherever the wrapper of T was declared. The same in a generic unit
--  and in its instance. See opt_scalar_vis_eq_reject.adb for the other case.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Vis_Eq_P;
procedure Opt_Scalar_Vis_Eq is
   package Q is type U is range 1 .. 100; end Q;
   generic
   package G is procedure P; end G;
   package body G is
      function F return Q.U is begin Put ("F U "); return 1; end F;
      function F return null or Q.U is begin Put ("F oU "); return null; end F;
      function H return Opt_Scalar_Vis_Eq_P.T is begin Put ("H T "); return 1; end H;
      function H return null or Opt_Scalar_Vis_Eq_P.T is begin Put ("H oT "); return null; end H;
      procedure P is
      begin
         declare
            use type Q.U; use type Opt_Scalar_Vis_Eq_P.T;
         begin
            Put_Line (Boolean'Image (F = F));
            Put_Line (Boolean'Image (H = H));
         end;
      end P;
   end G;
   package I is new G;
begin
   I.P;
end Opt_Scalar_Vis_Eq;

--  TEST: run -gnatX0
--  WITH: support/opt_scalar_vis_eq_p.ads
--  OUTPUT: F U F U TRUE
--  OUTPUT: H T H T TRUE
