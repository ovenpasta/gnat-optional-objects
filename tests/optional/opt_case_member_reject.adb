--  Errors of cases, short circuits and memberships with scalar optionals: the
--  choices and the coverage are those of the type without null, and a name is
--  as ambiguous as without null

procedure Opt_Case_Member_Reject is
   subtype S is Integer range 1 .. 5;
   subtype OS is null or S;
   type En is (R, G, B);
   type D is new Integer;
   function F return Integer is (1);
   function F return null or Boolean is (True);
   function H return null or Integer is (1);
   function H return Float is (1.0);
   X : OS := 1;
   Y : null or En;
   Z : null or Integer;
   Q : null or Float := 1.0;
   V : null or D;
   U : Integer;
   P : Boolean;
begin
   case X is when 1 .. 5 => null; end case;  --  OK
   case X is when 1 .. 4 => null; end case;
   case X is when null => null; when others => null; end case;
   case Y is when R => null; when G => null; end case;
   case Q is when others => null; end case;
   U := (case X is when 1 .. 4 => 1);
   U := (case F is when 1 => 1, when others => 2);
   U := (case H is when 1 => 1, when others => 2);  --  OK
   P := X and then P;
   P := P and then Z;
   P := P or else null;
   P := Z in V;
   P := Z in D;
   P := Z in 1 .. V;
   P := Z in 1 | 'a';
   P := Y in 1 | R;
   P := U in null | 1;
   P := U in Float | OS;
   P := H in H;
   if F in 1 .. 2 or else H in 1 .. 2 then null; end if;  --  OK
end Opt_Case_Member_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_case_member_reject.adb:23:04: error: missing case value: 5
--  EXPECT: opt_case_member_reject.adb:24:19: error: expected type "Standard.Integer"
--  EXPECT: opt_case_member_reject.adb:24:19: error: found type universal access
--  EXPECT: opt_case_member_reject.adb:25:04: error: missing case value: "B"
--  EXPECT: opt_case_member_reject.adb:26:09: error: case on an optional object is not yet supported
--  EXPECT: opt_case_member_reject.adb:27:10: error: missing case value: 5
--  EXPECT: opt_case_member_reject.adb:28:15: error: ambiguous expression, possible interpretations:
--  EXPECT: opt_case_member_reject.adb:28:15: error: "F" declared at line 11
--  EXPECT: opt_case_member_reject.adb:28:15: error: "F" declared at line 10
--  EXPECT: opt_case_member_reject.adb:30:09: error: expected type "Standard.Boolean"
--  EXPECT: opt_case_member_reject.adb:30:09: error: found type null or "Standard.Integer" defined in package Standard
--  EXPECT: opt_case_member_reject.adb:31:20: error: expected type "Standard.Boolean"
--  EXPECT: opt_case_member_reject.adb:31:20: error: found type null or "Standard.Integer" defined in package Standard
--  EXPECT: opt_case_member_reject.adb:32:19: error: expected type "Standard.Boolean"
--  EXPECT: opt_case_member_reject.adb:32:19: error: found type universal access
--  EXPECT: opt_case_member_reject.adb:33:14: error: subtype mark required in this context
--  EXPECT: opt_case_member_reject.adb:33:14: error: found "V" declared at line 18
--  EXPECT: opt_case_member_reject.adb:34:11: error: incompatible types
--  EXPECT: opt_case_member_reject.adb:35:16: error: expected type "Standard.Integer"
--  EXPECT: opt_case_member_reject.adb:35:16: error: found type "D" defined at line 9
--  EXPECT: opt_case_member_reject.adb:36:18: error: expected type "Standard.Integer"
--  EXPECT: opt_case_member_reject.adb:36:18: error: found a character type
--  EXPECT: opt_case_member_reject.adb:37:14: error: expected type "En" defined at line 8
--  EXPECT: opt_case_member_reject.adb:37:14: error: found type universal integer
--  EXPECT: opt_case_member_reject.adb:38:14: error: expected type "Standard.Integer"
--  EXPECT: opt_case_member_reject.adb:38:14: error: found type universal access
--  EXPECT: opt_case_member_reject.adb:39:14: error: expected type "Standard.Integer"
--  EXPECT: opt_case_member_reject.adb:39:14: error: found type "Standard.Float"
--  EXPECT: opt_case_member_reject.adb:40:11: error: ambiguous operands for membership
--  ERRORS: 30
