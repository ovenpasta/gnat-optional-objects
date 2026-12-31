package body Opt_Formal_Op_G is
   function Neg (L : T) return T is (-L);
   function Mul (L, R : T) return T is (L * R);
   function Less (L, R : T) return Boolean is (L < R);
   function Add_1 (L : W) return W is (L + 1);
   function Call_F (L : T) return T is (F (L));

   function Call_Q (L : T) return Integer is
      N : Integer;
   begin
      Q (L, N);
      return N;
   end Call_Q;

   function Ren (L, R : T) return T is
      function Plus (A, B : T) return T renames "+";
   begin
      return Plus (L, R);
   end Ren;

   function Add (L, R : U) return U is
   begin
      return L + R;
   end Add;

   function Inner (L : T) return T is (L + L);
end Opt_Formal_Op_G;
