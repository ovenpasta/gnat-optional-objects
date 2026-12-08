--  Null inclusion allocates: rejected under restriction No_Allocators
--  (review2/b/b10.ads)
pragma Restrictions (No_Allocators);

package Opt_Reject_No_Allocators is
   type T is record
      I : Integer;
   end record;
   X : null or T;
end Opt_Reject_No_Allocators;

--  TEST: error -gnatX0
--  EXPECT: opt_reject_no_allocators.ads:9:16: error: null inclusion not allowed with restriction No_Allocators
--  ERRORS: 1
