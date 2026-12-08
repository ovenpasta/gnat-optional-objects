--  review 8: legality must not depend on -gnatVi (scalar component of a
--  variant part as an actual).
--  (source: tools/review8/c/repro/r8_gnatvi_variant_scalar_actual.adb)

--  F1 generalisation (review8/c): with -gnatVi (included in -gnatVa) and the
--  interference check on, ANY scalar component whose subtype has invalid
--  representations (Positive, Boolean, enumeration) in the VARIANT part of
--  an optional's value, passed as an actual (F (T.W), G (T.Z)), is rejected
--  by the fail-closed verifier. Integer (no invalid values) in the variant,
--  or Positive/Boolean in a non-variant record (P.X, P.Y) are accepted.
--  Command: gnatmake -q -f -gnatX0 -gnatVi -gnatd_O r8_gnatvi_variant_scalar_actual.adb
--  Actual:  33:17: error: optional object used in a construct where
--           interference cannot be checked (not yet supported)
--           -gnatd_O: rejected at 33:17 (reason 5) window from 33:18
--           N_RAISE_CONSTRAINT_ERROR / N_OBJECT_DECLARATION
--  Expected: compiles; prints " 6" and " 4 1" (as with -gnatVd, or -gnatVi -gnatp).
--  Rewrite: copy the component first (W : constant Positive := T.W; F (W)),
--           or drop -gnatVi/-gnatVa for the unit.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Gnatvi_Variant_Actual is
   type Kind is (K_Num, K_Bin);
   type Node (K : Kind := K_Num) is record
      case K is
         when K_Num => V : Integer;
         when K_Bin => W : Positive;
      end case;
   end record;
   type Plain is record
      X : Integer;
      Y : Boolean;
   end record;
   function F (A : Integer) return Integer is (A + 1);
   function G (B : Boolean) return Integer is (if B then 1 else 0);
   T : null or Node := Node'(K => K_Bin, W => 5);
   P : null or Plain := Plain'(3, True);
begin
   Put_Line (F (T.W)'Image);
   Put_Line (F (P.X)'Image & G (P.Y)'Image);
end Opt_R9_Gnatvi_Variant_Actual;

--  TEST: run -gnatX0 -gnatVi
--  VALGRIND
--  OUTPUT:  6
--  OUTPUT:  4 1
