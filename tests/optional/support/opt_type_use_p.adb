with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Type_Use_P is
   procedure Show (X : I) is
   begin
      Put_Line ("Show" & I'Image (X));
   end Show;

   procedure Show_Value (X : not null I) is
   begin
      Put_Line ("Show_Value" & I'Image (X));
   end Show_Value;
end Opt_Type_Use_P;
