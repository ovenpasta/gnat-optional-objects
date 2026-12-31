with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Inherit_Y is
   procedure H (X : null or A) is begin Put_Line ("H A " & Boolean'Image (X =
      null)); end H;
   procedure H (X : null or V) is begin Put_Line ("H V " & Boolean'Image (X =
      null)); end H;
   function F return null or A is (null);
end Opt_Inherit_Y;
