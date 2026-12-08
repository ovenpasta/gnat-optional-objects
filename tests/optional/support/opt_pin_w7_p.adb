package body Opt_Pin_W7_P is
   overriding procedure Adjust (O : in out C) is
   begin
      if O.Kill then
         O.Kill := False;
         X.Left := null;   --  releases a block the deep copy still has to read
      end if;
   end Adjust;
end Opt_Pin_W7_P;
