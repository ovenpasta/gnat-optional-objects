--  Helper for opt_run_ghost.adb (review2/b/b38.ads): the wrapper is first
--  needed in a Ghost package, then outside of it

package Opt_Ghost_Pkg is
   type T is record
      I : Integer;
   end record;
   package GP with Ghost is
      X : null or T;
   end GP;
   Y : null or T;
end Opt_Ghost_Pkg;
