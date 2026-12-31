with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Inherit_V is
   procedure Pub (X : null or R) is begin Put_Line ("Pub" & Boolean'Image (X
      = null)); end;
   procedure Hid (X : null or R) is begin Put_Line ("Hid" & Boolean'Image (X
      = null)); end;
   procedure Hidp (X : R) is begin Put_Line ("Hidp"); end;
end Opt_Inherit_V;
