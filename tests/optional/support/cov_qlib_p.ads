with Cov_Pk; use Cov_Pk;
package Cov_Qlib_P is
   D0 : constant Boolean := Reset_B;
   B  : Boolean := (for all C of X.S => Id (C) and then C /= 'J');
end Cov_Qlib_P;
