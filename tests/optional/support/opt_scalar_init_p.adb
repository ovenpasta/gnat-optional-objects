package body Opt_Scalar_Init_P is
   function Make (I : Integer) return R is
   begin
      return Q : R do
         if I > 0 then
            Q.W := P (I);
         end if;
      end return;
   end Make;
end Opt_Scalar_Init_P;
