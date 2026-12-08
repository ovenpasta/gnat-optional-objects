--  Helper for opt_nat_generic_use.adb: library-level instance of a generic
--  package that uses an optional object declared outside of it

with Opt_Gen_Use;
package Opt_Gen_Use_Ops is new Opt_Gen_Use.Ops (1000);
