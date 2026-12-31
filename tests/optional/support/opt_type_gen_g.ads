with Opt_Type_Gen_P;
generic
   Init : Opt_Type_Gen_P.T;
package Opt_Type_Gen_G is
   A : null or Opt_Type_Gen_P.V := Init;
   --  this is Opt_Type_Gen_P.T itself
   B : null or Opt_Type_Gen_P.W := 2;
   type L is null or range 1 .. 9;
   subtype LV is not null L;
   C : null or LV := 7;
   function F (X : null or Opt_Type_Gen_P.V;
   Y : null or LV) return null or Opt_Type_Gen_P.VE;
   generic
      type F is private;
      D : F;
   package In1 is
      X : F := D;
      Y : null or LV := C;
      Z : null or Opt_Type_Gen_P.V := A;
      type M is null or (R1, R2);
      subtype MV is not null M;
      N : null or MV := R2;
      type Fn is
        access function (X : null or MV) return null or Opt_Type_Gen_P.V;
   end In1;
end Opt_Type_Gen_G;
