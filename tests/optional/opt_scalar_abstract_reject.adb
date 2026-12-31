--  Equality of optionals, or of an optional and a value, when the primitive
--  "=" of the value type is abstract

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Abstract_Reject is
   package P is
      type T is range 1 .. 10;
      function "=" (L, R : T) return Boolean is abstract;
      type A is array (1 .. 2) of Integer;
      function "=" (L, R : A) return Boolean is abstract;
      type U is record C : Integer; end record;
      function "=" (L, R : U) return Boolean is abstract;
   end P;
   use P;
   X, Y : null or T;
   V : T := 3;
   L, M : null or A;
   W : constant A := (1, 2);
   R, S : null or U;
   Z : constant U := (C => 1);
   type TA is array (1 .. 2) of null or T;
   type AA is array (1 .. 2) of null or A;
   type Box is record C : null or T; D : null or A; end record;
   T1, T2 : TA;
   A1, A2 : AA;
   B1, B2 : Box;
   Q : Boolean;
begin
   Q := X = Y;
   Q := X /= Y;
   Q := X = V;
   Q := V /= X;
   Q := P."=" (X, Y);
   Q := L = M;
   Q := L /= M;
   Q := L = W;
   Q := W /= L;
   Q := R = S;
   Q := R /= S;
   Q := R = Z;
   Q := Z /= R;
   Q := X = null and then null /= L and then R = null;
   Q := T1 = T2 and then A1 /= A2 and then B1 = B2;
end Opt_Scalar_Abstract_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_abstract_reject.adb:29:11: error: cannot call abstract operation "=" declared at line 8
--  EXPECT: opt_scalar_abstract_reject.adb:30:11: error: cannot call abstract operation "=" declared at line 8
--  EXPECT: opt_scalar_abstract_reject.adb:31:11: error: cannot call abstract operation "=" declared at line 8
--  EXPECT: opt_scalar_abstract_reject.adb:32:11: error: cannot call abstract operation "=" declared at line 8
--  EXPECT: opt_scalar_abstract_reject.adb:33:10: error: cannot call abstract operation "=" declared at line 8
--  EXPECT: opt_scalar_abstract_reject.adb:34:11: error: cannot call abstract operation "=" declared at line 10
--  EXPECT: opt_scalar_abstract_reject.adb:35:11: error: cannot call abstract operation "=" declared at line 10
--  EXPECT: opt_scalar_abstract_reject.adb:36:11: error: cannot call abstract operation "=" declared at line 10
--  EXPECT: opt_scalar_abstract_reject.adb:37:11: error: cannot call abstract operation "=" declared at line 10
--  EXPECT: opt_scalar_abstract_reject.adb:38:11: error: cannot call abstract operation "=" declared at line 12
--  EXPECT: opt_scalar_abstract_reject.adb:39:11: error: cannot call abstract operation "=" declared at line 12
--  EXPECT: opt_scalar_abstract_reject.adb:40:11: error: cannot call abstract operation "=" declared at line 12
--  EXPECT: opt_scalar_abstract_reject.adb:41:11: error: cannot call abstract operation "=" declared at line 12
--  ERRORS: 13
