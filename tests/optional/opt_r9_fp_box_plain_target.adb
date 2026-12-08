--  review 8 fuzz: aggregate with <> assigned to a plain record target whose
--  right-hand side reads a part of the target.
--  (source: tools/review8/fuzz/repro/fp_box_aggregate_plain_target.adb)

--  Fuzzer finding (seed 1138, a "no-nuke" program: reduced with reduce.py,
--  then by hand). FALSE POSITIVE of the interference check: no call, no
--  other path, nothing can release anything while the right-hand side is
--  evaluated, yet the assignment raises Program_Error "in use".
--
--  Trigger: target is a plain (non-optional) record with optional
--  components; the aggregate reads a part of an optional component of the
--  target (R.A.K) AND gives another optional component as <> (box), alone or
--  via "others => <>". With "B => null" instead of "B => <>", or with the
--  value read into a temporary first, or with an optional target
--  (X : null or Rec), there is no exception.
--
--  Commands: gnatmake -q -f -gnatX0 -g fp_box_aggregate_plain_target.adb && ./fp_box_aggregate_plain_target
--            (same at -O2; valgrind clean)
--  Actual:   PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  Expected: ok 2    (what -gnatp prints)
--  Known-not-done list: probably the same family as FP4 (plain record
--  target whose right-hand side refers to a part of the target), but FP4
--  is described as "P := P.Left"; this trigger is an aggregate with a box
--  component, and it fires on a statement with no call at all.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_R9_Fp_Box_Plain_Target is
   type Leaf is record
      K : Integer := 0;
   end record;
   type Rec is record
      K    : Integer := 0;
      A, B : null or Leaf;
   end record;
   R : Rec;
begin
   R := (K => 1, A => Leaf'(K => 2), B => null);
   R := (K => R.A.K, A => null, B => <>);
   Put_Line ("ok" & R.K'Image);
exception
   when E : Program_Error => Put_Line ("PE " & Exception_Message (E));
end Opt_R9_Fp_Box_Plain_Target;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: ok 2
