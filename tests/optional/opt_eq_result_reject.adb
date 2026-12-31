--  A user-defined equality that returns null or Boolean is not supported:
--  "/=" and the equality of optional operands would not use it

--  TEST: error -gnatX0
--  ERRORS: 5
--  EXPECT: opt_eq_result_reject.adb:17:13: error: user-defined equality with an optional result is not yet supported
--  EXPECT: opt_eq_result_reject.adb:18:13: error: user-defined equality with an optional result is not yet supported
--  EXPECT: opt_eq_result_reject.adb:19:13: error: user-defined equality with an optional result is not yet supported
--  EXPECT: opt_eq_result_reject.adb:21:13: error: user-defined equality with an optional result is not yet supported
--  EXPECT: opt_eq_result_reject.adb:33:13: error: user-defined equality with an optional result is not yet supported

procedure Opt_Eq_Result_Reject is
   type K is range 1 .. 100;
   type R is record
      X : Integer;
   end record;
   function "=" (L, R : K) return null or Boolean is (True);
   function "=" (L, Q : R) return null or Boolean;
   function "=" (L : K; R : Integer) return null or Boolean is (True);

   function "=" (L, Q : R) return null or Boolean is (True);

   --  Supported

   package P is
      type J is range 1 .. 100;
      function "=" (L, R : J) return Boolean is (True);
      function "=" (L : J; R : Integer) return null or Integer is (1);
      function "<" (L, R : J) return null or Boolean is (True);
   end P;

   function F (L, R : P.J) return null or Boolean is (True);
   function "=" (L, R : P.J) return null or Boolean renames F;
begin
   null;
end Opt_Eq_Result_Reject;
