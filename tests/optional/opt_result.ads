--  Null inclusion in function results (phase 1: syntax only)

package Opt_Result is
   type T is record
      A : Integer;
   end record;

   function F1 return null or T;
   function F2 (X : Integer) return null or T;
   function F3 (X : T) return null or T is (X);
   function F4 return null or T renames F1;
   generic
   function G1 return null or T;
   generic
   function G2 (X : Integer) return null or T;
   generic
      with function H return null or T;
   package GP is
   end GP;
end Opt_Result;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: function f1 return null or t;
--  EXPECT: function f2 (x : integer) return null or t;
--  EXPECT: function f3 (x : t) return null or t is
--  EXPECT: function f4 return null or t renames f1;
--  EXPECT: function g1 return null or t;
--  EXPECT: function g2 (x : integer) return null or t;
--  EXPECT: with function h return null or t;
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_result.ads:8:23: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_result.ads:9:37: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_result.ads:10:31: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_result.ads:11:23: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_result.ads:13:23: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_result.ads:15:37: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_result.ads:17:30: error: null inclusion is a GNAT-specific extension
--  EXPECT: unit must be compiled with -gnatX0
--  ERRORS: 14

--  With -gnatX0 (step 2.4), "null or T" denotes the optional wrapper of T in
--  function results, also of expression functions and renamings; the
--  profiles of generic subprograms are rejected, a generic formal function
--  may return null or T when the wrapper of T is declared before
--  TEST: error -gnatX0
--  EXPECT: opt_result.ads:13:31: error: null inclusion is not yet supported in the profile of a generic subprogram
--  EXPECT: opt_result.ads:15:45: error: null inclusion is not yet supported in the profile of a generic subprogram
--  NOT-EXPECT: opt_result.ads:17:
--  NOT-EXPECT: opt_result.ads:10:
--  ERRORS: 2

--  -gnatG prints the wrapper type, except in the generic subprograms
--  TEST: error -gnatX0 -gnatG
--  EXPECT: function f1 return tNI;
--  EXPECT: function f2 (x : integer) return tNI;
--  EXPECT: function f3 (x : t) return tNI;
--  EXPECT: function f4 return tNI renames f1;
--  EXPECT: function g1 return null or t;
--  EXPECT: function g2 (x : integer) return null or t;
--  EXPECT: with function h return tNI;
--  ERRORS: 2

