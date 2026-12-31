--  A formal derived type inherits operators with null inclusions as if they
--  had none (see opt_formal_op): null cannot be passed or returned yet

--  TEST: error -gnatX0
--  WITH: support/opt_formal_op_p.ads support/opt_formal_op_p.adb
--  ERRORS: 2
--  EXPECT: opt_formal_op_reject.adb:24:19: error: null inclusion in the profile of inherited subprogram "+" is not yet supported for a formal derived type
--  EXPECT: opt_formal_op_reject.adb:25:17: error: null inclusion in the profile of inherited subprogram "+" is not yet supported for a formal derived type

with Opt_Formal_Op_P;
procedure Opt_Formal_Op_Reject is
   generic
      type T is new Opt_Formal_Op_P.R;
   package G is
      procedure P (X : T; Y : null or T);
   end G;

   package body G is
      procedure P (X : T; Y : null or T) is
         V : null or T;
         Z : T := X;
      begin
         Z := X + X;  --  OK
         Z := X + Y;
         V := X + X;
      end P;
   end G;
begin
   null;
end Opt_Formal_Op_Reject;
