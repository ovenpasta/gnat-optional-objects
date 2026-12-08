--  review 8 e09: legality must not depend on -gnatVa (enumeration component
--  of a variant part as an actual).
--  (source: tools/review8/c/repro/e09_gnatva_variant_enum_actual.adb)

--  e09_gnatva_variant_enum_actual: with -gnatVa, passing an enumeration
--  component of the variant part of an optional's value as an actual of a
--  call is rejected by the fail-closed verifier. Without -gnatVa, or with
--  -gnatVa -gnatp, it compiles and runs. Found in e09_parser (constant
--  folding: T := Node'(K => N_Num, Val => Apply (T.Op, T.Left.Val, ...))).
--
--  Command: gnatmake -q -f -gnatX0 -gnatVa -gnatd_O e09_gnatva_variant_enum_actual.adb
--  Actual:  e09_gnatva_variant_enum_actual.adb:49:21: error: optional object
--           used in a construct where interference cannot be checked (not
--           yet supported)
--           -gnatd_O: rejected at ...:49:21 (reason 5) window from ...:49:22
--           N_RAISE_CONSTRAINT_ERROR  (and a second one, N_OBJECT_DECLARATION)
--           reason 5 = pinned dereference whose pin is not taken on a fresh
--           pointer read (Pin_Of_Fresh_Pointer fails): the validity check
--           -gnatVa adds on the scalar actual T.O (plus the discriminant
--           check of the variant) sits between the pointer read and the pin.
--  Note: the same call in Show (T an in-mode formal) is accepted; the
--           rejected use has T a variable (also an in out formal, as in
--           e09_parser's Fold).
--  Expected: compiles (as without -gnatVa) and prints " 12" twice.
--           Not rejected when O is outside the variant part, nor with
--           -gnatVa -gnatp, nor without -gnatVa.
--  Classification: FALSE REJECTION (check on + -gnatVa only).
--  Rewrite: copy the component to a local first:
--              O : constant Op := T.O;  ... Apply (O, 3, 4)
--           (or compile the unit without -gnatVa / with -gnatVn for it).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_R9_Gnatva_Variant_Enum is
   type Op is (Add, Mul);
   type Kind is (K_Num, K_Bin);
   type Node (K : Kind := K_Num) is record
      case K is
         when K_Num => V : Integer;
         when K_Bin => O : Op;
      end case;
   end record;
   subtype Tree is null or Node;

   function Apply (O : Op; A, B : Integer) return Integer is
     (if O = Add then A + B else A * B);

   procedure Show (T : Tree) is
   begin
      Put_Line (Apply (T.O, 3, 4)'Image);
   end Show;

   T : Tree := Node'(K => K_Bin, O => Mul);
begin
   Show (T);
   Put_Line (Apply (T.O, 3, 4)'Image);
end Opt_R9_Gnatva_Variant_Enum;

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT:  12
--  OUTPUT:  12
