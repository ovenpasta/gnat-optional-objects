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

--  With -gnatX0, "null or T" denotes the optional wrapper of T, and X7 is an
--  object of a constrained subtype of that of String. The aggregates of X3 and
--  X4 (aggregates of T) are resolved (implicit allocation).
--  TEST: compile -gnatc -gnatX0
--  NOT-EXPECT: error

--  -gnatG prints the wrapper type instead of NULL OR T
--  TEST: compile -gnatX0 -gnatG
--  EXPECT: type opt_object__tNI is record
--  EXPECT: opt_object__x1 : opt_object__tNI;
--  EXPECT: opt_object__x2 : aliased opt_object__tNI;
--  EXPECT: opt_object__x3 : constant opt_object__tNI;
--  EXPECT: opt_object__x4 : aliased constant opt_object__tNI;
--  EXPECT: opt_object__x5 : opt_object__tNI;
--  EXPECT: opt_object__x6 : opt_object__tNI;
--  EXPECT: subtype opt_object__x7NIS is string (1 .. 3);
--  NOT-EXPECT: : null or
--  NOT-EXPECT: error:
