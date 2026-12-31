with Opt_Type_Misc_Q;
use Opt_Type_Misc_Q;
with Ada.Text_IO;
use Ada.Text_IO;
package body Opt_Type_Misc_P is
   procedure Show (X : access Opt_Type_Misc_Q.U) is
   begin
      if X.all = null then Put_Line ("null");
      elsif X.all = 3 then Put_Line ("3"); end if;
      X.all := 4;
   end Show;
   procedure Show2 (X : Opt_Type_Misc_Q.U) is
   begin
      if X = null then Put_Line ("null"); elsif X = 4 then Put_Line ("4");
      end if;
   end Show2;
end Opt_Type_Misc_P;
