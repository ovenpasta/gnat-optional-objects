--  Without the extensions, the null exclusion of a deferred constant is
--  checked for a scalar type as well

procedure Opt_Not_Null_Stock is
   package P is
      C : constant not null Integer;
   private
      C : constant Integer := 1;
   end P;
begin
   null;
end Opt_Not_Null_Stock;

--  TEST: error
--  EXPECT: opt_not_null_stock.adb:6:29: error: "not null" only allowed for an access type
--  EXPECT: opt_not_null_stock.adb:8:07: error: null-exclusion does not match declaration at line 6
--  ERRORS: 2
