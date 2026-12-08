--  Review 3, finding 5: a user-defined "=" or "/=" (with a result that is
--  not Boolean) on optional objects is
--  rejected as not yet supported (review3/d/d06.adb, d07.adb, where it was
--  called with a record-typed null literal, and ignored by the equality of
--  enclosing records). A user-defined "=" on the designated type is legal.

procedure Opt_Nat_User_Eq is
   package P is
      type T is record
         Data : Integer := 0;
      end record;
      subtype OT is null or T;
      function "=" (A, B : OT) return Boolean;              --  ERROR
      function "/=" (A : OT; B : T) return Integer;         --  ERROR
      function "=" (A, B : T) return Boolean;               --  OK
   end P;

   package body P is
      function "=" (A, B : OT) return Boolean is (True);    --  ERROR
      function "/=" (A : OT; B : T) return Integer is (1);  --  ERROR
      function "=" (A, B : T) return Boolean is (A.Data = B.Data);
   end P;
begin
   null;
end Opt_Nat_User_Eq;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_user_eq.adb:13:16: error: user-defined equality on optional objects is not yet supported
--  EXPECT: opt_nat_user_eq.adb:14:16: error: user-defined equality on optional objects is not yet supported
--  EXPECT: opt_nat_user_eq.adb:19:16: error: user-defined equality on optional objects is not yet supported
--  EXPECT: opt_nat_user_eq.adb:20:16: error: user-defined equality on optional objects is not yet supported
--  NOT-EXPECT: opt_nat_user_eq.adb:15:
--  NOT-EXPECT: opt_nat_user_eq.adb:21:
--  ERRORS: 4
