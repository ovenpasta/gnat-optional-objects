package body Opt_Count is

   procedure Initialize (C : in out Item) is
   begin
      Live := Live + 1;
   end Initialize;

   procedure Adjust (C : in out Item) is
   begin
      if Fail_Copy then
         raise Program_Error;
      end if;
      Live := Live + 1;
      Copies := Copies + 1;
   end Adjust;

   procedure Finalize (C : in out Item) is
   begin
      Live := Live - 1;
      Finals := Finals + 1;
   end Finalize;

   procedure Reset is
   begin
      Copies := 0;
      Finals := 0;
   end Reset;

end Opt_Count;
