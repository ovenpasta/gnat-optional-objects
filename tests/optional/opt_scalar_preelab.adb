--  A static value is allowed as the default of a component of type null or S
--  in a preelaborated unit, as for a component of type S, also if S has a
--  dynamic predicate

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Preelab_P; use Opt_Scalar_Preelab_P;
procedure Opt_Scalar_Preelab is
begin
   Put_Line (Integer'Image (R.X) & Integer'Image (R.Y)
             & Boolean'Image (R.Z = null) & Integer'Image (V));
end Opt_Scalar_Preelab;

--  TEST: run -gnatX0
--  WITH: support/opt_scalar_preelab_p.ads
--  OUTPUT:  4 5TRUE 6

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_scalar_preelab_p.ads
--  OUTPUT:  4 5TRUE 6
