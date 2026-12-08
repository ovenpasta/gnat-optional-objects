with Cov_Pk; use Cov_Pk;
package body Cov_Hnd_Pkg_P is
begin
   Reset;
   begin
      raise Tasking_Error;
   exception
      when Ex : others =>
         Touch (X.S);
   end;
   Report ("no exception");
exception
   when Program_Error => Report ("PE ok");
end Cov_Hnd_Pkg_P;
