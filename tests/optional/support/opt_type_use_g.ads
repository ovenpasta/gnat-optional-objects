with Opt_Type_Use_P;
generic
   K : Opt_Type_Use_P.I;
package Opt_Type_Use_G is
   use type Opt_Type_Use_P.I;
   R : Boolean := K = 3;
   S : Opt_Type_Use_P.I := K + 1;
   package Inner is
      use all type Opt_Type_Use_P.E;
      X : Opt_Type_Use_P.E := High;
      T : Boolean := X = High;
   end Inner;
   procedure Test;
end Opt_Type_Use_G;
