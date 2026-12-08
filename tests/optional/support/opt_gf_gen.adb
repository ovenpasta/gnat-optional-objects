package body Opt_Gf_Gen is
   function Rev (N : in out null or Node) return null or Node is
      R, T : null or Node;
   begin
      while N /= null loop
         T := N.Next'Move;
         N.Next := R'Move;
         R := N'Move;
         N := T'Move;
      end loop;
      return R'Move;
   end Rev;
end Opt_Gf_Gen;
