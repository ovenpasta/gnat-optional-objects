--  Where a private type T is completed by a derived scalar type, null or T of
--  a unit that sees the private view cannot be passed to an inherited
--  subprogram; null can.

--  TEST: error -gnatX0 -gnata
--  WITH: support/opt_inherit_z.ads support/opt_inherit_z2.ads
--  ERRORS: 2
--  EXPECT: actual for "X" cannot be passed to inherited subprogram "Show"
--  EXPECT: one of the types is private where its null inclusion is declared

with Opt_Inherit_Z2;
procedure Opt_Inherit_Z.Call is
begin
   Show (null);
   Show (Opt_Inherit_Z2.V);
end Opt_Inherit_Z.Call;
