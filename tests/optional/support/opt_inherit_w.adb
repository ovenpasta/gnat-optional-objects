with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Inherit_W is
   function Mk (K : Integer) return R is ((K => K));
   procedure Hid (X : null or R) is begin Put_Line ("Hid" & X.K'Image); end;
   procedure Hidp (X : R) is begin Put_Line ("Hidp" & X.K'Image); end;
   function Hf (K : Integer) return null or S is (S (K));
   procedure Hs (X : null or S) is begin Put_Line ("Hs" & S'(X)'Image); end;
end Opt_Inherit_W;
