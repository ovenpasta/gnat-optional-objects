--  A private type completed by a scalar type that includes null: outside of
--  the package, null and the values are not known (IL), and null cannot be
--  added to it (NS, not supported yet), whether this is written before or
--  after the completion, in an instance or for a derived type. A user-defined
--  equality declared before the completion is rejected as well.

procedure Opt_Private_Scalar_Reject is
   package Pk is
      type P is private;
      type Q is private;
      type U is private;
      function F return null or Q;                                --  NS
      function "=" (L, R : U) return Boolean is abstract;         --  NS
      type G is tagged private;
      type S (N : Integer) is private;
      type I;
      procedure R (X : access I; Y : null or I);                  --  NS
      type I is null or range 1 .. 9;
   private
      type P is null or range 1 .. 9;
      type Q is null or range 1 .. 9;
      type U is null or range 1 .. 9;
      type G is null or range 1 .. 9;                             --  IL
      type S is null or range 1 .. 9;                             --  IL
   end Pk;
   use Pk;

   type D is new P;

   generic
      type F is private;
   package Gen is
      X : null or F;
   end Gen;

   package Inst is new Gen (P);                                   --  NS

   A : P := null;                                                 --  IL
   B : P := 3;                                                    --  IL
   C : null or P;                                                 --  NS
   E : null or D;                                                 --  NS
begin
   A := B + 1;                                                    --  IL
   if A = null then                                               --  IL
      null;
   end if;
end Opt_Private_Scalar_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_private_scalar_reject.adb:12:33: error: null inclusion is not yet supported for a type whose full view includes null
--  EXPECT: opt_private_scalar_reject.adb:13:16: error: user-defined equality on optional objects is not yet supported
--  EXPECT: opt_private_scalar_reject.adb:17:46: error: null inclusion is not yet supported for a type whose full view includes null
--  EXPECT: opt_private_scalar_reject.adb:23:12: error: full declaration of private type "G" defined at line 14 must be a tagged type
--  EXPECT: opt_private_scalar_reject.adb:24:07: error: missing discriminants in full type declaration
--  EXPECT: opt_private_scalar_reject.adb:36:04: error: instantiation error at line 33
--  EXPECT: opt_private_scalar_reject.adb:36:04: error: null inclusion is not yet supported for a type whose full view includes null
--  EXPECT: opt_private_scalar_reject.adb:38:13: error: expected private type "P" defined at line 9
--  EXPECT: opt_private_scalar_reject.adb:38:13: error: found type universal access
--  EXPECT: opt_private_scalar_reject.adb:39:13: error: expected private type "P" defined at line 9
--  EXPECT: opt_private_scalar_reject.adb:39:13: error: found type universal integer
--  EXPECT: opt_private_scalar_reject.adb:40:16: error: null inclusion is not yet supported for a type whose full view includes null
--  EXPECT: opt_private_scalar_reject.adb:41:16: error: null inclusion is not yet supported for a type whose full view includes null
--  EXPECT: opt_private_scalar_reject.adb:43:11: error: invalid operand types for operator "+"
--  EXPECT: opt_private_scalar_reject.adb:43:11: error: left operand has private type "P" defined at line 9
--  EXPECT: opt_private_scalar_reject.adb:43:11: error: right operand has type universal integer
--  EXPECT: opt_private_scalar_reject.adb:44:09: error: invalid operand types for operator "="
--  EXPECT: opt_private_scalar_reject.adb:44:09: error: left operand has private type "P" defined at line 9
--  EXPECT: opt_private_scalar_reject.adb:44:09: error: right operand has type universal access
--  ERRORS: 19
