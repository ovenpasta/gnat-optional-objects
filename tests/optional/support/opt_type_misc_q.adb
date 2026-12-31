with Opt_Type_Misc_P;
use Opt_Type_Misc_P;
with Ada.Text_IO;
use Ada.Text_IO;
package body Opt_Type_Misc_Q is
   procedure Show (X : access Opt_Type_Misc_P.E) is
   begin
      if X.all = Bb then Put_Line ("Bb"); end if;
   end Show;
end Opt_Type_Misc_Q;
