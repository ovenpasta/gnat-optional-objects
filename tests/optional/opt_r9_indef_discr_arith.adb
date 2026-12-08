--  review 8: arithmetic on a discriminant of an optional object in a
--  declaration: accepted.
--  (source: tools/review8/c/repro/r8_indef_discr_arith_decl.adb)

--  FALSE REJECTION (plain -gnatX0, check on; found reducing the -gnatVa
--  rejection of e38w_chunks.adb:82 "Here : constant Natural :=
--  Natural'Min (Count, R.N - Pos + 1)", which plain -gnatX0 accepts there).
--  Same family as e38_slice_concat_decl.adb / e38_indefinite_copy_decl.adb.
--  R is an optional of an INDEFINITE record (discriminant N). A constant
--  initialised with a checked computation on R's discriminant
--  (R.N - Pos + 1, R.N - Pos: Natural range check) in a declare block whose
--  statements replace R in BOTH branches (R := R.Next / R := Make (..)) is
--  rejected by the fail-closed verifier. Accepted: R.N, R.N + Pos, R.N * 2,
--  Integer instead of Natural, either branch alone, a definite record.
--  Command: gnatmake -q -f -gnatX0 -gnatd_O r8_indef_discr_arith_decl.adb
--  Actual:  31:37: error: optional object used in a construct where
--           interference cannot be checked (not yet supported)
--           -gnatd_O: rejected at 31:37 (reason 4) window from 31:47
--           N_OBJECT_DECLARATION
--  Expected: compiles and prints "de" (as with -gnatp).
--  Rewrite: N : constant Natural := R.N; Here : constant Natural := N - Pos + 1;
--           (verified: accepted, prints "de") or
--           declare Here as Integer.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Indef_Discr_Arith is
   type Chunk (N : Natural) is record
      S    : String (1 .. N);
      Next : null or Chunk;
   end record;
   subtype Rope is null or Chunk;
   function Make (S : String; Next : Rope) return Chunk is (S'Length, S, Next);
   procedure Drop (R : in out Rope; Pos : Positive) is
   begin
      declare
         Here : constant Natural := R.N - Pos + 1;
      begin
         if Here > 2 then
            R := R.Next;
         else
            R := Make ("x", R.Next);
         end if;
      end;
   end Drop;
   R : Rope := Make ("abc", Make ("de", null));
begin
   Drop (R, 1);
   Put_Line (R.S);
end Opt_R9_Indef_Discr_Arith;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: de
