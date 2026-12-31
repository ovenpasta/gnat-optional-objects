--  The left operand of a short circuit is always evaluated: a statically null
--  operand is an error there. This is the only error of the program, as the
--  operand is wrapped by the resolution only if the expander is active.

procedure Opt_Predef_Short_Null_Reject is
   Max : constant null or Integer := null;
   K   : Integer := 1;
   B   : Boolean;
begin
   B := Max > 3 and then K > 1;
end Opt_Predef_Short_Null_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_predef_short_null_reject.adb:10:13: error: static expression with null operand raises Constraint_Error
--  ERRORS: 1
