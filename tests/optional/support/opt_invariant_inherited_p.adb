package body Opt_Invariant_Inherited_P is

   function Valid (X : Root) return Boolean is
   begin
      Checks := Checks + 1;
      return X.A > 0 or else not Strict;
   end Valid;

   procedure Set (X : in out Root; I : Integer) is
   begin
      X.A := I;
   end Set;

end Opt_Invariant_Inherited_P;
