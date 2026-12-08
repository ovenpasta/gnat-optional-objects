--  Null inclusion in parameter specifications (phase 1: syntax only)

package Opt_Param is
   type T is record
      A : Integer;
   end record;

   procedure P1 (X : null or T);
   procedure P2 (X : in null or T);
   procedure P3 (X : in out null or T);
   procedure P4 (X : out null or T);
   procedure P5 (X : aliased in out null or T);
   procedure P6 (X, Y : null or T);
   function F1 (X : null or T) return Integer;
   generic
   procedure G1 (X : null or T);
   type AP is access procedure (X : null or T);

   protected type PT is
      entry E (X : in null or T);
   end PT;
end Opt_Param;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: procedure p1 (x : null or t);
--  EXPECT: procedure p2 (x : in null or t);
--  EXPECT: procedure p3 (x : in out null or t);
--  EXPECT: procedure p4 (x : out null or t);
--  EXPECT: procedure p5 (x : in out aliased null or t);
--  EXPECT: procedure p6 (x, y : null or t);
--  EXPECT: function f1 (x : null or t) return integer;
--  EXPECT: procedure g1 (x : null or t);
--  EXPECT: type ap is access procedure (x : null or t);
--  EXPECT: entry e (x : in null or t);
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_param.ads:8:22: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:9:25: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:10:29: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:11:26: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:12:37: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:13:25: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:14:21: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:16:22: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:17:37: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_param.ads:20:23: error: null inclusion is a GNAT-specific extension
--  EXPECT: unit must be compiled with -gnatX0
--  ERRORS: 20

--  With -gnatX0 (step 2.4), "null or T" denotes the optional wrapper of T in
--  parameter specifications of every mode, also in access-to-subprogram
--  types and entries; only the profile of the generic subprogram is rejected
--  TEST: error -gnatX0
--  EXPECT: opt_param.ads:16:30: error: null inclusion is not yet supported in the profile of a generic subprogram
--  ERRORS: 1

--  -gnatG prints the wrapper type, except in the generic unit
--  TEST: error -gnatX0 -gnatG
--  EXPECT: procedure p1 (x : tNI);
--  EXPECT: procedure p2 (x : in tNI);
--  EXPECT: procedure p3 (x : in out tNI);
--  EXPECT: procedure p4 (x : out tNI);
--  EXPECT: procedure p5 (x : in out aliased tNI);
--  EXPECT: procedure p6 (x : tNI; y : tNI);
--  EXPECT: function f1 (x : tNI) return integer;
--  EXPECT: procedure g1 (x : null or t);
--  EXPECT: type ap is access procedure (x : tNI);
--  EXPECT: entry e (x : in tNI);
--  ERRORS: 1
