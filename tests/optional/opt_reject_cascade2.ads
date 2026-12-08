--  Incomplete types in null inclusions: one error per null inclusion,
--  without "invalid use of type before its full declaration"
--  (review2/b/b27.ads); I1 is never completed (ordinary error)
package Opt_Reject_Cascade2 is
   type I1;
   type I2 is tagged;
   type I3;
   type I4;
   type R is record
      A : null or I1;
      B : null or I2;
      C : null or I3;
      D : null or I4;
   end record;
   type I2 is tagged null record;
   type I3 is new Integer;
   type I4 is access Integer;
end Opt_Reject_Cascade2;


--  TEST: error -gnatX0
--  EXPECT: opt_reject_cascade2.ads:5:09: error: no declaration in visible part for incomplete type "I1" defined at line 5
--  NOT-EXPECT: opt_reject_cascade2.ads:11:
--  EXPECT: opt_reject_cascade2.ads:12:19: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject_cascade2.ads:13:19: error: null inclusion is not yet supported for access types
--  NOT-EXPECT: unconstrained subtype
--  NOT-EXPECT: initialization required
--  NOT-EXPECT: invalid use of type
--  NOT-EXPECT: unknown discriminants
--  ERRORS: 3

--  B (a tagged incomplete type completed by a tagged record type) is
--  accepted since null inclusions of specific tagged types are supported.
