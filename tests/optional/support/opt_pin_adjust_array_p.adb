package body Opt_Pin_Adjust_Array_P is
   overriding procedure Adjust (O : in out C) is
   begin
      if O.Kill then
         O.Kill := False;
         X.K (1).Sub := null;   --  releases a block the copy still has to read
      end if;
   end Adjust;
end Opt_Pin_Adjust_Array_P;
