package body Opt_Private_Derive_P is
   function Make (I : Integer) return P is (P (I));
   function Make_V (I : Integer) return V is (V (I));

   function "-" (A, B : P) return P is (44);
   function "-" (A, B : V) return V is (44);
   function "<" (A, B : C) return Boolean is (A = null);

   function Hidden (X : P) return Integer is
     (if X = null then -1 else Integer (X));
   function Hidden (X : V) return Integer is
     (if X = null then -1 else Integer (X));
   function Hidden (X : C) return Integer is
     (if X = null then -1 else C'Pos (X));
end Opt_Private_Derive_P;
