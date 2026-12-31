package body Opt_Generic_Global_P.C is
   procedure Set (Z : null or R) is
      T : constant null or R := Z;
   begin
      X := T;
   end Set;
end Opt_Generic_Global_P.C;
