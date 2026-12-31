limited with Opt_Type_Misc_Q;
package Opt_Type_Misc_P is
   type T is null or range 1 .. 5;
   type E is null or (Aa, Bb);
   type Acc is access all Opt_Type_Misc_Q.U;
   procedure Show (X : access Opt_Type_Misc_Q.U);
   procedure Show2 (X : Opt_Type_Misc_Q.U);
   type Rec is record A : access Opt_Type_Misc_Q.U; end record;
end Opt_Type_Misc_P;
