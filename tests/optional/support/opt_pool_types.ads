--  Helper for opt_run_pool.adb: types declared under a pragma
--  Default_Storage_Pool naming a user pool

with Opt_CPool;

package Opt_Pool_Types is
   pragma Default_Storage_Pool (Opt_CPool.The_Pool);
   type T is record
      I : Integer;
      S : String (1 .. 10);
   end record;
   subtype O is null or T;
   type T_Access is access T;   --  uses the user pool
end Opt_Pool_Types;
