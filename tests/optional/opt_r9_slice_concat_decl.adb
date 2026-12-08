--  review 8 e38: Kept : constant String := R.S (1 .. Pos - 1) & ...:
--  accepted.
--  (source: tools/review8/c/repro/e38_slice_concat_decl.adb)

--  e38_chunks false rejection #1 (verifier, reason 4)
--  Command:  gnatmake -q -f -gnatX0 -gnatd_O e38_slice_concat_decl.adb
--  Actual:   e38_slice_concat_decl.adb:32:57: error: optional object used in a
--            construct where interference cannot be checked (not yet supported)
--            (also 32:73; at -O2 additionally 32:36, the first slice)
--            -gnatd_O: "rejected at ...:32:73 (reason 4) window from ...:32:74
--            N_OBJECT_DECLARATION" (reason 4 = a dereference with no pin and a
--            call in its window, or no known window)
--  Expected: accepted (Kept is a constant String copy built from slices of
--            R.S; no reference into R's block survives the declaration), and
--            prints "hello" then "hllo" as with -gnatX0 -gnatp.
--  Notes:    needs both the if/else with R := R.Next and R := Make (...);
--            either branch alone, or a constant initialised with
--            "x" & R.S (...), is accepted. Also rejected (at R.N):
--               Kept : constant String := R.S (Pos .. R.N);  + same if/else
--  Rewrite:  copy the whole string into a constant first, then slice it:
--               Full : constant String := R.S;
--               Kept : constant String := Full (1 .. Pos - 1) & Full (Pos + 1 .. Full'Last);
--            (accepted at -O0 and -O2). NOT sufficient (still rejected):
--            hoisting only the bound (Last : constant Natural := R.N), making
--            Kept a variable, or "Full : String := R.S;" (variable: rejected,
--            while the same as a constant is accepted).
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Slice_Concat_Decl is
   type Chunk (N : Natural) is record
      S    : String (1 .. N);
      Next : null or Chunk;
   end record;
   subtype Rope is null or Chunk;
   function Make (S : String; Next : Rope := null) return Chunk is
     (N => S'Length, S => S, Next => Next);
   procedure Delete (R : in out Rope; Pos : Positive) is
   begin
      declare
         Kept : constant String := R.S (1 .. Pos - 1) & R.S (Pos + 1 .. R.N);
      begin
         if Kept'Length = 0 then
            R := R.Next;
         else
            R := Make (Kept);
         end if;
      end;
   end Delete;
   X : Rope := Make ("hello", Make ("world"));
begin
   Put_Line (X.S);
   Delete (X, 2);
   Put_Line (X.S);
end Opt_R9_Slice_Concat_Decl;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: hello
--  OUTPUT: hllo
