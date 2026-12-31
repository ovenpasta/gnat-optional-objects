--  The profile of an intrinsic operator or shift cannot include null: its
--  operands are values, of which it is the predefined operation. The operands
--  of an intrinsic operator whose types differ are rejected as those without
--  null (see opt_intrinsic_unary_reject for the arithmetic ones).

procedure Opt_Intrinsic_Ops_Reject is
   type T is range -100 .. 100;
   type M is mod 2 ** 16;

   function "+" (A : null or T; B : T) return T
     with Import, Convention => Intrinsic;
   function "-" (A, B : T) return null or T
     with Import, Convention => Intrinsic;
   function "abs" (A : null or T) return null or T
     with Import, Convention => Intrinsic;
   function "<" (A, B : null or T) return Boolean;
   pragma Import (Intrinsic, "<");
   function "*" (A, B : T) return T                               --  OK
     with Import, Convention => Intrinsic;

   function Shift_Left (V : null or M; N : Natural) return M
     with Import, Convention => Intrinsic;
   function Shift_Right (V : M; N : null or Natural) return M
     with Import, Convention => Intrinsic;
   function Rotate_Left (V : M; N : Natural) return null or M
     with Import, Convention => Intrinsic;

   type M9 is mod 2 ** 9;
   function "not" (A : M) return M9
     with Import, Convention => Intrinsic;
   function "and" (A : M; B : M9) return M
     with Import, Convention => Intrinsic;
   function "xor" (A : M; B : M9) return M
     with Import, Convention => Intrinsic;

   OM  : null or M  := 3;
   OM9 : null or M9 := 300;
   VM  : M;
   VM9 : M9;

   generic
   procedure Gen;

   procedure Gen is
   begin
      VM := OM xor OM9;
   end Gen;

begin
   VM9 := not OM;
   VM  := OM and OM9;
   VM  := OM xor OM9;
   VM  := "and" (OM, OM9);
end Opt_Intrinsic_Ops_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_intrinsic_ops_reject.adb:10:13: error: intrinsic operator cannot have a null inclusion in its profile
--  EXPECT: opt_intrinsic_ops_reject.adb:12:13: error: intrinsic operator cannot have a null inclusion in its profile
--  EXPECT: opt_intrinsic_ops_reject.adb:14:13: error: intrinsic operator cannot have a null inclusion in its profile
--  EXPECT: opt_intrinsic_ops_reject.adb:16:13: error: intrinsic operator cannot have a null inclusion in its profile
--  EXPECT: opt_intrinsic_ops_reject.adb:21:37: error: first argument to shift must be integer type
--  EXPECT: opt_intrinsic_ops_reject.adb:22:11: error: incorrect intrinsic subprogram, see spec
--  EXPECT: opt_intrinsic_ops_reject.adb:23:45: error: second argument to shift must be type Natural
--  EXPECT: opt_intrinsic_ops_reject.adb:24:11: error: incorrect intrinsic subprogram, see spec
--  EXPECT: opt_intrinsic_ops_reject.adb:25:30: error: first argument of shift must match return type
--  EXPECT: opt_intrinsic_ops_reject.adb:26:11: error: incorrect intrinsic subprogram, see spec
--  EXPECT: opt_intrinsic_ops_reject.adb:46:20: error: expected type "M" defined at line 8
--  EXPECT: opt_intrinsic_ops_reject.adb:46:20: error: found type "M9" defined at line 28
--  EXPECT: opt_intrinsic_ops_reject.adb:50:15: error: expected type "M9" defined at line 28
--  EXPECT: opt_intrinsic_ops_reject.adb:50:15: error: found type "M" defined at line 8
--  EXPECT: opt_intrinsic_ops_reject.adb:51:18: error: expected type "M" defined at line 8
--  EXPECT: opt_intrinsic_ops_reject.adb:51:18: error: found type "M9" defined at line 28
--  EXPECT: opt_intrinsic_ops_reject.adb:52:18: error: expected type "M" defined at line 8
--  EXPECT: opt_intrinsic_ops_reject.adb:52:18: error: found type "M9" defined at line 28
--  EXPECT: opt_intrinsic_ops_reject.adb:53:22: error: expected type "M" defined at line 8
--  EXPECT: opt_intrinsic_ops_reject.adb:53:22: error: found type "M9" defined at line 28
--  ERRORS: 20
