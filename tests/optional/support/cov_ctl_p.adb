with Cov_Pk;
package body Cov_Ctl_P is
   overriding procedure Finalize (C : in out Ctl) is
   begin
      if C.Armed then
         C.Armed := False;
         Cov_Pk.Kill;
      end if;
   end Finalize;
   function Make return Ctl is
   begin
      return (Ada.Finalization.Controlled with Armed => True);
   end Make;
   function Use2 (S : String; C : Ctl) return Integer is
   begin
      Cov_Pk.Report ("in Use2: " & S (S'First .. S'First + 3));
      return 1;
   end Use2;
end Cov_Ctl_P;
