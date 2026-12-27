--  For opt_derive_tagged_link.adb: another unit with the same null inclusions

with Opt_Dtl_D;
package Opt_Dtl_U is
   T  : Opt_Dtl_D.Opt_Tag;
   T2 : null or Opt_Dtl_D.Tag2;
   C  : null or Opt_Dtl_D.Ctl;
   C2 : Opt_Dtl_D.Opt_Ctl2;
end Opt_Dtl_U;
