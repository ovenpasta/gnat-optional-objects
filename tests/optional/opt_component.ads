--  Null inclusion in component definitions (phase 1: syntax only)

package Opt_Component is
   type T is record
      A : Integer;
   end record;

   type Tree is record
      Data        : Integer;
      Left, Right : null or T;
      Al          : aliased null or T;
      Init        : null or T := (A => 0);
   end record;

   type Arr is array (1 .. 3) of null or T;
   type Arr_Al is array (Positive range <>) of aliased null or T;
   V : array (1 .. 2) of null or T;
end Opt_Component;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: left, right : null or t;
--  EXPECT: al : aliased null or t;
--  EXPECT: init : null or t := (
--  EXPECT: type arr is array (1 .. 3) of null or t;
--  EXPECT: type arr_al is array (positive range <>) of aliased null or t;
--  EXPECT: v : array (1 .. 2) of null or t;
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_component.ads:10:21: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_component.ads:11:29: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_component.ads:12:21: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_component.ads:15:34: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_component.ads:16:56: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_component.ads:17:26: error: null inclusion is a GNAT-specific extension
--  EXPECT: unit must be compiled with -gnatX0
--  ERRORS: 12

--  With -gnatX0 (phase 2.1), "null or T" denotes the optional wrapper of T
--  in each position. Since step 2.4, the default expression of Init, an
--  aggregate of T, is resolved too (implicit allocation).
--  TEST: compile -gnatX0
--  NOT-EXPECT: error

--  -gnatG prints the wrapper type instead of NULL OR T
--  TEST: compile -gnatX0 -gnatG
--  EXPECT: type opt_component__tNI is record
--  EXPECT: left : opt_component__tNI;
--  EXPECT: right : opt_component__tNI;
--  EXPECT: al : aliased opt_component__tNI;
--  EXPECT: init : opt_component__tNI := (
--  EXPECT: type opt_component__arr is array (1 .. 3) of opt_component__tNI;
--  EXPECT: type opt_component__arr_al is array (1 .. 16#7FFF_FFFF# range <>) of
--  EXPECT: array (1 .. 2) of opt_component__tNI;
--  NOT-EXPECT: : null or
--  NOT-EXPECT: : error:
