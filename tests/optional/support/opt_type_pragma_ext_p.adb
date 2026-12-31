with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Type_Pragma_Ext_P is
   procedure Pa (X : Integer) is
   begin
      Put_Line ("Pa" & X'Image);
   end Pa;

   procedure Pb (X : Integer) is
   begin
      Put_Line ("Pb" & X'Image);
   end Pb;
end Opt_Type_Pragma_Ext_P;
