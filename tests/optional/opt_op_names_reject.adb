--  User-defined operators whose profile includes null: errors where the same
--  program without null uses the operator, for formals without null, and
--  overriding indicators

--  TEST: error -gnatX0
--  WITH: support/opt_op_names_g.ads support/opt_op_names_g.adb support/opt_op_names_p.ads support/opt_op_names_p.adb
--  ERRORS: 15
--  EXPECT: opt_op_names_reject.adb:24:04: error: null inclusion in the profile of "+"
--  EXPECT: opt_op_names_reject.adb:24:04: error: null inclusion in the profile of "<"
--  EXPECT: opt_op_names_reject.adb:25:41: error: null inclusion in the profile of "+"
--  EXPECT: opt_op_names_reject.adb:26:55: error: null inclusion in the profile of "+"
--  EXPECT: opt_op_names_reject.adb:27:04: error: null inclusion in the profile of "+"
--  EXPECT: opt_op_names_reject.adb:30:04: error: null inclusion in the profile of "<"
--  EXPECT: opt_op_names_reject.adb:31:54: error: null inclusion in the profile of "<"
--  EXPECT: opt_op_names_reject.adb:35:22: error: subprogram "+" overrides predefined operator
--  EXPECT: opt_op_names_reject.adb:36:18: error: subprogram "-" is not overriding
--  EXPECT: opt_op_names_reject.adb:37:22: error: subprogram "<" overrides predefined operator
--  EXPECT: opt_op_names_reject.adb:42:33: error: no suitable reducer subprogram found

with Ada.Containers.Ordered_Sets;
with Opt_Op_Names_G;
with Opt_Op_Names_P; use Opt_Op_Names_P;
procedure Opt_Op_Names_Reject is
   package I1 is new Opt_Op_Names_G (L);
   package I2 is new Opt_Op_Names_G (L, "+", Less);
   package I3 is new Opt_Op_Names_G (L, Opt_Op_Names_P."+", Less);
   package I4 is new Opt_Op_Names_G (L, "<" => Less);
   package I5 is new Opt_Op_Names_G (K);  --  ok

   package S1 is new Ada.Containers.Ordered_Sets (L);
   package S2 is new Ada.Containers.Ordered_Sets (L, "<");

   package Q is
      type T is range 1 .. 100;
      not overriding function "+" (A, B : null or T) return null or T is (5);
      overriding function "-" (A, B : null or T) return Boolean is (True);
      not overriding function "<" (A, B : null or T) return Boolean is (True);
      overriding function "*" (A, B : null or T) return null or T is (5);
   end Q;

   type A is array (1 .. 3) of L;
   Z : L := A'(1, 2, 3)'Reduce ("+", 0);
begin
   null;
end Opt_Op_Names_Reject;
