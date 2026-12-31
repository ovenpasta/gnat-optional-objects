package Opt_Inherit_W is
   type R is private;
   type S is range 1 .. 10;
   function Mk (K : Integer) return R;
private
   type R is record K : Integer := 1; end record;
   procedure Hid (X : null or R);
   procedure Hidp (X : R);
   function Hf (K : Integer) return null or S;
   procedure Hs (X : null or S);
end Opt_Inherit_W;
