package Opt_Inherit_M is
   type R is record K : Integer := 1; end record;
   procedure B (X : R; Y : null or R);
   procedure C (X : in out R; Y : in out null or R);
   function G (X : R) return null or R;
end Opt_Inherit_M;
