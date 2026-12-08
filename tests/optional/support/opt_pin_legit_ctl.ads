with Ada.Finalization;
package Opt_Pin_Legit_Ctl is
   Live, Adjusted : Integer := 0;
   type Counted is new Ada.Finalization.Controlled with null record;
   overriding procedure Initialize (C : in out Counted);
   overriding procedure Adjust (C : in out Counted);
   overriding procedure Finalize (C : in out Counted);
end Opt_Pin_Legit_Ctl;
