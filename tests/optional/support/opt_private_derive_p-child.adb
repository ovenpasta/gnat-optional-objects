package body Opt_Private_Derive_P.Child is
   function Test return Boolean is
      A, N : DP;
      B    : DV := 7;
      E    : DC := Red;

   begin
      A := Make (7);
      A := A - A;
      B := B - 2;

      return Hidden (A) = 44
        and then Hidden (N) = -1
        and then Hidden (B) = 44
        and then Hidden (DV'(null)) = -1
        and then not (E < Blue)
        and then DC'(null) < E
        and then Hidden (E) = 0;
   end Test;
end Opt_Private_Derive_P.Child;
