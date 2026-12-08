--  Null inclusion in the profiles of generic formal subprograms, and in
--  declarations of a generic package that is instantiated twice

package Opt_Generic_Formal is
   type T is record
      A : Integer;
   end record;

   generic
      with procedure FP (X : null or T);
      with function FF (X : in out null or T) return null or T is <>;
      with procedure FN (X : null or T) is null;
   package G is
      V : null or T;
      procedure P (Y : null or T);
   end G;

   procedure My_FP (X : T) is null;
   function FF (X : in out T) return T is (X);

   package I1 is new G (My_FP);
   package I2 is new G (FP => My_FP, FF => FF);
end Opt_Generic_Formal;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: with procedure fp (x : null or t);
--  EXPECT: with function ff (x : in out null or t) return null or t is <>;
--  EXPECT: with procedure fn (x : null or t);
--  EXPECT: v : null or t;
--  EXPECT: procedure p (y : null or t);
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_generic_formal.ads:10:30: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_generic_formal.ads:11:36: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_generic_formal.ads:12:30: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_generic_formal.ads:14:11: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_generic_formal.ads:15:24: error: null inclusion is a GNAT-specific extension
--  ERRORS: 10

--  With -gnatX0, a null inclusion in the profile of a generic formal
--  subprogram needs a wrapper of T declared before the generic unit (it
--  cannot be declared in the generic formal part); the instantiations then
--  fail to match the formal subprograms
--  TEST: error -gnatX0
--  EXPECT: opt_generic_formal.ads:10:38: error: null inclusion is not yet supported in this context
--  EXPECT: opt_generic_formal.ads:11:44: error: null inclusion is not yet supported in this context
--  EXPECT: opt_generic_formal.ads:11:62: error: null inclusion is not yet supported in this context
--  EXPECT: opt_generic_formal.ads:12:38: error: null inclusion is not yet supported in this context
--  NOT-EXPECT: opt_generic_formal.ads:14:
--  NOT-EXPECT: opt_generic_formal.ads:15:
--  ERRORS: 10
