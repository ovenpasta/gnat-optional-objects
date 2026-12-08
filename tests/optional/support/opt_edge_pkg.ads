--  Helper for opt_run_edge.adb: a type of a package spec, frozen, used in
--  null inclusions in the package body

package Opt_Edge_Pkg is
   type Rec is record
      I : Integer;
   end record;
   procedure Run;
end Opt_Edge_Pkg;
