with Opt_Type_Use_P;
use type Opt_Type_Use_P.I;
use all type Opt_Type_Use_P.E;
package Opt_Type_Use_C is
   A : Opt_Type_Use_P.I := 4;
   B : Boolean := A = 4 and then Opt_Type_Use_P.E'(Mid) = Mid;
   procedure Test;
end Opt_Type_Use_C;
