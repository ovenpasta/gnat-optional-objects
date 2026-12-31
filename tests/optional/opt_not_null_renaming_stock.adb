--  Without null inclusion, a null exclusion of an elementary type that is not
--  an access type gives the same errors as in the compiler without extension

procedure Opt_Not_Null_Renaming_Stock is
   function F return Integer is (7);
   function G return not null Integer renames F;
   procedure P (X : Integer) is null;
   procedure Q (X : not null Integer) renames P;
begin
   null;
end Opt_Not_Null_Renaming_Stock;

--  TEST: error
--  ERRORS: 4
--  EXPECT: 6:13: error: return must specify "not null" at line 5
--  EXPECT: 8:17: error: "not null" required for parameter "X" at line 7
