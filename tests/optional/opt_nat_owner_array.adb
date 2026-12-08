--  Step 3.2 (owner types) with arrays: assignment of an array of optionals,
--  of a slice, of an array of records with optional components, and of a
--  discriminated record with a variant holding optionals, whose source lies
--  in storage owned by the target (review3/a/a09.adb). Each payload must be
--  finalized exactly once, nothing may leak, no invalid access.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;

procedure Opt_Nat_Owner_Array is
   type Node;
   type Kids is array (1 .. 2) of null or Node;
   type Node is record
      Data : Integer := 0;
      P    : Opt_Ctl.C;
      K    : Kids;
   end record;

   function Nd (V : Integer; A, B : null or Node) return Node is
     (Data => V, P => <>, K => (A, B));
   function Leaf (V : Integer) return Node is (Nd (V, null, null));

   function Sum (K : Kids) return Integer;
   function Sum (N : null or Node) return Integer is
     (if N = null then 0 else N.Data + Sum (N.K));
   function Sum (K : Kids) return Integer is (Sum (K (1)) + Sum (K (2)));

   procedure Check (Msg : String; Got, Expected, Live : Integer) is
   begin
      if Got = Expected and then Opt_Ctl.Live = Live
        and then Opt_Ctl.Errors = 0
      then
         Put_Line ("ok   " & Msg);
      else
         Put_Line ("FAIL " & Msg & ":" & Got'Image & " live"
                   & Opt_Ctl.Live'Image & " errors" & Opt_Ctl.Errors'Image);
      end if;
   end Check;

   --  Records with optional components in an array

   type Cell is record
      Id : Integer := 0;
      O  : null or Node;
   end record;
   type Cells is array (Positive range <>) of Cell;

   type Holder is record
      C : Cells (1 .. 3);
   end record;

   --  A variant holding optionals

   type Shape (Kind : Boolean := False) is record
      case Kind is
         when True  => T : null or Node;
         when False => F : Kids;
      end case;
   end record;
   type Shape_Node is record
      S    : Shape;
      Next : null or Shape_Node;
   end record;

   --  The components in the variant are read through a formal: passing them
   --  directly (Sum (S.S.F)) is rejected, the call could change the
   --  discriminant (decision 5 of the interference check)

   function Sum_F (V : Shape) return Integer is (Sum (V.F));
   function Sum_T (V : Shape) return Integer is (Sum (V.T));
   function Nd_F (D : Integer; V : Shape) return Node is
     (Nd (D, V.F (1), V.F (2)));

   procedure Shrink (K : in out Kids) is
   begin
      K := K (1).K;
   end Shrink;

   X : null or Node;
   H : null or Holder;
   S : Shape_Node;
begin
   X := Nd (1, Nd (2, Leaf (4), null), Leaf (3));
   Check ("tree built", Sum (X), 10, 4);
   X.K := X.K (1).K;
   Check ("X.K := X.K (1).K", Sum (X), 5, 2);

   X := Nd (1, Nd (2, Leaf (4), Leaf (5)), Leaf (3));
   X.K (1 .. 2) := X.K (1).K (1 .. 2);
   Check ("slice of a part", Sum (X), 10, 3);

   X := Nd (1, Nd (2, Leaf (4), Leaf (5)), Leaf (3));
   X.K (2 .. 2) := X.K (1 .. 1);
   Check ("overlapping slices", Sum (X), 23, 7);

   X := Nd (1, Nd (2, Leaf (4), Leaf (5)), Leaf (3));
   Shrink (X.K);
   Check ("in out formal", Sum (X), 10, 3);

   H := Holder'(C => ((1, Leaf (10)), (2, Leaf (20)), (3, null)));
   H.C (3).O := Nd (30, H.C (1).O, H.C (2).O);
   Check ("records with optionals", Sum (H.C (3).O), 60, 3 + 5);
   H.C := Cells'(H.C (3), H.C (3), H.C (3));
   Check ("array of records from a part", Sum (H.C (1).O), 60, 3 + 9);

   S := (S => (Kind => True, T => Leaf (1)),
         Next => (S => (Kind => False, F => (Leaf (2), Leaf (3))),
                  Next => null));
   S := S.Next;
   Check ("variant record", Sum_F (S.S), 5, 3 + 9 + 2);
   S.S := (Kind => True, T => Nd_F (4, S.S));
   Check ("variant changed", Sum_T (S.S), 9, 3 + 9 + 3);

   X := null;
   H := null;
   S := (S => (Kind => False, F => (null, null)), Next => null);
   Check ("all released", 0, 0, 0);
end Opt_Nat_Owner_Array;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: ok   tree built
--  OUTPUT: ok   X.K := X.K (1).K
--  OUTPUT: ok   slice of a part
--  OUTPUT: ok   overlapping slices
--  OUTPUT: ok   in out formal
--  OUTPUT: ok   records with optionals
--  OUTPUT: ok   array of records from a part
--  OUTPUT: ok   variant record
--  OUTPUT: ok   variant changed
--  OUTPUT: ok   all released

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: ok   tree built
--  OUTPUT: ok   X.K := X.K (1).K
--  OUTPUT: ok   slice of a part
--  OUTPUT: ok   overlapping slices
--  OUTPUT: ok   in out formal
--  OUTPUT: ok   records with optionals
--  OUTPUT: ok   array of records from a part
--  OUTPUT: ok   variant record
--  OUTPUT: ok   variant changed
--  OUTPUT: ok   all released

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: ok   tree built
--  OUTPUT: ok   X.K := X.K (1).K
--  OUTPUT: ok   slice of a part
--  OUTPUT: ok   overlapping slices
--  OUTPUT: ok   in out formal
--  OUTPUT: ok   records with optionals
--  OUTPUT: ok   array of records from a part
--  OUTPUT: ok   variant record
--  OUTPUT: ok   variant changed
--  OUTPUT: ok   all released
