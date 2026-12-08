--  Helper for opt_run_inline.adb (review2/m/mm.ads)

package Opt_Inline_Pkg is
   type T is record I : Integer; end record;
   X : null or T;
   procedure P with Inline;
   procedure P2 with Inline;
end Opt_Inline_Pkg;
