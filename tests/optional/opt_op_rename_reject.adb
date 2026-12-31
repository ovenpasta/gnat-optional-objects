--  The name of a user-defined operator whose profile includes null denotes
--  it where the same program without null does. It does not conform to a
--  profile without null: this is an error, the predefined operator that it
--  hides is not renamed instead (8.5.4, 12.6).

--  TEST: error -gnatX0
--  ERRORS: 11
--  EXPECT: opt_op_rename_reject.adb:39:44: error: null inclusion in the profile of "&" at line
--  EXPECT: opt_op_rename_reject.adb:40:56: error: null inclusion in the profile of "&" at line
--  EXPECT: opt_op_rename_reject.adb:42:44: error: null inclusion in the profile of "and" at line
--  EXPECT: opt_op_rename_reject.adb:44:44: error: null inclusion in the profile of "xor" at line
--  EXPECT: opt_op_rename_reject.adb:45:41: error: null inclusion in the profile of "not" at line
--  EXPECT: opt_op_rename_reject.adb:46:56: error: null inclusion in the profile of "*" at line
--  EXPECT: opt_op_rename_reject.adb:48:51: error: null inclusion in the profile of "<" at line
--  EXPECT: opt_op_rename_reject.adb:50:51: error: null inclusion in the profile of "<" at line
--  EXPECT: opt_op_rename_reject.adb:51:47: error: null inclusion in the profile of "/" at line
--  EXPECT: opt_op_rename_reject.adb:52:44: error: null inclusion in the profile of "abs" at line
--  EXPECT: opt_op_rename_reject.adb:63:46: error: null inclusion in the profile of "xor" at line

procedure Opt_Op_Rename_Reject is
   type S is new String;
   type V is array (1 .. 2) of Boolean;
   type M is mod 8;
   type Fx is delta 0.5 range 0.0 .. 90.0;
   type E is (A, B);
   type Fl is digits 6;

   function "&" (L, R : null or S) return null or S is ("a");
   function "&" (L : null or S; R : null or Character) return null or S is (L);
   function "and" (L, R : null or V) return null or V is (null);
   function "xor" (L, R : null or M) return null or M is (null);
   function "not" (L : null or M) return null or M is (null);
   function "*" (L : null or Fx; R : null or Integer) return null or Fx is (L);
   function "<" (L, R : null or E) return Boolean is (True);
   function "<" (L, R : null or S) return Boolean is (True);
   function "/" (L, R : Fl) return null or Fl is (null);
   function "abs" (L : Fl) return null or Fl is (null);

   function R1 (L, R : S) return S renames "&";
   function R2 (L : S; R : Character) return S renames "&";
   function R3 (L : Character; R : S) return S renames "&"; --  ok
   function R4 (L, R : V) return V renames "and";
   function R5 (L, R : V) return V renames "or"; --  ok
   function R6 (L, R : M) return M renames "xor";
   function R7 (L : M) return M renames "not";
   function R8 (L : Fx; R : Integer) return Fx renames "*";
   function R9 (L : Integer; R : Fx) return Fx renames "*"; --  ok
   function R10 (L, R : E) return Boolean renames "<";
   function R11 (L, R : E) return Boolean renames "<="; --  ok
   function R12 (L, R : S) return Boolean renames "<";
   function R13 (L, R : Fl) return Fl renames "/";
   function R14 (L : Fl) return Fl renames "abs";
   function R15 (L : Fl) return Fl renames "-"; --  ok
   function R16 (L, R : null or M) return null or M renames "xor"; --  ok
   function R17 (L, R : Integer) return Integer renames "+"; --  ok
   function R18 (L, R : M) return Boolean renames "="; --  ok
   function R19 (L, R : M) return Boolean renames "/="; --  ok
   function R20 (L, R : null or M) return Boolean renames "="; --  ok

   --  A default name

   generic
      with function F (L, R : M) return M is "xor";
      with function G (L, R : M) return M is "or"; --  ok
   package D is
   end D;
begin
   null;
end Opt_Op_Rename_Reject;
