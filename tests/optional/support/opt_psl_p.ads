--  Private types without any subprogram, and a library package without body
--  that holds objects of null inclusions of nested ones (see
--  opt_private_scalar_link.adb)

package Opt_Psl_P is
   type Hidden is private;
   type Hidden_Enum is private;
   type Hidden_Acc is private;
   type Hidden_Rec is private;

   package Inner is
      type Num is private;
      type Enum is private;
   private
      type Num is range 0 .. 9 with Default_Value => 4;
      type Enum is (A, B, C) with Default_Value => B;
   end Inner;

   In_Lib   : null or Inner.Num;
   In_Lib_E : null or Inner.Enum := null;

private
   type Hidden is new Integer with Default_Value => 5;
   type Hidden_Enum is (Red, Green, Blue) with Default_Value => Blue;
   for Hidden_Enum use (Red => 3, Green => 7, Blue => 100);
   type Hidden_Acc is access Integer;
   type Hidden_Rec is record
      I : Integer := 6;
   end record;
end Opt_Psl_P;
