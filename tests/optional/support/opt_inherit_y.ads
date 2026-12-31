package Opt_Inherit_Y is
   type A is array (Positive range <>) of Integer;
   type V (N : Natural) is record K : Integer := N; end record;
private
   procedure H (X : null or A);
   procedure H (X : null or V);
   function F return null or A;
end Opt_Inherit_Y;
