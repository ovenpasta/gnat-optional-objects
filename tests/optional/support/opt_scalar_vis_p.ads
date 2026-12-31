--  See opt_scalar_vis.adb

package Opt_Scalar_Vis_P is
   type T is range 1 .. 10;
   type R is record
      A : Integer := 1;
   end record;
   type U is record
      A : Integer := 1;
   end record;
   function "=" (L, R : U) return Boolean is (L.A = R.A + 1);
   type Acc is access R;
   type Rec is record
      V : null or T := 4;
   end record;

   X, Y : null or T := 3;
   VR   : null or R := R'(A => 4);

   function Get return null or T;

   --  The first ones are not null, the second ones are

   function FT return T;
   function FT return null or T;
   function FR return R;
   function FR return null or R;
   function FU return U;
   function FU return null or U;
   function FI return Integer;
   function FI return null or R;
   function FA return Acc;
   function FA return null or R;
end Opt_Scalar_Vis_P;
