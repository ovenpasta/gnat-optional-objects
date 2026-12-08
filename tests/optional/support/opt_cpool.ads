--  Helper for opt_run_pool.adb (review2/a5): a storage pool that counts
--  its operations and offsets its blocks, so that a block released by
--  another pool is detected (by valgrind)

with System.Storage_Pools; use System.Storage_Pools;
with System.Storage_Elements; use System.Storage_Elements;
with System;
package Opt_CPool is
   type Pool is new Root_Storage_Pool with null record;
   overriding procedure Allocate (P : in out Pool; A : out System.Address;
     S : Storage_Count; Al : Storage_Count);
   overriding procedure Deallocate (P : in out Pool; A : System.Address;
     S : Storage_Count; Al : Storage_Count);
   overriding function Storage_Size (P : Pool) return Storage_Count is (1000);
   Allocs, Deallocs : Natural := 0;
   The_Pool : Pool;
end Opt_CPool;
