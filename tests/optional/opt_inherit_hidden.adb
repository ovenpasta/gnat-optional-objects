--  The private subprograms of a parent unit with parameters null or R, and
--  those with parameters of type R, are inherited where they become visible
--  in a child unit.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_inherit_w.ads support/opt_inherit_w.adb
--  WITH: support/opt_inherit_w-c.ads support/opt_inherit_w-c.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: Hid 4
--  OUTPUT: Hidp 4
--  OUTPUT: Hs 3
--  OUTPUT: Hs U2
--  OUTPUT: CE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_inherit_w.ads support/opt_inherit_w.adb
--  WITH: support/opt_inherit_w-c.ads support/opt_inherit_w-c.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: Hid 4
--  OUTPUT: Hidp 4
--  OUTPUT: Hs 3
--  OUTPUT: Hs U2
--  OUTPUT: CE

--  TEST: run -gnatX0 -gnatVa -gnata
--  WITH: support/opt_inherit_w.ads support/opt_inherit_w.adb
--  WITH: support/opt_inherit_w-c.ads support/opt_inherit_w-c.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: Hid 4
--  OUTPUT: Hidp 4
--  OUTPUT: Hs 3
--  OUTPUT: Hs U2
--  OUTPUT: CE

with Opt_Inherit_W.C; procedure Opt_Inherit_Hidden is begin
   Opt_Inherit_W.C.Go; end Opt_Inherit_Hidden;
