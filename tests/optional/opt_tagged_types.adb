--  Null inclusions of specific tagged types: a controlled type (Adjust on
--  copy, Finalize on release, exactly once: the count of live objects
--  returns to 0), a tagged type with a user-defined "=" (used for the
--  equality of the optionals and for the mixed equality) and its extension
--  (dispatching through a class-wide conversion of the value), and a
--  tagged record with optional components of its own type.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Opt_Tagged_Types is
   package Ctl is
      type C is new Ada.Finalization.Controlled with record
         Id : Integer := 0;
      end record;
      overriding procedure Initialize (X : in out C);
      overriding procedure Adjust (X : in out C);
      overriding procedure Finalize (X : in out C);
      Live, Copies : Integer := 0;
      type Shape is tagged record
         W : Integer := 1;
      end record;
      function Area (S : Shape) return Integer is (S.W);
      function "=" (L, R : Shape) return Boolean is (L.W mod 10 = R.W mod 10);
      type Square is new Shape with record
         H : Integer := 2;
      end record;
      overriding function Area (S : Square) return Integer is (S.W * S.H);
   end Ctl;
   package body Ctl is
      procedure Initialize (X : in out C) is begin Live := Live + 1; end;
      procedure Adjust (X : in out C) is begin Live := Live + 1; Copies := Copies + 1; end;
      procedure Finalize (X : in out C) is
      begin
         if X.Id >= 0 then Live := Live - 1; X.Id := -1; end if;
      end;
   end Ctl;
   use Ctl;
   type Tree is tagged record
      V : C;
      L, R : null or Tree;
   end record;
   A, B : null or C;
   S : null or Shape := Shape'(W => 13);
   Q : null or Square := Square'(W => 3, H => 4);
   T : null or Tree := Tree'(V => <>, L => Tree'(V => <>, L => null, R => null), R => null);
   U : Tree;
begin
   A := C'(Ada.Finalization.Controlled with Id => 5);
   B := A;
   Put_Line (Live'Image & Copies'Image & Boolean'Image (A = B));
   B := A'Move;
   Put_Line (Live'Image & Boolean'Image (A = null) & B.Id'Image);
   Put_Line (Area (S)'Image & Area (Q)'Image & Area (Shape'Class (Q))'Image
             & Boolean'Image (S = Shape'(W => 3)));
   U := T;
   T.L := null;
   Put_Line (Live'Image & Boolean'Image (U.L /= null));
   B := null; T := null; U.L := null;
   Put_Line (Live'Image);
end Opt_Tagged_Types;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  4 1TRUE
--  OUTPUT:  3TRUE 5
--  OUTPUT:  13 12 12TRUE
--  OUTPUT:  3TRUE
--  OUTPUT:  0
--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  4 1TRUE
--  OUTPUT:  3TRUE 5
--  OUTPUT:  13 12 12TRUE
--  OUTPUT:  3TRUE
--  OUTPUT:  0
--  TEST: run -gnatX0 -gnatp
--  VALGRIND
--  OUTPUT:  4 1TRUE
--  OUTPUT:  3TRUE 5
--  OUTPUT:  13 12 12TRUE
--  OUTPUT:  3TRUE
--  OUTPUT:  0
--  TEST: run -gnatX0 -gnatp -O2
--  VALGRIND
--  OUTPUT:  4 1TRUE
--  OUTPUT:  3TRUE 5
--  OUTPUT:  13 12 12TRUE
--  OUTPUT:  3TRUE
--  OUTPUT:  0
--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT-LINE: rejected: 0
