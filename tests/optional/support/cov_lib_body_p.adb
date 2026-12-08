with Cov_Pk; use Cov_Pk;
package body Cov_Lib_Body_P is
begin
   Reset;
   Touch (X.S);
   Report ("no exception");
exception
   when Program_Error => Report ("PE ok");
end Cov_Lib_Body_P;
