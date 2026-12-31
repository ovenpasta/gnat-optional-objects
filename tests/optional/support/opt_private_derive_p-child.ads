--  The operations of the private part of the parent are inherited, and are
--  visible in the body of the child

package Opt_Private_Derive_P.Child is
   type DP is new P;
   type DV is new V;
   type DC is new C;

   function Test return Boolean;
end Opt_Private_Derive_P.Child;
