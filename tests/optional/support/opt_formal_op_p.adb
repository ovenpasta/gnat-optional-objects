package body Opt_Formal_Op_P is
   function F (L : null or K) return null or K is
   begin
      return 53;
   end F;

   procedure Q (L : null or K; N : out Integer) is
   begin
      N := 54;
   end Q;

   function "+" (L, Q : null or R) return null or R is
   begin
      if L = null or else Q = null then
         return null;
      else
         return (X => 60 + L.X + Q.X);
      end if;
   end "+";
end Opt_Formal_Op_P;
