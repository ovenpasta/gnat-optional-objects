package body Opt_Null_Homograph_P is
   procedure Q (X : in out T) is
   begin
      if X < A2 then
         X := X & X;
      end if;
   end Q;
end Opt_Null_Homograph_P;
