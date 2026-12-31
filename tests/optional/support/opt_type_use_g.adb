with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Type_Use_G is
   procedure Test is
   begin
      Put_Line (Boolean'Image (R and then S = 3 and then S /= 4
        and then Inner.T));
   end Test;
end Opt_Type_Use_G;
