--  Optional wrappers first created in Ghost code and then needed by normal
--  code (review2/b/b39.adb, b21.ads, b38.ads): with the default (ignored)
--  Ghost policy, the Ghost code is removed but the wrapper used by normal
--  code must remain; with -gnata (checked Ghost code) everything is kept.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ghost_Obj;
with Opt_Ghost_Pkg;

procedure Opt_Run_Ghost is
   type T is record
      I : Integer;
   end record;
   G : null or T with Ghost;
   Y : null or T;
   Z : null or T := Y;
begin
   Opt_Ghost_Obj.Y := Opt_Ghost_Obj.Y;
   Opt_Ghost_Pkg.Y := Opt_Ghost_Pkg.Y;
   Y := Z;
   Put_Line ("done");
end Opt_Run_Ghost;

--  TEST: run -gnatX0
--  WITH: support/opt_ghost_obj.ads support/opt_ghost_pkg.ads
--  VALGRIND
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_ghost_obj.ads support/opt_ghost_pkg.ads
--  VALGRIND
--  OUTPUT: done
