with Opt_Wp_B.Kid;
with Opt_Wp_R;
package body Opt_Wp_B is
   package I is new Opt_Wp_R.G;
   function Go return Boolean is (I.Check);
end Opt_Wp_B;
