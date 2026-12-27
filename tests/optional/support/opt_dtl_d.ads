--  For opt_derive_tagged_link.adb: derived types with their wrappers in their
--  own package, and without (Ctl, Tag2)

with Opt_Dtl_H;
package Opt_Dtl_D is
   type Tag is new Opt_Dtl_H.Tag;
   subtype Opt_Tag is null or Tag;
   type Tag2 is private;
   type Ctl is new Opt_Dtl_H.Ctl;
   type Ctl2 is private;
   subtype Opt_Ctl2 is null or Ctl2;
private
   type Tag2 is new Tag;
   type Ctl2 is new Ctl;
end Opt_Dtl_D;
