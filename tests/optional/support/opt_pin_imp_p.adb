package body Opt_Pin_Imp_P is
   overriding procedure Finalize (O : in out C) is
   begin
      if O.Kill then
         O.Kill := False;
         X := null;     --  releases the storage that holds O
      end if;
   end Finalize;
end Opt_Pin_Imp_P;
