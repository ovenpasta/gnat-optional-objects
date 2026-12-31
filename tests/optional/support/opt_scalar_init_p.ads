--  Support of opt_scalar_init.adb

package Opt_Scalar_Init_P is
   type T is range 0 .. 9 with Default_Value => 4;
   type D is new T;
   type P is range 0 .. 9;
   subtype N is null or T;
   type A is array (1 .. 3) of null or P;
   type AD is array (1 .. 2) of P with Default_Component_Value => 3;
   type AO is array (1 .. 2) of null or P;
   type R is record
      X : null or T;
      Y : null or D;
      Z : null or P := 5;
      W : null or P;
      B : null or Boolean;
   end record;
   function Make (I : Integer) return R;
   G : null or P;
   GR : R;
   GA : A;
end Opt_Scalar_Init_P;
