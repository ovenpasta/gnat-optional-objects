package body Opt_Pin_Legit_Ctl is
   overriding procedure Initialize (C : in out Counted) is
   begin
      Live := Live + 1;
   end Initialize;
   overriding procedure Adjust (C : in out Counted) is
   begin
      Live := Live + 1;
      Adjusted := Adjusted + 1;
   end Adjust;
   overriding procedure Finalize (C : in out Counted) is
   begin
      Live := Live - 1;
   end Finalize;
end Opt_Pin_Legit_Ctl;
