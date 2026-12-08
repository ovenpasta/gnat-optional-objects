--  Null inclusion allocates: rejected under restriction No_Standard_Storage_Pools
--  (review2/b/b10.ads)
pragma Restrictions (No_Standard_Storage_Pools);

package Opt_Reject_No_Standard_Storage_Pools is
   type T is record
      I : Integer;
   end record;
   X : null or T;
end Opt_Reject_No_Standard_Storage_Pools;

--  TEST: error -gnatX0
--  EXPECT: opt_reject_no_standard_storage_pools.ads:9:16: error: null inclusion not allowed with restriction No_Standard_Storage_Pools
--  ERRORS: 1
