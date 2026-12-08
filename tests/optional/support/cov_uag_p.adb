with Cov_Pk;
package body Cov_Uag_P is
   procedure Add (B : in out Box; C : Character) is
   begin
      if B.Count = 0 then Cov_Pk.Kill; end if;
      B.Count := B.Count + 1;
      B.Last := C;
   end Add;
end Cov_Uag_P;
