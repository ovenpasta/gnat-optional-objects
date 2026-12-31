--  Predefined operators with scalar optionals that are illegal, as in the
--  program without null, or not yet supported (NS)

procedure Opt_Predef_Ops_Reject is
   package Pk is
      type T is range 1 .. 100;
      type Fix is delta 0.5 range -100.0 .. 100.0;
      type Ab is range 1 .. 100;
      function "+" (L, R : Ab) return Ab is abstract;
      function F (N : Integer) return null or Integer is (N);
      function F (N : Integer) return Fix is (Fix (N));
      function F (N : Integer) return Float is (Float (N));
   end Pk;
   use type Pk.Fix, Pk.Ab;

   package User is
      function "+" (L, R : null or Pk.T) return Pk.T is (50);
   end User;

   X  : null or Integer := 1;
   L  : Long_Integer := 1;
   F  : null or Float := 1.0;
   B  : null or Boolean := True;
   C  : null or Character := 'c';
   T  : null or Pk.T := 1;
   A  : null or Pk.Ab := 1;
   Q  : null or Pk.Fix := 1.0;
   S  : String := "abc";
   P  : Boolean;

   No_Int : constant null or Integer := null;
   No_Flt : constant null or Float := null;
   Dyn    : constant null or Integer := X;
begin
   X := X + F;
   X := X + 1.0;
   P := X < L;
   P := X and 1;
   X := not X;
   B := -B;
   T := T + 1;                                      --  not visible
   P := T < 3;                                      --  not visible
   A := A + 1;                                      --  abstract
   P := Pk.F (1) < Pk.F (2);                        --  ambiguous
   B := Pk.F (1) < Pk.F (2);                        --  ambiguous
   Q := Q * Q * Q;
   for I in X .. 1.5 loop null; end loop;
   S (F) := 'c';
   declare
      use type Pk.T;
      use User;
   begin
      T := T + T;                                   --  ambiguous
   end;

   --  Static expressions that raise Constraint_Error

   X := No_Int + 1;
   X := -No_Int;
   X := 2 * (No_Int + No_Int);
   P := 1.0 > No_Flt;
   X := No_Int + Dyn;                               --  OK
   if False and then No_Int < 1 then null; end if;  --  OK

   S (1 .. 2) := C & 'b';                           --  NS
   Q := Pk.F (1) * Q;                               --  ambiguous
end Opt_Predef_Ops_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_predef_ops_reject.adb:35:11: error: invalid operand types for operator "+"
--  EXPECT: opt_predef_ops_reject.adb:35:11: error: left operand has type "Standard.Integer"
--  EXPECT: opt_predef_ops_reject.adb:35:11: error: right operand has type "Standard.Float"
--  EXPECT: opt_predef_ops_reject.adb:36:11: error: invalid operand types for operator "+"
--  EXPECT: opt_predef_ops_reject.adb:36:11: error: left operand has type "Standard.Integer"
--  EXPECT: opt_predef_ops_reject.adb:36:11: error: right operand has type universal real
--  EXPECT: opt_predef_ops_reject.adb:37:11: error: invalid operand types for operator "<"
--  EXPECT: opt_predef_ops_reject.adb:37:11: error: left operand has type "Standard.Integer"
--  EXPECT: opt_predef_ops_reject.adb:37:11: error: right operand has type "Standard.Long_Integer"
--  EXPECT: opt_predef_ops_reject.adb:38:11: error: invalid operand types for operator "And"
--  EXPECT: opt_predef_ops_reject.adb:38:11: error: left operand has type "Standard.Integer"
--  EXPECT: opt_predef_ops_reject.adb:38:11: error: right operand has type universal integer
--  EXPECT: opt_predef_ops_reject.adb:39:09: error: operator "Not" not defined for type "Standard.Integer"
--  EXPECT: opt_predef_ops_reject.adb:40:09: error: operator "-" not defined for type "Standard.Boolean"
--  EXPECT: opt_predef_ops_reject.adb:41:11: error: invalid operand types for operator "+"
--  EXPECT: opt_predef_ops_reject.adb:41:11: error: left operand has type "T" defined at line 6
--  EXPECT: opt_predef_ops_reject.adb:41:11: error: right operand has type universal integer
--  EXPECT: opt_predef_ops_reject.adb:42:11: error: operator for type "T" defined at line 6 is not directly visible
--  EXPECT: opt_predef_ops_reject.adb:42:11: error: use clause would make operation legal
--  EXPECT: opt_predef_ops_reject.adb:43:11: error: cannot call abstract operation "+" declared at line 9
--  EXPECT: opt_predef_ops_reject.adb:44:18: error: ambiguous operands for comparison
--  EXPECT: opt_predef_ops_reject.adb:44:18: error: use -gnatf switch for details
--  EXPECT: opt_predef_ops_reject.adb:45:18: error: ambiguous operands for comparison
--  EXPECT: opt_predef_ops_reject.adb:45:18: error: use -gnatf switch for details
--  EXPECT: opt_predef_ops_reject.adb:46:11: error: type cannot be determined from context
--  EXPECT: opt_predef_ops_reject.adb:46:11: error: explicit conversion to result type required
--  EXPECT: opt_predef_ops_reject.adb:47:15: error: incompatible types in range
--  EXPECT: opt_predef_ops_reject.adb:48:07: error: expected type "Standard.Integer"
--  EXPECT: opt_predef_ops_reject.adb:48:07: error: found type null or "Standard.Float" defined in package Standard
--  EXPECT: opt_predef_ops_reject.adb:53:14: error: ambiguous expression (cannot resolve "+")
--  EXPECT: opt_predef_ops_reject.adb:53:14: error: possible interpretation at line 17
--  EXPECT: opt_predef_ops_reject.adb:53:14: error: possible interpretation (predefined) in package Standard
--  EXPECT: opt_predef_ops_reject.adb:58:16: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_ops_reject.adb:59:09: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_ops_reject.adb:60:21: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_ops_reject.adb:61:13: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_ops_reject.adb:65:20: error: operator "&" is not yet supported for optional scalar objects
--  EXPECT: opt_predef_ops_reject.adb:66:18: error: ambiguous expression (cannot resolve "*")
--  EXPECT: opt_predef_ops_reject.adb:66:18: error: possible interpretation in package Standard
--  EXPECT: opt_predef_ops_reject.adb:66:18: error: possible interpretation (predefined) in package Standard
--  ERRORS: 40
