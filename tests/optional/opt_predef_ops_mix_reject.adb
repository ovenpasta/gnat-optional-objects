--  Operands of incompatible types, one or both of them optional: the errors
--  are those of the program without null

procedure Opt_Predef_Ops_Mix_Reject is
   type Mod_8 is mod 256;
   type Fix is delta 0.25 range -10.0 .. 10.0;
   type Color is (Red, Green);
   type Color_2 is (Red, Blue);
   type Bool is new Boolean;

   I : null or Integer := 6;
   B : null or Boolean := True;
   C : null or Character := 'c';
   X : null or Fix := 1.5;
   F : null or Float := 2.5;
   E : null or Color := Green;
   G : null or Color_2 := Blue;
   M : null or Mod_8 := 9;
   D : null or Bool := True;

   K : Integer := 5;
   T : Boolean := True;
   R : Fix;
begin
   K := I + B;
   K := K + B;
   K := I + T;
   K := B * I;
   K := I mod C;
   R := X * B;
   K := I + F;
   K := I ** B;
   K := -B;

   T := C < I;
   T := I < C;
   T := K < C;
   T := C > K;
   T := I < 'c';
   T := F < X;
   T := E < G;

   T := I and B;
   T := B and I;
   T := T or I;
   T := I xor T;
   T := M and B;
   T := D and B;
   T := not I;

   --  Conditional expressions, call notation and nested operators

   K := (if T then I else K) + B;
   K := I + (if T then B else B);
   T := (case T is when True => B, when False => B) and I;
   K := "+" (I, B);
   T := "<" (C, I);
   T := "and" (I, B);
   K := (I + B) + I;
   T := T and then (I and B);
   if C < I then
      null;
   end if;
end Opt_Predef_Ops_Mix_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_predef_ops_mix_reject.adb:25:13: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:25:13: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:26:13: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:26:13: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:27:13: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:27:13: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:28:09: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:28:09: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:29:15: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:29:15: error: found type "Standard.Character"
--  EXPECT: opt_predef_ops_mix_reject.adb:30:13: error: expected type "Fix" defined at line 6
--  EXPECT: opt_predef_ops_mix_reject.adb:30:13: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:31:11: error: invalid operand types for operator "+"
--  EXPECT: opt_predef_ops_mix_reject.adb:31:11: error: left operand has type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:31:11: error: right operand has type "Standard.Float"
--  EXPECT: opt_predef_ops_mix_reject.adb:32:14: error: exponent must be of type Natural, found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:33:09: error: operator "-" not defined for type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:35:09: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:35:09: error: found type "Standard.Character"
--  EXPECT: opt_predef_ops_mix_reject.adb:36:13: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:36:13: error: found type "Standard.Character"
--  EXPECT: opt_predef_ops_mix_reject.adb:37:13: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:37:13: error: found type "Standard.Character"
--  EXPECT: opt_predef_ops_mix_reject.adb:38:09: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:38:09: error: found type "Standard.Character"
--  EXPECT: opt_predef_ops_mix_reject.adb:39:13: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:39:13: error: found a character type
--  EXPECT: opt_predef_ops_mix_reject.adb:40:11: error: invalid operand types for operator "<"
--  EXPECT: opt_predef_ops_mix_reject.adb:40:11: error: left operand has type "Standard.Float"
--  EXPECT: opt_predef_ops_mix_reject.adb:40:11: error: right operand has type "Fix" defined at line 6
--  EXPECT: opt_predef_ops_mix_reject.adb:41:11: error: invalid operand types for operator "<"
--  EXPECT: opt_predef_ops_mix_reject.adb:41:11: error: left operand has type "Color" defined at line 7
--  EXPECT: opt_predef_ops_mix_reject.adb:41:11: error: right operand has type "Color_2" defined at line 8
--  EXPECT: opt_predef_ops_mix_reject.adb:43:09: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:43:09: error: found type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:44:15: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:44:15: error: found type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:45:14: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:45:14: error: found type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:46:09: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:46:09: error: found type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:47:09: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:47:09: error: found type "Mod_8" defined at line 5
--  EXPECT: opt_predef_ops_mix_reject.adb:48:09: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:48:09: error: found type "Bool" defined at line 9
--  EXPECT: opt_predef_ops_mix_reject.adb:49:09: error: operator "Not" not defined for type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:53:32: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:53:32: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:54:14: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:54:14: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:55:57: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:55:57: error: found type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:56:09: error: incompatible arguments for operator
--  EXPECT: opt_predef_ops_mix_reject.adb:57:09: error: incompatible arguments for operator
--  EXPECT: opt_predef_ops_mix_reject.adb:58:09: error: incompatible arguments for operator
--  EXPECT: opt_predef_ops_mix_reject.adb:59:14: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:59:14: error: found type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:60:21: error: expected type "Standard.Boolean"
--  EXPECT: opt_predef_ops_mix_reject.adb:60:21: error: found type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:61:07: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_mix_reject.adb:61:07: error: found type "Standard.Character"
--  ERRORS: 61
