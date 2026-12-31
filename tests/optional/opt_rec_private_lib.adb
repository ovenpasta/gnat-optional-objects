--  Recursive private types of library packages, compiled separately from
--  their clients: null inclusions of the partial view here (the wrapper is
--  that of the package), in a public and a private child unit, a subunit, a
--  nested package, and a library-level instance of a generic package.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Rpl;     use Opt_Rpl;
with Opt_Rpl.Child;
with Opt_Rpl_Inst;

procedure Opt_Rec_Private_Lib is
   package C renames Opt_Rpl.Child;
   package I renames Opt_Rpl_Inst;

   use type C.Pair;

   A : T := Mk (1, Mk (2, Mk (3)));
   B : null or T := Next (A);
   D : null or U := U'(Mk (10, Two));
   E : null or R := Push (Push (Mk (1), 2), 3);
   F : C.Pair := (A, E);
   G : C.Pair;
   H : null or C.W := C.Mk (A);
   J : null or I.T := I.Push (I.Push (I.Nil, Mk (4)), E);
   V : Nested.V;

begin
   Put_Line ("T" & Sum (A)'Image & Sum (B)'Image & Sum (Two)'Image
             & Report (A)'Image & " " & Boolean'Image (B = A));
   A := B;
   B := A;
   Put_Line ("T" & Sum (A)'Image & " " & Boolean'Image (B = A));
   Put_Line ("U" & Sum (D)'Image);
   Put_Line ("R" & Sum (E)'Image & Sum (C.Rest (E))'Image);

   G := C.Drop (F);
   Put_Line ("pair" & Sum (G.A)'Image & Sum (G.B)'Image & " "
             & Boolean'Image (F = G));
   G := F;
   F.B := E'Move;
   Put_Line ("pair " & Boolean'Image (F = G) & " " & Boolean'Image (E = null));

   Put_Line ("W" & C.Sum (H)'Image);
   H := null;

   Put_Line ("instance" & I.Length (J)'Image & Sum (I.Top (J))'Image);
   J := I.Rest (J);
   Put_Line ("instance" & I.Length (J)'Image & Sum (I.Top (J))'Image);

   V := Nested.Push (Nested.Push (V, A), Two);
   Put_Line ("nested" & Nested.Sum (V)'Image);
   D := null;
end Opt_Rec_Private_Lib;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_rpl.ads support/opt_rpl.adb
--  WITH: support/opt_rpl-sum_u.adb support/opt_rpl-priv.ads
--  WITH: support/opt_rpl-priv.adb support/opt_rpl-child.ads
--  WITH: support/opt_rpl-child.adb support/opt_rpl_gen.ads
--  WITH: support/opt_rpl_gen.adb support/opt_rpl_inst.ads
--  VALGRIND
--  OUTPUT: T 6 5 2 3 FALSE
--  OUTPUT: T 5 TRUE
--  OUTPUT: U 30
--  OUTPUT: R 6 3
--  OUTPUT: pair 5 3 FALSE
--  OUTPUT: pair TRUE TRUE
--  OUTPUT: W 18
--  OUTPUT: instance 2 6
--  OUTPUT: instance 1 4
--  OUTPUT: nested 7

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_rpl.ads support/opt_rpl.adb
--  WITH: support/opt_rpl-sum_u.adb support/opt_rpl-priv.ads
--  WITH: support/opt_rpl-priv.adb support/opt_rpl-child.ads
--  WITH: support/opt_rpl-child.adb support/opt_rpl_gen.ads
--  WITH: support/opt_rpl_gen.adb support/opt_rpl_inst.ads
--  VALGRIND
--  OUTPUT: T 6 5 2 3 FALSE
--  OUTPUT: T 5 TRUE
--  OUTPUT: U 30
--  OUTPUT: R 6 3
--  OUTPUT: pair 5 3 FALSE
--  OUTPUT: pair TRUE TRUE
--  OUTPUT: W 18
--  OUTPUT: instance 2 6
--  OUTPUT: instance 1 4
--  OUTPUT: nested 7
