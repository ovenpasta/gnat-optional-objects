--  Support package of opt_scalar_unit: another unit with the same optional
--  types, which must be the same types

with Opt_Scalar_Unit_P; use Opt_Scalar_Unit_P;

package Opt_Scalar_Unit_Q is
   Other : null or Integer := 8;

   procedure Forward (X : null or Integer);
end Opt_Scalar_Unit_Q;
