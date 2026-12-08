--  Diagnostics for malformed null inclusions: one error per line (by
--  default; -gnatf shows some further cascaded messages)

procedure Opt_Diag is
   type T is record
      A : Integer;
   end record;

   X1 : null or not T;
   X2 : null or array (1 .. 2) of T;
   subtype S1 is null or access T;
   subtype S2 is null or array (1 .. 2) of T;
   type R is record
      C : null or array (1 .. 2) of T;
   end record;
   type A is array (1 .. 2) of null or array (1 .. 2) of T;
   X3 : null or null or T;
   X4 : null or;
begin
   null;
end Opt_Diag;

--  TEST: error -gnatX0
--  EXPECT: opt_diag.adb:9:09: error: "not" not allowed after "null or"
--  EXPECT: opt_diag.adb:10:09: error: "null or" not allowed for anonymous array type
--  EXPECT: opt_diag.adb:11:18: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_diag.adb:12:18: error: "null or" not allowed for anonymous array type
--  EXPECT: opt_diag.adb:14:11: error: "null or" not allowed for anonymous array type
--  EXPECT: opt_diag.adb:16:32: error: "null or" not allowed for anonymous array type
--  EXPECT: opt_diag.adb:17:17: error: "null or" not allowed here
--  EXPECT: opt_diag.adb:18:16: error: identifier expected
--  ERRORS: 8
