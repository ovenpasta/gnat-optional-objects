--  Null inclusion allocates: rejected under restriction No_Implicit_Heap_Allocations
--  (review2/b/b10.ads)
pragma Restrictions (No_Implicit_Heap_Allocations);

package Opt_Reject_No_Implicit_Heap_Allocations is
   type T is record
      I : Integer;
   end record;
   X : null or T;
end Opt_Reject_No_Implicit_Heap_Allocations;

--  TEST: error -gnatX0
--  EXPECT: opt_reject_no_implicit_heap_allocations.ads:9:16: error: null inclusion not allowed with restriction No_Implicit_Heap_Allocations
--  ERRORS: 1
