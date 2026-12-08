--  review 8: legality must not depend on -gnatVc (index of a component of an
--  optional object in a declaration).
--  (source: tools/review8/c/repro/r8_gnatvc_index_decl.adb)

--  FALSE REJECTION with -gnatVc (part of -gnatVa), check on only. Found by
--  building the review7 corpus program d05_trie with -gnata -gnatVa
--  (rejected at d05_trie.adb:37:16, 38:18, 38:19); plain -gnatX0 accepts it.
--  An object declaration whose initializer reads an optional's component
--  indexed by a component of an unconstrained String formal
--  (T.Kids (W (W'First))), in a subprogram whose body then makes a call,
--  is rejected by the fail-closed verifier. Indexing by a Character formal
--  or by a local constant (C : constant Character := W (W'First)) is accepted.
--  Command: gnatmake -q -f -gnatX0 -gnatVc -gnatd_O r8_gnatvc_index_decl.adb
--  Actual:  34:13, 34:53, 34:54: error: optional object used in a construct
--           where interference cannot be checked (not yet supported)
--           -gnatd_O: rejected at 34:13 (reason 4) window from 34:10
--           N_OBJECT_DECLARATION (x3)
--  Expected: compiles and prints " 2 2" (as without -gnatVc, and with
--           -gnatVc -gnatp).
--  Rewrite: hoist the index: C : constant Character := W (W'First); and
--           use T.Kids (C); or drop -gnatVc/-gnatVa for the unit.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Gnatvc_Index_Decl is
   type Node;
   type Kids_Array is array (Character range 'a' .. 'z') of null or Node;
   type Node is record
      Count : Natural := 0;
      Kids  : Kids_Array;
   end record;
   subtype Trie is null or Node;
   procedure Bump (T : in out Trie) is
   begin
      if T = null then T := Node'(others => <>); end if;
      T.Count := T.Count + 1;
   end Bump;
   procedure Add (T : in out Trie; W : String) is
      Before : constant Natural :=
        (if T.Kids (W (W'First)) = null then 0 else T.Kids (W (W'First)).Count);
   begin
      Bump (T.Kids (W (W'First)));
      T.Count := T.Count + T.Kids (W (W'First)).Count - Before;
   end Add;
   R : Trie := Node'(others => <>);
begin
   Add (R, "abc");
   Add (R, "ax");
   Put_Line (R.Count'Image & R.Kids ('a').Count'Image);
end Opt_R9_Gnatvc_Index_Decl;

--  TEST: run -gnatX0 -gnatVc
--  VALGRIND
--  OUTPUT:  2 2
