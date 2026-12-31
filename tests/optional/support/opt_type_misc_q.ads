limited with Opt_Type_Misc_P;
package Opt_Type_Misc_Q is
   type U is null or range 1 .. 5;
   type Acc is access all Opt_Type_Misc_P.T;
   procedure Show (X : access Opt_Type_Misc_P.E);
end Opt_Type_Misc_Q;
