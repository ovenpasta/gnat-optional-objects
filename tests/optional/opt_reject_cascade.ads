--  One error per rejected null inclusion, without cascaded errors on the
--  declaration (review2/b/b19.ads: "unconstrained subtype not allowed",
--  "initialization required in class-wide declaration", ...)
with System;
package Opt_Reject_Cascade is
   type F is access procedure;
   subtype Sm is Integer range 1 .. 3;
   type I is interface;
   type SI is synchronized interface;
   type E is (A, B);
   X1 : null or F;
   X2 : null or Sm;
   X3 : null or String;
   X4 : null or Integer;
   X5 : null or I'Class;
   X6 : null or System.Address;
   X7 : null or E;
   type R is record C : null or SI'Class; end record;
end Opt_Reject_Cascade;


--  TEST: error -gnatX0
--  EXPECT: opt_reject_cascade.ads:11:17: error: null inclusion is not yet supported for access types
--  EXPECT: opt_reject_cascade.ads:12:17: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject_cascade.ads:14:17: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject_cascade.ads:15:18: error: null inclusion is not yet supported for class-wide types
--  NOT-EXPECT: opt_reject_cascade.ads:16:
--  EXPECT: opt_reject_cascade.ads:17:17: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject_cascade.ads:18:35: error: null inclusion is not yet supported for class-wide types
--  NOT-EXPECT: unconstrained subtype
--  NOT-EXPECT: initialization required
--  NOT-EXPECT: invalid use of type
--  NOT-EXPECT: unknown discriminants
--  ERRORS: 6
--  (X3, null or String, is accepted since step 3.4)

--  X6 (System.Address, a private type whose full view is elementary) is
--  accepted: where only the partial view is seen, the value is held in a
--  block.
