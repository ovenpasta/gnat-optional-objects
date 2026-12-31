--  Operators for null or T that make the operators of T ambiguous, or
--  illegal: the predefined operator is not chosen silently

--  TEST: error -gnatX0
--  WITH: support/opt_op_hiding_p.ads support/opt_op_hiding_q.ads
--  ERRORS: 21
--  EXPECT: opt_op_hiding_reject.adb:33:11: error: ambiguous
--  EXPECT: opt_op_hiding_reject.adb:34:09: error: ambiguous
--  EXPECT: opt_op_hiding_reject.adb:35:09: error: ambiguous
--  EXPECT: opt_op_hiding_reject.adb:36:11: error: ambiguous expression (cannot resolve "*")
--  EXPECT: opt_op_hiding_reject.adb:36:11: error: possible interpretation at opt_op_hiding_q.ads:6
--  EXPECT: opt_op_hiding_reject.adb:36:11: error: possible interpretation (predefined) in package Standard
--  EXPECT: opt_op_hiding_reject.adb:37:11: error: ambiguous
--  EXPECT: opt_op_hiding_reject.adb:39:11: error: cannot call abstract
--  EXPECT: opt_op_hiding_reject.adb:40:11: error: cannot call abstract
--  EXPECT: opt_op_hiding_reject.adb:41:11: error: cannot call abstract
--  EXPECT: opt_op_hiding_reject.adb:42:11: error: cannot call abstract
--  EXPECT: opt_op_hiding_reject.adb:43:11: error: cannot call abstract
--  EXPECT: opt_op_hiding_reject.adb:44:09: error: cannot call abstract

with Opt_Op_Hiding_P; use Opt_Op_Hiding_P;
with Opt_Op_Hiding_Q; use Opt_Op_Hiding_Q;
procedure Opt_Op_Hiding_Reject is
   A : K := 5;
   O : null or K := 5;
   N : M := 5;

   type T is range 1 .. 100;
   function "+" (L, R : null or T) return null or T is abstract;
   X : T := 5;
   Y : null or T := 5;
begin
   A := A * 2;       --  ambiguous with the predefined one, visible by use
   A := "*" (A, 2);  --  ambiguous
   N := not N;       --  ambiguous
   O := O * 2;       --  ambiguous
   O := A * 2;       --  ambiguous

   X := X + 1;       --  abstract
   Y := X + 1;       --  abstract
   X := 1 + 1;       --  abstract
   Y := 1 + 1;       --  abstract
   Y := Y + 1;       --  abstract
   X := "+" (X, 1);  --  abstract
end Opt_Op_Hiding_Reject;
