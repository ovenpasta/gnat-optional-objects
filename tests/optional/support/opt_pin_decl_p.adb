package body Opt_Pin_Decl_P is
   function Boom (V : Rec) return Integer is
   begin
      if V.F > 0 then raise Constraint_Error with "boom"; end if;
      return 0;
   end Boom;
   function Boom2 (V : Arr) return Integer is
   begin
      if V (1) > 0 then raise Constraint_Error with "boom2"; end if;
      return 0;
   end Boom2;
end Opt_Pin_Decl_P;
