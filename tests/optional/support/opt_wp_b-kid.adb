package body Opt_Wp_B.Kid is
   V : null or T;
   procedure Set (X : null or T) is
   begin
      V := X;
   end Set;
   function Get return null or T is (V);
end Opt_Wp_B.Kid;
