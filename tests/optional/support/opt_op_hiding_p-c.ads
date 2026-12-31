package Opt_Op_Hiding_P.C is
   function In_Child_Spec (Q : P := 5) return P is (Q * 2);
   function In_Child_Body (Q : P) return P;
end Opt_Op_Hiding_P.C;
