--  Null inclusions in a generic template that are rejected in the template
--  (the kind of the formal type is known not to be supported), next to the
--  legal ones (formal private types, definite or not, formal array and
--  derived types, formal tagged private types, a record type of the
--  template); the profile of a generic subprogram is rejected too.

package Opt_Gen_Reject is
   type R is record
      I : Integer;
   end record;

   generic
      type LP is limited private;
      type D is (<>);
      type FI;
      type A is access Integer;
      type IF1 is interface;
      type OK (<>) is private;
      type OK2 is private;
      type Arr is array (Positive range <>) of Integer;
      type Der is new R;
      type TP is tagged private;
   package G is
      X1 : null or LP;
      X2 : null or D;
      X3 : null or A;
      X4 : null or IF1'Class;
      X6 : null or OK;
      X7 : null or Arr;
      X8 : null or Der;
      X9 : null or TP;
      type Rec is record
         C : null or FI;
         E : null or OK2;
         N : null or Rec;
      end record;
   end G;

   generic
      type E is private;
   function F (X : E) return null or E;

   generic
      type E is private;
   procedure P (X : null or E);
end Opt_Gen_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_gen_reject.ads:24:20: error: null inclusion is not yet supported for limited types
--  EXPECT: opt_gen_reject.ads:25:20: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_gen_reject.ads:26:20: error: null inclusion is not yet supported for access types
--  EXPECT: opt_gen_reject.ads:27:23: error: null inclusion is not yet supported for class-wide types
--  EXPECT: opt_gen_reject.ads:33:22: error: null inclusion is not supported for formal incomplete types
--  EXPECT: opt_gen_reject.ads:41:38: error: null inclusion is not yet supported in the profile of a generic subprogram
--  EXPECT: opt_gen_reject.ads:45:29: error: null inclusion is not yet supported in the profile of a generic subprogram
--  NOT-EXPECT: opt_gen_reject.ads:28:
--  NOT-EXPECT: opt_gen_reject.ads:29:
--  NOT-EXPECT: opt_gen_reject.ads:30:
--  NOT-EXPECT: opt_gen_reject.ads:31:
--  NOT-EXPECT: opt_gen_reject.ads:34:
--  NOT-EXPECT: opt_gen_reject.ads:35:
--  ERRORS: 7
