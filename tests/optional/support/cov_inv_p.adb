with Cov_Pk;
package body Cov_Inv_P is
   function Inv (V : T) return Boolean is
   begin
      if V.Armed then
         Y := null;
         Cov_Pk.Kill;
         Cov_Pk.Report ("read after kill: " & V.S (1 .. 4));
      end if;
      return True;
   end Inv;
   procedure Q (V : in out T) is
   begin
      V.Armed := True;
   end Q;
   procedure Reset_Y is
   begin
      Y := (C => <>);
   end Reset_Y;
end Cov_Inv_P;
