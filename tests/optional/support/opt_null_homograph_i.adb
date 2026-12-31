package body Opt_Null_Homograph_I is
   procedure Set (X : in out Inv; I : Integer) is
   begin
      X.C (1) := I;
   end Set;
end Opt_Null_Homograph_I;
