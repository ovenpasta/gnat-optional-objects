--  Derived types that complete a private or an incomplete type inherit the
--  subprograms of the parent with null or D; derivation from such a private
--  type in another unit.

--  TEST: run -gnatX0
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  WITH: support/opt_inherit_d.ads support/opt_inherit_d.adb
--  VALGRIND
--  OUTPUT: rec 4, heap 4
--  OUTPUT: rec 4, heap 4
--  OUTPUT: rec 5, heap 4
--  OUTPUT: priv2 a string that is long enough 4
--  OUTPUT: priv2 a string that is long enough 5
--  OUTPUT: rec 5, heap 5
--  OUTPUT: rec 5, heap 5
--  OUTPUT: rec 8, heap 8
--  OUTPUT: rec 6, heap 4
--  OUTPUT: V
--  OUTPUT: def 7, heap 6 5, heap 5 7, heap 7
--  OUTPUT: rec 3, heap 3
--  OUTPUT: rec 9, heap 9

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  WITH: support/opt_inherit_d.ads support/opt_inherit_d.adb
--  VALGRIND
--  OUTPUT: rec 4, heap 4
--  OUTPUT: rec 4, heap 4
--  OUTPUT: rec 5, heap 4
--  OUTPUT: priv2 a string that is long enough 4
--  OUTPUT: priv2 a string that is long enough 5
--  OUTPUT: rec 5, heap 5
--  OUTPUT: rec 5, heap 5
--  OUTPUT: rec 8, heap 8
--  OUTPUT: rec 6, heap 4
--  OUTPUT: V
--  OUTPUT: def 7, heap 6 5, heap 5 7, heap 7
--  OUTPUT: rec 3, heap 3
--  OUTPUT: rec 9, heap 9

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  WITH: support/opt_inherit_d.ads support/opt_inherit_d.adb
--  VALGRIND
--  OUTPUT: rec 4, heap 4
--  OUTPUT: rec 4, heap 4
--  OUTPUT: rec 5, heap 4
--  OUTPUT: priv2 a string that is long enough 4
--  OUTPUT: priv2 a string that is long enough 5
--  OUTPUT: rec 5, heap 5
--  OUTPUT: rec 5, heap 5
--  OUTPUT: rec 8, heap 8
--  OUTPUT: rec 6, heap 4
--  OUTPUT: V
--  OUTPUT: def 7, heap 6 5, heap 5 7, heap 7
--  OUTPUT: rec 3, heap 3
--  OUTPUT: rec 9, heap 9

with Opt_Inherit_D;
procedure Opt_Inherit_Private is
   package Q is
      type W is new Opt_Inherit_D.T;
   end Q;
   use Q;
   X : null or Opt_Inherit_D.T := Opt_Inherit_D.Mk (3);
   Y : null or W := Mk (9);
begin
   Opt_Inherit_D.Go; Opt_Inherit_D.Dump (X); Dump (Y);
end Opt_Inherit_Private;
