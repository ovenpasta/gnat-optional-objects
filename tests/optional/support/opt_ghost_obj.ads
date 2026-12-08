--  Helper for opt_run_ghost.adb (review2/b/b21.ads): the wrapper is first
--  needed by an ignored Ghost object, then by a normal one

package Opt_Ghost_Obj is
   type T is record
      I : Integer;
   end record;
   G : null or T with Ghost;
   Y : null or T;
end Opt_Ghost_Obj;
