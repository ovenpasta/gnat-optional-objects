--  Uses of "not null S" rejected by the parser

procedure Opt_Not_Null_Reject_Syntax is
   subtype Opt_Int is null or Integer;
   type Acc_Opt is access Opt_Int;
   A : null or not null Opt_Int;
   B : Acc_Opt := new not null Opt_Int;
   C : not null Opt_Int (1 .. 5);
   type D is not null access Opt_Int range 1 .. 5;
begin
   null;
end Opt_Not_Null_Reject_Syntax;

--  TEST: error -gnatX0
--  EXPECT: opt_not_null_reject_syntax.adb:6:08: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_not_null_reject_syntax.adb:7:19: error: an allocator with a subtype indication cannot have a null exclusion
--  EXPECT: opt_not_null_reject_syntax.adb:8:32: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_reject_syntax.adb:9:49: error: "not null" not allowed if constraint given
--  ERRORS: 4
