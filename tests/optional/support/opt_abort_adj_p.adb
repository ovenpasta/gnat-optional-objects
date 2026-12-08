package body Opt_Abort_Adj_P is
   overriding procedure Adjust (O : in out C) is
   begin
      In_Adjust := True;
      O.N := O.N + 1;
      for K in 1 .. 20 loop
         declare begin
            Scratch := Src;     --  abort polling points (Abort_Undefer)
            Scratch := null;
         end;
      end loop;
      In_Adjust := False;
   end Adjust;
end Opt_Abort_Adj_P;
