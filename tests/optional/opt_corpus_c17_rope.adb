--  Non-interference corpus (review6/corpus/src/c17_rope.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  A rope (binary tree of string chunks). Exercises: a part passed by
--  reference to a procedure that releases/replaces a SIBLING subtree; a
--  loop over one subtree's array that releases the other subtree; swap of
--  sibling optionals; X := F (X); X := F (X.Left); X.Left := F (X);
--  functions with in out parameters that pop from a part; recursion where
--  the visitor, called with one node, replaces a different node (through
--  an access value to the enclosing tree object).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C17_Rope is

   type Chunk is record
      Len  : Natural := 0;
      Text : String (1 .. 8) := (others => ' ');
   end record;

   type Rope_Node is record
      Leaf        : Chunk;
      Weight      : Natural := 0;
      Left, Right : null or Rope_Node;
   end record;

   subtype Rope is null or Rope_Node;

   function Leaf (S : String) return Rope is
     (Rope_Node'(Leaf => (S'Length, S & (S'Length + 1 .. 8 => ' ')),
                 Weight => S'Length, others => <>));

   function Length (R : Rope) return Natural is
     (if R = null then 0
      elsif R.Left = null and then R.Right = null then R.Leaf.Len
      else Length (R.Left) + Length (R.Right));

   function Concat (A, B : Rope) return Rope is
     (Rope_Node'(Weight => Length (A), Left => A, Right => B, others => <>));

   function To_String (R : Rope) return String is
     (if R = null then ""
      elsif R.Left = null and then R.Right = null
      then R.Leaf.Text (1 .. R.Leaf.Len)
      else To_String (R.Left) & To_String (R.Right));

   function Rebalanced (R : Rope) return Rope is
      S : constant String := To_String (R);
   begin
      if S'Length <= 8 then
         return Leaf (S);
      end if;
      declare
         Mid : constant Positive := S'First + 7;
      begin
         return Concat (Rebalanced (Leaf (S (S'First .. S'First + 7))),
                        Rebalanced (Concat (Leaf (S (S'First + 8 .. Mid)),
                                            Leaf (S (Mid + 1 .. S'Last)))));
      exception
         when Constraint_Error =>
            return Concat (Leaf (S (S'First .. Mid)),
                           Rebalanced (Leaf (S (Mid + 1 .. S'Last))));
      end;
   end Rebalanced;

   procedure Upcase_And_Drop (C : in out Chunk; Other : in out Rope) is
   begin
      for I in 1 .. C.Len loop
         if C.Text (I) in 'a' .. 'z' then
            C.Text (I) := Character'Val (Character'Pos (C.Text (I)) - 32);
         end if;
      end loop;
      Other := null;
   end Upcase_And_Drop;

   procedure Swap (A, B : in out Rope) is
      T : constant Rope := A;
   begin
      A := B;
      B := T;
   end Swap;

   function Pop_Left (R : in out Rope) return Rope is
      Result : constant Rope := R.Left;
   begin
      R.Left := null;
      return Result;
   end Pop_Left;

   type Rope_Access is access all Rope;
   Doc : aliased Rope;
   Target : Rope_Access := Doc'Access;

   procedure Visit (R : in out Rope; Depth : Natural) is
   begin
      if R = null then
         return;
      end if;
      if Depth >= 2 and then R.Left = null then
         --  called with a leaf deep in Doc.Left; replace Doc.Right (a
         --  different node, not an ancestor of R)
         Target.all.Right := Leaf ("<" & R.Leaf.Text (1) & ">");
      end if;
      Visit (R.Left, Depth + 1);
   end Visit;

   R : Rope;
begin
   R := Concat (Concat (Leaf ("hello"), Leaf (", ")),
                Concat (Leaf ("rope"), Leaf (" world")));
   Put_Line ("[" & To_String (R) & "]" & Length (R)'Image);

   Upcase_And_Drop (R.Left.Left.Leaf, R.Left.Right);
   Put_Line ("upcase+drop sibling: [" & To_String (R) & "]");

   for C of R.Right.Left.Leaf.Text loop
      if C = 'p' then
         R.Right.Right := Leaf ("!");
      end if;
      C := (if C = 'o' then '0' else C);
   end loop;
   Put_Line ("loop+replace sibling: [" & To_String (R) & "]");

   Swap (R.Left, R.Right);
   Swap (R.Right.Left, R.Right.Right);
   Put_Line ("swapped: [" & To_String (R) & "]");

   R := Rebalanced (R);
   Put_Line ("rebalanced: [" & To_String (R) & "]");
   R := Rebalanced (R.Left);
   Put_Line ("X := F (X.Left): [" & To_String (R) & "]");
   R := Concat (R, Leaf ("tail"));
   R.Left := Concat (Leaf ("{"), R);
   Put_Line ("X.Left := F (X): [" & To_String (R) & "]");

   declare
      P : constant Rope := Pop_Left (R.Left);
   begin
      Put_Line ("popped: [" & To_String (P) & "] rest: [" & To_String (R)
                & "]");
   end;

   Doc := Concat (Concat (Concat (Leaf ("a"), Leaf ("b")), Leaf ("c")),
                  Leaf ("d"));
   Visit (Doc.Left, 1);
   Put_Line ("visit: [" & To_String (Doc) & "]");
   Visit (Doc, 0);
   Put_Line ("visit: [" & To_String (Doc) & "]");
   Doc := null;
   R := null;
end Opt_Corpus_C17_Rope;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: [hello, rope world] 17
--  OUTPUT: upcase+drop sibling: [HELLOrope world]
--  OUTPUT: loop+replace sibling: [HELLOr0pe!]
--  OUTPUT: swapped: [r0pe!HELLO]
--  OUTPUT: rebalanced: [r0pe!HELLO]
--  OUTPUT: X := F (X.Left): [r0pe!HEL]
--  OUTPUT: X.Left := F (X): [{r0pe!HELtailtail]
--  OUTPUT: popped: [{] rest: [r0pe!HELtailtail]
--  OUTPUT: visit: [abc<a>]
--  OUTPUT: visit: [abc<a>]

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: [hello, rope world] 17
--  OUTPUT: upcase+drop sibling: [HELLOrope world]
--  OUTPUT: loop+replace sibling: [HELLOr0pe!]
--  OUTPUT: swapped: [r0pe!HELLO]
--  OUTPUT: rebalanced: [r0pe!HELLO]
--  OUTPUT: X := F (X.Left): [r0pe!HEL]
--  OUTPUT: X.Left := F (X): [{r0pe!HELtailtail]
--  OUTPUT: popped: [{] rest: [r0pe!HELtailtail]
--  OUTPUT: visit: [abc<a>]
--  OUTPUT: visit: [abc<a>]

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: [hello, rope world] 17
--  OUTPUT: upcase+drop sibling: [HELLOrope world]
--  OUTPUT: loop+replace sibling: [HELLOr0pe!]
--  OUTPUT: swapped: [r0pe!HELLO]
--  OUTPUT: rebalanced: [r0pe!HELLO]
--  OUTPUT: X := F (X.Left): [r0pe!HEL]
--  OUTPUT: X.Left := F (X): [{r0pe!HELtailtail]
--  OUTPUT: popped: [{] rest: [r0pe!HELtailtail]
--  OUTPUT: visit: [abc<a>]
--  OUTPUT: visit: [abc<a>]

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: [hello, rope world] 17
--  OUTPUT: upcase+drop sibling: [HELLOrope world]
--  OUTPUT: loop+replace sibling: [HELLOr0pe!]
--  OUTPUT: swapped: [r0pe!HELLO]
--  OUTPUT: rebalanced: [r0pe!HELLO]
--  OUTPUT: X := F (X.Left): [r0pe!HEL]
--  OUTPUT: X.Left := F (X): [{r0pe!HELtailtail]
--  OUTPUT: popped: [{] rest: [r0pe!HELtailtail]
--  OUTPUT: visit: [abc<a>]
--  OUTPUT: visit: [abc<a>]
