package body Opt_Wp_Par.Kid is
   V : null or T;
   W : null or Opt_Wp_Par.C;
   U : null or E;
   procedure Set (X : null or T; Y : null or C; Z : null or E) is
   begin
      V := X;
      W := Y;
      U := Z;
   end Set;
   function Get return null or T is (V);
   function Get_C return null or C is (W);
   function Get_E return null or E is (U);
end Opt_Wp_Par.Kid;
