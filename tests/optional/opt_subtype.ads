--  Null inclusion in subtype declarations (phase 1: syntax only)

package Opt_Subtype is
   type T is record
      A : Integer;
   end record;

   subtype S1 is null or T;
   subtype S2 is null or String (1 .. 10);
   subtype S3 is null or Integer range 1 .. 10;
end Opt_Subtype;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: subtype s1 is null or t;
--  EXPECT: subtype s2 is null or string (1 .. 10);
--  EXPECT: subtype s3 is null or integer range 1 .. 10;
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_subtype.ads:8:18: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_subtype.ads:9:18: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_subtype.ads:10:18: error: null inclusion is a GNAT-specific extension
--  EXPECT: unit must be compiled with -gnatX0
--  ERRORS: 6

--  With -gnatX0 (phase 2.1), S1 is a subtype of the optional wrapper of T;
--  the constrained and elementary forms are rejected
--  TEST: error -gnatX0
--  EXPECT: opt_subtype.ads:9:26: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_subtype.ads:10:26: error: null inclusion is not yet supported for elementary types
--  ERRORS: 2

--  -gnatG prints the wrapper type for S1, NULL OR for the rejected ones
--  TEST: error -gnatX0 -gnatG
--  EXPECT: subtype s1 is tNI;
--  EXPECT: subtype s2 is null or string (1 .. 10);
--  EXPECT: subtype s3 is null or integer range 1 .. 10;
--  ERRORS: 2
