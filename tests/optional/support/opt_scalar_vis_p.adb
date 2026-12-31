package body Opt_Scalar_Vis_P is
   function Get return null or T is (3);
   function FT return T is (4);
   function FT return null or T is (null);
   function FR return R is ((A => 4));
   function FR return null or R is (null);
   function FU return U is ((A => 4));
   function FU return null or U is (null);
   function FI return Integer is (4);
   function FI return null or R is (null);
   function FA return Acc is (new R);
   function FA return null or R is (null);
end Opt_Scalar_Vis_P;
