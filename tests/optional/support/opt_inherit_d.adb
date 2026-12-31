with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Inherit_D is
   procedure Dump (X : null or T) is begin Show (X); end;
   function Mk (K : Integer) return T is (T
      (Opt_Inherit_H.Rec'(Opt_Inherit_H.Mk (K))));
   procedure Take (X : null or Incm) is begin Show (X); end;
   procedure Show (X : null or V) is begin Put_Line ("V"); end;
   procedure Go is
      O : null or T := Get (4);
      A : null or TS := Get (4);
      I : null or Incm := Next (Get (4));
      VV : null or V := Get (6);
      procedure Loc (X : in out null or T) is begin Inc (X); end;
   begin
      Dump (O); Show (O); Inc (O); Dump (O); Show (A); Set (A, 5); Show (A);
      Show (I); Take (I); Set (I, 8); Take (I); Loc (O); Dump (O);
      Show (VV); Inc (VV); Def (VV);
   end Go;
end Opt_Inherit_D;
