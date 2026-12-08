package body Opt_Pin_W8_P is
   function "=" (L, R : Node) return Boolean is
   begin
      O1 := null;            --  releases the block L designates
      return L.S = R.S;      --  reads it
   end "=";
end Opt_Pin_W8_P;
