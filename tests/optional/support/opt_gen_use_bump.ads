--  Helper for opt_nat_generic_use.adb: library-level instance of a generic
--  procedure that uses an optional object declared outside of it

with Opt_Gen_Use;
procedure Opt_Gen_Use_Bump is new Opt_Gen_Use.Bump (100);
