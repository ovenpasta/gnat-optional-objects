with Ada.Finalization;
package Cov_Ctl_P is
   type Ctl is new Ada.Finalization.Controlled with record
      Armed : Boolean := False;
   end record;
   overriding procedure Finalize (C : in out Ctl);
   function Make return Ctl;
   function Use2 (S : String; C : Ctl) return Integer;
end Cov_Ctl_P;
