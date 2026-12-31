--  See opt_eq_aggregate.adb: the equality of T is not visible

procedure Opt_Eq_Aggregate_Reject is
   package Q is
      type R is record
         A : Integer;
      end record;
   end Q;
   function F return Q.R is
   begin
      return (A => 1);
   end F;
   function F return null or Q.R is
   begin
      return null;
   end F;
   B : Boolean;
begin
   B := F = (A => 1);
   B := (A => 2) /= F;
   B := "=" (F, (A => 1));
end Opt_Eq_Aggregate_Reject;

--  TEST: error -gnatX0 -gnatws
--  EXPECT: opt_eq_aggregate_reject.adb:19:11: error: operator for type "R" defined at line 5 is not directly visible
--  EXPECT: opt_eq_aggregate_reject.adb:19:11: error: use clause would make operation legal
--  EXPECT: opt_eq_aggregate_reject.adb:20:18: error: operator for type "R" defined at line 5 is not directly visible
--  EXPECT: opt_eq_aggregate_reject.adb:20:18: error: use clause would make operation legal
--  EXPECT: opt_eq_aggregate_reject.adb:21:09: error: incompatible arguments for operator
--  ERRORS: 5
