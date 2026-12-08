package body Opt_Pin_Oom_P is
   overriding procedure Adjust (O : in out C) is
   begin
      O.N := O.N + 1;
   end Adjust;
end Opt_Pin_Oom_P;
