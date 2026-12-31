with Opt_Formal_Op_P;
generic
   type T is new Opt_Formal_Op_P.K;
   type U is new Opt_Formal_Op_P.R;
package Opt_Formal_Op_G is
   type W is new T;
   function Add (L, R : T) return T is (L + R);
   function Neg (L : T) return T;
   function Mul (L, R : T) return T;
   function Less (L, R : T) return Boolean;
   function Add_1 (L : W) return W;
   function Call_F (L : T) return T;
   function Call_Q (L : T) return Integer;
   function Ren (L, R : T) return T;
   function Add (L, R : U) return U;

   generic
      with function "+" (L, R : T) return T is <>;
   function Inner (L : T) return T;
end Opt_Formal_Op_G;
