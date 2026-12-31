--  See opt_scalar_preelab.adb

package Opt_Scalar_Preelab_P with Preelaborate is
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;
   type Plain is record
      X : Even := 4;
   end record;
   type Rec is record
      X : null or Even := 4;
      Y : null or Positive := 5;
      Z : null or Even;
   end record;
   P : Plain;
   R : Rec;
   V : null or Even := 6;
end Opt_Scalar_Preelab_P;
