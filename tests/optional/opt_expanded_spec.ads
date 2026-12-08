--  Phase 2.1: expanded code of optional wrappers declared in a library
--  package spec: mutual recursion through an incomplete type, record type
--  not frozen at its first null inclusion, array type already frozen

package Opt_Expanded_Spec is
   type A;
   type B is record
      W  : Integer;
      As : null or A;
   end record;
   type A is record
      V  : Integer;
      Bs : null or B;
   end record;

   type Rec is record
      I : Integer;
   end record;
   subtype ORec is null or Rec;
   X : ORec;

   type Vec is array (Positive range <>) of Integer;
   Empty_Vec : constant Vec (1 .. 0) := (others => 0);
   Y : null or Vec;
end Opt_Expanded_Spec;

--  The wrapper of incomplete A is declared before B, the wrapper of B (not
--  frozen) before A; their bodies are emitted at the freeze points of A and
--  B. The wrapper of Rec is declared before ORec, its bodies emitted when
--  Rec is frozen. Vec is frozen at its null inclusion, so the bodies of its
--  wrapper immediately follow the specs, before Y.
--  (EXPECT cannot check the order; see the comments above, and the order
--  is checked by hand in the phase 2.1 report)
--  TEST: compile -gnatX0 -gnatG
--  EXPECT: type opt_expanded_spec__a;
--  EXPECT: type opt_expanded_spec__aNIR is access opt_expanded_spec__a;
--  EXPECT: as : opt_expanded_spec__aNI;
--  EXPECT: type opt_expanded_spec__bNIR is access opt_expanded_spec__b;
--  EXPECT: bs : opt_expanded_spec__bNI;
--  EXPECT: freeze opt_expanded_spec__a [
--  EXPECT: end opt_expanded_spec__aNIA;
--  EXPECT: freeze opt_expanded_spec__b [
--  EXPECT: end opt_expanded_spec__bNIF;
--  EXPECT: subtype opt_expanded_spec__orec is opt_expanded_spec__recNI;
--  EXPECT: opt_expanded_spec__x : opt_expanded_spec__orec;
--  EXPECT: freeze opt_expanded_spec__rec [
--  EXPECT: end opt_expanded_spec__recNIA;
--  EXPECT: end opt_expanded_spec__vecNIA;
--  EXPECT: opt_expanded_spec__y : opt_expanded_spec__vecNI;
--  NOT-EXPECT: collection
--  NOT-EXPECT: : null or
--  NOT-EXPECT: : error:
