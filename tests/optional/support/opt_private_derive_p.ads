--  For opt_private_derive_ops: operations declared in the private part

package Opt_Private_Derive_P is
   type P is private;
   function Make (I : Integer) return P;

   type V is null or range 0 .. 100;
   function Make_V (I : Integer) return V;

   type C is null or (Red, Green, Blue);

private
   type P is null or range 0 .. 100;
   function "-" (A, B : P) return P;
   function Hidden (X : P) return Integer;

   function "-" (A, B : V) return V;
   function Hidden (X : V) return Integer;

   function "<" (A, B : C) return Boolean;
   function Hidden (X : C) return Integer;
end Opt_Private_Derive_P;
