--  A generic package without a body, whose compilation uses the optional type
--  of a type of another unit: used to crash the compiler

--  TEST: compile -gnatX0
--  WITH: support/opt_li_types.ads support/opt_li_other.ads
--  TEST: compile -gnatX0 -O2 -gnatn
--  WITH: support/opt_li_types.ads support/opt_li_other.ads

with Opt_Li_Other;
with Opt_Li_Types;

generic
   type E is private;
package Opt_Generic_Library_Spec is
   X : null or Opt_Li_Other.S;
   Y : Opt_Li_Types.Opt;
   Z : null or String;
   T : null or E;
end Opt_Generic_Library_Spec;
