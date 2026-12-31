--  "&" is not supported yet on scalar optionals, with the optional on either
--  side (see opt_scalar_ops for the other operators)

procedure Opt_Scalar_Ops_Reject is
   Ch : null or Character := 'a';
   S : String (1 .. 2) := "ab";
begin
   S := Ch & 'b';
   S := 'b' & Ch;
   S := "a" & Ch;
   S := Ch & Ch;
end Opt_Scalar_Ops_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_ops_reject.adb:8:12: error: operator "&" is not yet supported for optional scalar objects
--  EXPECT: opt_scalar_ops_reject.adb:9:13: error: operator "&" is not yet supported for optional scalar objects
--  EXPECT: opt_scalar_ops_reject.adb:10:13: error: operator "&" is not yet supported for optional scalar objects
--  EXPECT: opt_scalar_ops_reject.adb:11:12: error: operator "&" is not yet supported for optional scalar objects
--  ERRORS: 4
