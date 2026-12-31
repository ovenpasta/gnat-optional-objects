--  A static expression that raises Constraint_Error because of a null operand
--  is illegal where it is certainly evaluated, or where a static expression is
--  required (see opt_predef_ops_guard for the conditional ones)

procedure Opt_Predef_Static_Null_Reject is
   Max : constant null or Integer := null;
   Nul : constant Boolean := Max = null;
   K   : Integer := 1;
   B   : Boolean := True;

   A : Integer := Max + 1;
   subtype S is Integer range 1 .. Max + 1;
   Named_1 : constant := Max + 1;
   Named_2 : constant := (if Nul then 1 else Max + 1);

   procedure Def (X : Integer := Max + 1) is null;
   function Expr return Integer is (Max * 2);

   procedure Pre_Cond with Pre => Max > 1;
   procedure Pre_Cond is null;
begin
   if Max /= null then
      K := Max + 1;                              --  as 1 / 0 would be
   end if;

   K := (if Max > 1 then 1 else 2);              --  the condition
   B := Max > 1 or else B;                       --  the left operand
   K := (case Max + 1 is when 1 => 1, when others => 2);
   K := (if B then 1 else 2) + (Max + 1);
   K := -Max;

   while Max > 1 loop
      null;
   end loop;

   if K = 1 then
      null;
   elsif Max > 1 then
      null;
   end if;
end Opt_Predef_Static_Null_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_predef_static_null_reject.adb:11:23: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:12:40: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:13:30: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:14:27: error: non-static expression used in number declaration
--  EXPECT: opt_predef_static_null_reject.adb:16:38: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:17:41: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:19:39: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:23:16: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:26:17: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:27:13: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:28:19: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:29:37: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:30:09: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:32:14: error: static expression with null operand raises Constraint_Error
--  EXPECT: opt_predef_static_null_reject.adb:38:14: error: static expression with null operand raises Constraint_Error
--  ERRORS: 15
