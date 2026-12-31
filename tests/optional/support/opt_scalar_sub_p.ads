--  See opt_scalar_sub_unit.adb

package Opt_Scalar_Sub_P is
   function Id (X : Integer) return Integer;
   subtype Dyn is Integer range Integer'Value ("1") .. Integer'Value ("10");
   subtype Opt_Nat is null or Natural;
   subtype Opt_Dyn is null or Dyn;

   V1 : null or Natural := 1;
   V2 : null or Dyn     := 2;
   V3 : null or Integer range 3 .. 30 := 3;
   V4 : null or Integer range Integer'Value ("4") .. Integer'Value ("40") := 4;

   type Rec is record
      A : null or Natural;
      B : null or Integer range 1 .. 5 := 5;
      C : null or Dyn;
   end record;

   function Get (X : null or Integer) return null or Positive;
   procedure Set (X : out null or Integer; To : null or Integer);

   type Acc is access procedure (X : null or Natural);
   procedure Nat (X : null or Natural) is null;

   generic
      type T is private;
      with function Conv (X : null or Integer) return T;
   package Gen is
      V : T;
      procedure Put (X : null or Integer);
   end Gen;

   generic
      Low : Integer;
   package Gen_Low is
      subtype From_Low is Integer range Low .. Integer'Last;
      V : null or From_Low;
      W : null or Integer range Low .. 100;
      procedure Put (X : null or Integer);
   end Gen_Low;
end Opt_Scalar_Sub_P;
