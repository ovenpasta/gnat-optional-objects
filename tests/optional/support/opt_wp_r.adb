with Opt_Wp_B; use Opt_Wp_B;
package body Opt_Wp_R is
   type D is record F : T; end record;
   package body G is
      V : null or T;
      Z : null or D;
      function Check return Boolean is
         L : null or T;
         M : null or C;
      begin
         if L /= null or else M /= null then
            return False;
         end if;
         L := T'(7, "xyz");
         V := L;
         M := Green;
         Z := D'(F => (8, "zzz"));
         return V = L and then V = T'(7, "xyz") and then M = Green
           and then Z.F.A = 8;
      end Check;
   end G;
end Opt_Wp_R;
