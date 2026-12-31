with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Inherit_W.C is
   procedure Hs (X : null or U2) is begin Put_Line ("Hs U2"); end;
   procedure Go is
      D1 : null or D := Mk (4); Y : null or U2 := Hf (4);
   begin
      Hid (D1); Hidp (D'(D1)); Hs (X); Hs (Y);
      begin X := Hf (7); exception when Constraint_Error => Put_Line ("CE");
      end;
   end;
end Opt_Inherit_W.C;
