separate (Opt_Generic_Stub)
package body P is
   U : null or L;
   K : null or C;
   procedure Go is
   begin
      U := L'(Z => 8);
      K := Green;
      Put_Line ("P " & Boolean'Image (U = L'(Z => 8))
                & " " & Boolean'Image (K = Green));
      U := null;
   end Go;
end P;
