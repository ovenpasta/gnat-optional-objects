--  Here, P is private in the visible part only, whereas F, which is derived
--  from it, stays private in the body

package Opt_Private_Scalar_Pkg.Child is
   type F is new P;
   function Test return Boolean;
end Opt_Private_Scalar_Pkg.Child;
