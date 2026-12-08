package body Opt_Payload is

   procedure Initialize (C : in out Counted) is
   begin
      Live := Live + 1;
   end Initialize;

   procedure Adjust (C : in out Counted) is
   begin
      Live := Live + 1;
   end Adjust;

   procedure Finalize (C : in out Counted) is
   begin
      Live := Live - 1;
   end Finalize;

end Opt_Payload;
