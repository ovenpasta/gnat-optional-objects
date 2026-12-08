--  Null inclusion in a body: local declarations, a declare block and a
--  subprogram body with a separate spec (phase 1: syntax only)

procedure Opt_Body is
   type T is record
      A : Integer;
   end record;

   function F (X : null or T) return null or T;

   function F (X : null or T) return null or T is
      L : null or T;
   begin
      return X;
   end F;

begin
   declare
      Y : null or T;
   begin
      null;
   end;
end Opt_Body;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: function f (x : null or t) return null or t;
--  EXPECT: function f (x : null or t) return null or t is
--  EXPECT: l : null or t;
--  EXPECT: y : null or t;
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_body.adb:9:20: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_body.adb:11:20: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_body.adb:12:11: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_body.adb:19:11: error: null inclusion is a GNAT-specific extension
--  EXPECT: unit must be compiled with -gnatX0
--  ERRORS: 8

--  With -gnatX0 (step 2.4), parameters and results are supported, so the
--  whole unit is legal; spec and body of F conform
--  TEST: compile -gnatX0
--  NOT-EXPECT: error

--  -gnatG prints the wrapper type for the parameters, results and objects
--  TEST: compile -gnatX0 -gnatG
--  EXPECT: function opt_body__f (x : opt_body__tNI) return opt_body__tNI;
--  EXPECT: function opt_body__f (x : opt_body__tNI) return opt_body__tNI is
--  EXPECT: l : opt_body__tNI;
--  EXPECT: y : opt_body__tNI;
