package body Opt_Type_Gen_G is
   function F (X : null or Opt_Type_Gen_P.V;
   Y : null or LV) return null or Opt_Type_Gen_P.VE is
      H : null or Opt_Type_Gen_P.V := X;
      K : null or LV := Y;
      package In2 is new In1 (Opt_Type_Gen_P.T, H);
      use In2;
   begin
      if In2.X = H and In2.Y = C and In2.Z = A and N = R2 and K /= null then
         return Opt_Type_Gen_P.Q;
      end if;
      return null;
   end F;
end Opt_Type_Gen_G;
