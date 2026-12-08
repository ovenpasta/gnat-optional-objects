--  review 8 e38: C : Chunk := R (indefinite copy of the value of an optional
--  object): accepted.
--  (source: tools/review8/c/repro/e38_indefinite_copy_decl.adb)

--  e38_chunks false rejection #2 (verifier, reason 4)
--  Command:  gnatmake -q -f -gnatX0 -gnatd_O e38_indefinite_copy_decl.adb
--  Actual:   e38_indefinite_copy_decl.adb:28:20: error: optional object used in
--            a construct where interference cannot be checked (not yet supported)
--            -gnatd_O: "rejected at ...:28:20 (reason 4) window from ...:28:20
--            N_OBJECT_DECLARATION"
--  Expected: accepted; prints "hello" / "Hello" as with -gnatX0 -gnatp.
--            C is a variable of the indefinite type Chunk initialised by a copy
--            of R's value; nothing refers into R's block after the declaration.
--  Notes:    happens only for an indefinite (discriminated, no default) type,
--            and only if R is used again later next to a call (Show (R.S), or
--            C.Next := Upper (R.Next) as in e38_chunks.Upper). The same with
--            a non-discriminated record type (C : Node := R) is accepted.
--  Rewrite:  declare the copy as an optional:  C : Rope := R;  (accepted at
--            -O0/-O2, same output). NOT sufficient (still rejected): an explicit
--            constraint C : Chunk (R.N) := R; C : Chunk := Chunk'(R);
--            K : constant Chunk := R; C : Chunk := K;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Indef_Copy_Decl is
   type Chunk (N : Natural) is record
      S    : String (1 .. N);
      Next : null or Chunk;
   end record;
   subtype Rope is null or Chunk;
   procedure Show (S : String) is
   begin
      Put_Line (S);
   end Show;
   procedure P (R : Rope) is
      C : Chunk := R;
   begin
      Show (R.S);
      C.S (1) := 'H';
      Show (C.S);
   end P;
   X : Rope := Chunk'(5, "hello", null);
begin
   P (X);
end Opt_R9_Indef_Copy_Decl;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: hello
--  OUTPUT: Hello
