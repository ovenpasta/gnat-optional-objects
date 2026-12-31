package body Opt_Op_Hiding_G is
   function Global (Q : K) return K is
   begin
      return Q + 1;
   end Global;

   function Global_Opt (Q : K) return null or K is
   begin
      return Q + 1;
   end Global_Opt;

   function Local (Q : L) return L is (Q + 1);
   function Formal (Q : T) return T is (Q + 1);
end Opt_Op_Hiding_G;
