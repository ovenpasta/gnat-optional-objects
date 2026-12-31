--  A null exclusion with a constraint is still rejected without the
--  extensions, with the same message as with them

procedure Opt_Not_Null_Std is
   type Acc is access Integer;
   A : not null Integer range 1 .. 5 := 1;
   B : not null Acc range 1 .. 5;
   subtype C is not null Integer range 1 .. 5;
begin
   null;
end Opt_Not_Null_Std;

--  TEST: error -gnat2022
--  EXPECT: opt_not_null_std.adb:6:36: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_std.adb:7:32: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_std.adb:8:45: error: "not null" not allowed if constraint given
--  ERRORS: 3

--  TEST: error -gnatX0
--  EXPECT: opt_not_null_std.adb:6:25: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_std.adb:7:21: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_std.adb:7:21: error: incorrect constraint for this kind of type
--  EXPECT: opt_not_null_std.adb:8:34: error: "not null" not allowed if constraint given
--  ERRORS: 4
