--  Inlined subprograms with null inclusions (review2/m): with front-end
--  inlining (-gnatN) they are not inlined, and with back-end inlining
--  (-gnatn) the body analyzed for inlining is not mistaken for a generic
--  unit; both compile, link and run.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Inline_Pkg;

procedure Opt_Run_Inline is
begin
   Opt_Inline_Pkg.P;
   Opt_Inline_Pkg.P2;
   Put_Line ("done");
end Opt_Run_Inline;

--  TEST: run -gnatX0 -gnatN
--  WITH: support/opt_inline_pkg.ads support/opt_inline_pkg.adb
--  VALGRIND
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatn -O2
--  WITH: support/opt_inline_pkg.ads support/opt_inline_pkg.adb
--  VALGRIND
--  OUTPUT: done

--  No spurious error when the body is analyzed for inlining in the client
--  (compiling opt_inline_pkg.adb itself with -gnatN -gnatwp gives
--  "cannot inline "P" (null inclusion)")
--  TEST: compile -gnatX0 -gnatN -gnatwp
--  WITH: support/opt_inline_pkg.ads support/opt_inline_pkg.adb
--  NOT-EXPECT: in generic units
--  NOT-EXPECT: : error:
