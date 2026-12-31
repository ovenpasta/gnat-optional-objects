package Opt_Inherit_V is
   type R is record K : Integer := 1; end record;
   procedure Pub (X : null or R);
private
   procedure Hid (X : null or R);
   procedure Hidp (X : R);
end Opt_Inherit_V;
