--  An overloaded function whose results can be converted to the formals of
--  two subprograms is ambiguous

procedure Opt_Scalar_Overload_Reject is
   type T is range 1 .. 100;
   type S is (A1, B1);
   function H return null or T is (7);
   function H return null or S is (A1);
   procedure P (X : T) is null;
   procedure P (X : S) is null;
   I : Integer;
begin
   P (H);
   I := H;
end Opt_Scalar_Overload_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_overload_reject.adb:13:04: error: ambiguous expression (cannot resolve "P")
--  EXPECT: opt_scalar_overload_reject.adb:14:09: error: no visible interpretation of "H" matches expected type "Integer"
