package body Opt_Dtl_H is

   procedure Adjust (X : in out Ctl) is
   begin
      Adjusted := Adjusted + 1;
   end Adjust;

   procedure Finalize (X : in out Ctl) is
   begin
      Finalized := Finalized + 1;
   end Finalize;

end Opt_Dtl_H;
