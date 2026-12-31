package body Opt_Op_Hiding_P is
   function In_Body (Q : P) return P is (Q * 2);
   procedure In_Subunit (Q : P; R : out P) is separate;
end Opt_Op_Hiding_P;
