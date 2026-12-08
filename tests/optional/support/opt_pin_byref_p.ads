--  Support of opt_pin_byref_elementary.adb: subprograms whose elementary in
--  parameter is passed by reference (explicitly aliased, convention
--  Fortran, mechanism Reference) or by copy, which release X.

package Opt_Pin_Byref_P is
   type Arr is array (1 .. 64) of aliased Integer;
   type Rec is record
      F : aliased Integer := 0;
      A : Arr := (others => 0);
   end record;
   X : null or Rec;

   procedure P_Aliased (V : aliased Integer);
   function G_Aliased (V : aliased Integer) return Integer;
   procedure P_Fortran (V : Integer) with Convention => Fortran;
   procedure P_Mech (V : Integer);
   pragma Export_Procedure (P_Mech, Mechanism => (V => Reference));
   function G_Copy (V : Integer) return Integer;
end Opt_Pin_Byref_P;
