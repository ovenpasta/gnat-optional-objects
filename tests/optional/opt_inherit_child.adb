--  Derived types in a child unit: the private subprograms of the parent unit
--  are inherited with null or D where they are for parameters of type D.

--  TEST: run -gnatX0
--  WITH: support/opt_inherit_v.ads support/opt_inherit_v.adb
--  WITH: support/opt_inherit_v-c.ads support/opt_inherit_v-c.adb
--  VALGRIND
--  OUTPUT: PubFALSE
--  OUTPUT: PubTRUE
--  OUTPUT: PubTRUE
--  OUTPUT: Hidp
--  OUTPUT: HidTRUE
--  OUTPUT: PubTRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_inherit_v.ads support/opt_inherit_v.adb
--  WITH: support/opt_inherit_v-c.ads support/opt_inherit_v-c.adb
--  VALGRIND
--  OUTPUT: PubFALSE
--  OUTPUT: PubTRUE
--  OUTPUT: PubTRUE
--  OUTPUT: Hidp
--  OUTPUT: HidTRUE
--  OUTPUT: PubTRUE

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_inherit_v.ads support/opt_inherit_v.adb
--  WITH: support/opt_inherit_v-c.ads support/opt_inherit_v-c.adb
--  VALGRIND
--  OUTPUT: PubFALSE
--  OUTPUT: PubTRUE
--  OUTPUT: PubTRUE
--  OUTPUT: Hidp
--  OUTPUT: HidTRUE
--  OUTPUT: PubTRUE

with Opt_Inherit_V.C;
procedure Opt_Inherit_Child is
   package L is
      type G is new Opt_Inherit_V.C.D;
   end L;
   use L;
   X : null or G;
begin
   Opt_Inherit_V.C.Go; Pub (X);
end Opt_Inherit_Child;
