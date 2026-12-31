--  Homographs with null for opt_null_homograph*.adb

with Opt_Null_Homograph_P; use Opt_Null_Homograph_P;
package Opt_Null_Homograph_Q is
   function F (L : null or R) return Integer is (71);
   function "&" (L : null or T; R : T) return T is (T'(1 => 0));
   function K (L : null or R; M : Integer) return Integer is (M);

private
   function "<" (L, R : null or T) return Boolean is (False);
end Opt_Null_Homograph_Q;
