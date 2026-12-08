--  Null inclusion needs heap storage: rejected under
--  pragma Default_Storage_Pool (null) (review2/b/b09.ads)
pragma Default_Storage_Pool (null);

package Opt_Reject_Pool is
   type T is record
      I : Integer;
   end record;
   X : null or T;
   type R is record
      Next : null or R;
   end record;
end Opt_Reject_Pool;

--  TEST: error -gnatX0
--  EXPECT: opt_reject_pool.ads:9:16: error: null inclusion needs heap storage, not allowed with pragma Default_Storage_Pool (null)
--  EXPECT: opt_reject_pool.ads:11:22: error: null inclusion needs heap storage, not allowed with pragma Default_Storage_Pool (null)
--  NOT-EXPECT: empty storage pool
--  ERRORS: 2
