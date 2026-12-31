--  Uses of scalar optionals that are not supported yet: all are rejected

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Scalar_Reject is
   package P is
      type T is private;
   private
      type T is range 1 .. 10;
   end P;

   package body P is
      Hidden : null or T;
   end P;

   type Int_Acc is access Integer;

   type Rec is record
      A : null or Integer;
   end record;

   X  : null or Integer;
   Y  : null or Natural;
   Z  : null or Integer range 1 .. 5;
   A  : null or Int_Acc;
   R  : Rec;
   Re : Integer renames X;
   I  : Integer;
   B  : Boolean;
begin
   I := X'Move;
   B := Boolean (X);
   X := (True, 5);
end Opt_Scalar_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_reject.adb:13:24: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_scalar_reject.adb:25:17: error: null inclusion is not yet supported for access types
--  EXPECT: opt_scalar_reject.adb:27:25: error: cannot rename part of optional object
--  EXPECT: opt_scalar_reject.adb:31:10: error: attribute "Move" is not yet supported for optional scalar objects
--  EXPECT: opt_scalar_reject.adb:32:09: error: invalid conversion, not compatible with type null or "Standard.Integer" defined in package Standard
--  EXPECT: opt_scalar_reject.adb:33:09: error: expected type "Standard.Integer"
--  EXPECT: opt_scalar_reject.adb:33:09: error: found a composite type
--  ERRORS: 7
