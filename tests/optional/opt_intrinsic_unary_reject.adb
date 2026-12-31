--  An optional operand of an intrinsic arithmetic operator whose result type
--  is another one: rejected as an operand without null. This is found by the
--  expansion of the operator, so that there can be no other error here.

procedure Opt_Intrinsic_Unary_Reject is
   type T is range 0 .. 1000;
   type U is range 0 .. 1000;
   function "-" (A : T) return U with Import, Convention => Intrinsic;

   X : null or T := 9;
   Y : U;
begin
   Y := -X;
end Opt_Intrinsic_Unary_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_intrinsic_unary_reject.adb:13:10: error: expected type "U" defined at line 7
--  EXPECT: opt_intrinsic_unary_reject.adb:13:10: error: found type "T" defined at line 6
--  ERRORS: 2
