--  Null inclusion in the parameter and result profiles of access-to-
--  subprogram types (named and anonymous), like in subprogram declarations

package Opt_Access_Function is
   type T is record
      A : Integer;
   end record;

   type AP is access procedure (X : null or T);
   type AF1 is access function return null or T;
   type AF2 is access function (X : null or T) return null or T;
   type AF3 is access protected function return null or T;
   X1 : access function return null or T;
   X2 : access procedure (X : in out null or T);
   type R is record
      C : access function return null or T;
   end record;
   procedure P (F : access function return null or T);
end Opt_Access_Function;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: type ap is access procedure (x : null or t);
--  EXPECT: type af1 is access function return null or t;
--  EXPECT: type af2 is access function (x : null or t) return null or t;
--  EXPECT: type af3 is access protected function return null or t;
--  EXPECT: x1 : access function return null or t;
--  EXPECT: x2 : access procedure (x : in out null or t);
--  EXPECT: c : access function return null or t;
--  EXPECT: procedure p (f : access function return null or t);
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_access_function.ads:9:37: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_access_function.ads:10:39: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_access_function.ads:11:37: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_access_function.ads:12:49: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_access_function.ads:13:32: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_access_function.ads:14:38: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_access_function.ads:16:34: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_access_function.ads:18:44: error: null inclusion is a GNAT-specific extension
--  ERRORS: 16

--  With -gnatX0 (step 2.4), "null or T" denotes the optional wrapper of T in
--  the profiles of access-to-subprogram types too
--  TEST: compile -gnatX0 -gnatc
--  NOT-EXPECT: error

--  -gnatG prints the wrapper type
--  TEST: compile -gnatX0 -gnatc -gnatG
--  EXPECT: type ap is access procedure (x : tNI);
--  EXPECT: type af1 is access function return tNI;
--  EXPECT: type af2 is access function (x : tNI) return tNI;
--  EXPECT: type af3 is access protected function return tNI;
--  EXPECT: x2 : access procedure (x : in out tNI);
--  EXPECT: procedure p (f : access function return tNI);
--  NOT-EXPECT: error
