package body Opt_Inherit_V.C is
   procedure Go is
      X : null or D := D'(K => 4);
      Y : null or E;
      Z : null or F;
   begin
      Pub (X); Pub (Y); Pub (Z);
      Hidp (E'(K => 4));
      Hid (Y);
   end;
end Opt_Inherit_V.C;
