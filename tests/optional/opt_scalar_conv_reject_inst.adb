--  The conversion of an optional scalar is not a variable for a generic formal
--  object of mode in out

procedure Opt_Scalar_Conv_Reject_Inst is
   subtype Opt_Int is null or Integer;
   subtype Opt_Flt is null or Float;
   X : Opt_Int := 3;

   generic
      Z : in out Opt_Flt;
   package G is
   end G;

   package I is new G (Opt_Flt (X));
begin
   null;
end Opt_Scalar_Conv_Reject_Inst;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_conv_reject_inst.adb:14:24: error: actual for "Z" must be a variable
--  ERRORS: 1
