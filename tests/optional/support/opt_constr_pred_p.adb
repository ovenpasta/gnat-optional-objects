package body Opt_Constr_Pred_P is
   function Not_Seven (X : null or Integer) return Boolean is
   begin
      Calls := Calls + 1;
      return X /= 7;
   end Not_Seven;

   package body Gen is
      procedure Set (V : Opt_Int; K : Positive) is
         F : Loc range 1 .. 9;
      begin
         case K is
            when 1 => B := V;
            when 2 => D := V;
            when others => F := V;
         end case;
      end Set;
   end Gen;
end Opt_Constr_Pred_P;
