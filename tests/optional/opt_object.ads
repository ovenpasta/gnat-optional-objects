--  Null inclusion in object declarations (phase 1: syntax only)

package Opt_Object is
   type T is record
      A : Integer;
   end record;

   X1 : null or T;
   X2 : aliased null or T;
   X3 : constant null or T := (A => 1);
   X4 : aliased constant null or T := (A => 2);
   X5, X6 : null or T;
   X7 : null or String (1 .. 3);
end Opt_Object;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: x1 : null or t;
--  EXPECT: x2 : aliased null or t;
--  EXPECT: x3 : constant null or t := (
--  EXPECT: x4 : aliased constant null or t := (
--  EXPECT: x5, x6 : null or t;
--  EXPECT: x7 : null or string (1 .. 3);
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_object.ads:8:09: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_object.ads:9:17: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_object.ads:10:18: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_object.ads:11:26: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_object.ads:12:13: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_object.ads:13:09: error: null inclusion is a GNAT-specific extension
--  EXPECT: unit must be compiled with -gnatX0
--  ERRORS: 12

--  With -gnatX0 (phase 2.1), "null or T" denotes the optional wrapper of T.
--  The constrained X7 is rejected. Since step 2.4, the aggregates of X3 and
--  X4 (aggregates of T) are resolved (implicit allocation).
--  TEST: error -gnatX0
--  EXPECT: opt_object.ads:13:17: error: null inclusion of a constrained subtype is not yet supported
--  ERRORS: 1

--  -gnatG prints the wrapper type instead of NULL OR T, except for the
--  rejected X7; X3 and X4 are built in place (expansion is done with -gnatc
--  off but the error stops code generation)
--  TEST: error -gnatX0 -gnatG
--  EXPECT: type tNI is record
--  EXPECT: x1 : tNI;
--  EXPECT: x2 : aliased tNI;
--  EXPECT: x3 : constant tNI;
--  EXPECT: x4 : aliased constant tNI;
--  EXPECT: x5 : tNI;
--  EXPECT: x6 : tNI;
--  EXPECT: x7 : null or string (1 .. 3);
--  ERRORS: 1

--  Positive control for opt_invariant.adb: the -gnatdt tree dump shows the
--  flag when it is set
--  TEST: error -gnatX0 -gnatdt
--  EXPECT: Null_Inclusion_Present = True
--  ERRORS: 1
