--  The private subprograms of a parent unit with parameters or a result null
--  or T become visible in a child unit for a type derived from T with a
--  constraint; null can be passed to them.

--  TEST: run -gnatX0
--  WITH: support/opt_inherit_y.ads support/opt_inherit_y.adb
--  WITH: support/opt_inherit_y-c.ads support/opt_inherit_y-c.adb
--  VALGRIND
--  OUTPUT: H A TRUE
--  OUTPUT: H V TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_inherit_y.ads support/opt_inherit_y.adb
--  WITH: support/opt_inherit_y-c.ads support/opt_inherit_y-c.adb
--  VALGRIND
--  OUTPUT: H A TRUE
--  OUTPUT: H V TRUE

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_inherit_y.ads support/opt_inherit_y.adb
--  WITH: support/opt_inherit_y-c.ads support/opt_inherit_y-c.adb
--  VALGRIND
--  OUTPUT: H A TRUE
--  OUTPUT: H V TRUE

with Opt_Inherit_Y.C; procedure Opt_Inherit_Hidden_2 is begin
   Opt_Inherit_Y.C.Go; end Opt_Inherit_Hidden_2;
