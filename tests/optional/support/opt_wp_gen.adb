package body Opt_Wp_Gen is
   function Check return Boolean is
      L, V : null or E;
   begin
      if L /= null then
         return False;
      end if;
      L := Val;
      V := L;
      return V = L and then V = Val;
   end Check;
end Opt_Wp_Gen;
