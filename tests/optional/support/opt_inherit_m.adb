with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Inherit_M is
   procedure B (X : R; Y : null or R) is begin Put_Line ("B" & Boolean'Image
      (Y = null)); if Y /= null then Put_Line (Y.K'Image); end if; end;
   procedure C (X : in out R; Y : in out null or R) is begin X.K := X.K + 1;
   Y := X; end;
   function G (X : R) return null or R is begin return X; end;
end Opt_Inherit_M;
