--  For opt_generic_global.adb: a generic child unit

generic
package Opt_Generic_Global_P.C is
   X : null or R := (A => 5);
   Y : null or Opt_Generic_Global_P.R := X;
   procedure Set (Z : null or R);
end Opt_Generic_Global_P.C;
