package body Opt_Wp_A.Util is
   V : null or T;
   W : null or C;
   U : null or P;
   procedure Set (X : null or T; Y : null or C; Z : null or P) is
   begin
      V := X;
      W := Y;
      U := Z;
   end Set;
   function Get return null or T is (V);
   function Has_C (Y : null or C) return Boolean is (W = Y and then U /= null);
end Opt_Wp_A.Util;
