--  Review 11, item 3: an array component whose bounds depend on a
--  discriminant, A : Arr (1 .. N), in the value of an optional object X, and
--  a call that replaces or releases X between the checks of X.A (I) and the
--  use of the element (elementary elements, then composite elements with an
--  optional part, through a nested optional; reads, writes, in out actuals
--  passed by copy and by reference, slices, a range loop, a for-of loop,
--  'Length captured in a constant, target names). The designated object of
--  an optional object is constrained by its initial value (RM 4.8(6/3)), so
--  N cannot change in place: a call can change it only by replacing or
--  releasing the block, which raises Program_Error when the block is pinned
--  (the checks made before the call are facts of the pinned dereference,
--  see Verify_Pins), or the name is evaluated again after the call with its
--  checks (Constraint_Error). Expected: no invalid access (ASan, valgrind),
--  the results below. (Case 2: the read is made before F, an order that
--  the language allows, RM 4.5(14).)
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Discr_Array_Stale is
   type Int_Array is array (Positive range <>) of Integer;
   type Leaf is record
      K : Integer := 0;
   end record;
   type Cell is record
      K : Integer := 0;
      L : null or Leaf;
   end record;
   type Cell_Array is array (Positive range <>) of Cell;
   type R (N : Natural := 0) is record
      A : Int_Array (1 .. N);
      C : Cell_Array (1 .. N);
   end record;
   type Outer is record
      Y : null or R;
   end record;
   X : null or Outer;
   Mode : Integer := 0;
   procedure Shrink is
   begin
      case Mode is
         when 1 => X.Y := R'(N => 2, A => (others => -1), C => (others => (K => -1, L => null)));
         when 2 => X.Y := null;
         when 3 => X := null;
         when others => null;
      end case;
   end Shrink;
   function F (I : Integer) return Integer is
   begin
      Shrink;
      return I;
   end F;
   procedure Inc (V : in out Integer) is
   begin
      Shrink;
      V := V + 1;
   end Inc;
   procedure Inc_A (V : in out Int_Array) is
   begin
      Shrink;
      V (V'Last) := V (V'Last) + 1;
   end Inc_A;
   procedure Inc_C (C : in out Cell) is
   begin
      Shrink;
      C.K := C.K + 1;
   end Inc_C;
   procedure Reset is
   begin
      X := Outer'(Y => R'(N => 10, A => (others => 5), C => (others => (K => 5, L => Leaf'(K => 5)))));
   end Reset;
   I   : Integer := 9;
   Sum : Integer;
   procedure Try (Tag : String; Step : Integer) is
   begin
      Reset;
      case Step is
         when 1 => X.Y.A (I) := F (1);
         when 2 => Sum := X.Y.A (I) + F (1);
         when 3 => Inc (X.Y.A (I));
         when 4 => Inc_A (X.Y.A (5 .. I));
         when 5 => for J in X.Y.A'Range loop X.Y.A (J) := F (J); end loop;
         when 6 => for E of X.Y.A loop E := F (E); end loop;
         when 7 => X.Y.A (I) := @ + F (1);
         when 8 =>
            declare
               L : constant Natural := X.Y.A'Length;
            begin
               Sum := F (1);
               X.Y.A (L) := 3;
            end;
         when 9 => X.Y.C (I).K := F (1);
         when 10 => X.Y.C (I).L := Leaf'(K => F (1));
         when 11 => X.Y.C (I).L.K := @ + F (1);
         when 12 => Inc_C (X.Y.C (I));
         when 13 => X.Y.C (I) := Cell'(K => F (1), L => null);
         when 14 => X.Y.C (2 .. I) := X.Y.C (1 .. I - 1) (1 .. F (I - 1));
         when others => null;
      end case;
      Put_Line (Tag & " ok");
   exception
      when E : others => Put_Line (Tag & " " & Exception_Name (E));
   end Try;
begin
   for M in 1 .. 3 loop
      Mode := M;
      for S in 1 .. 14 loop
         Try (M'Image & S'Image, S);
      end loop;
   end loop;
   X := null;
end Opt_Pin_Discr_Array_Stale;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 1 CONSTRAINT_ERROR
--  OUTPUT:  1 2 ok
--  OUTPUT:  1 3 PROGRAM_ERROR
--  OUTPUT:  1 4 PROGRAM_ERROR
--  OUTPUT:  1 5 CONSTRAINT_ERROR
--  OUTPUT:  1 6 PROGRAM_ERROR
--  OUTPUT:  1 7 CONSTRAINT_ERROR
--  OUTPUT:  1 8 CONSTRAINT_ERROR
--  OUTPUT:  1 9 PROGRAM_ERROR
--  OUTPUT:  1 10 PROGRAM_ERROR
--  OUTPUT:  1 11 CONSTRAINT_ERROR
--  OUTPUT:  1 12 PROGRAM_ERROR
--  OUTPUT:  1 13 CONSTRAINT_ERROR
--  OUTPUT:  1 14 PROGRAM_ERROR
--  OUTPUT:  2 1 CONSTRAINT_ERROR
--  OUTPUT:  2 2 ok
--  OUTPUT:  2 3 PROGRAM_ERROR
--  OUTPUT:  2 4 PROGRAM_ERROR
--  OUTPUT:  2 5 CONSTRAINT_ERROR
--  OUTPUT:  2 6 PROGRAM_ERROR
--  OUTPUT:  2 7 CONSTRAINT_ERROR
--  OUTPUT:  2 8 CONSTRAINT_ERROR
--  OUTPUT:  2 9 PROGRAM_ERROR
--  OUTPUT:  2 10 PROGRAM_ERROR
--  OUTPUT:  2 11 CONSTRAINT_ERROR
--  OUTPUT:  2 12 PROGRAM_ERROR
--  OUTPUT:  2 13 CONSTRAINT_ERROR
--  OUTPUT:  2 14 PROGRAM_ERROR
--  OUTPUT:  3 1 CONSTRAINT_ERROR
--  OUTPUT:  3 2 ok
--  OUTPUT:  3 3 PROGRAM_ERROR
--  OUTPUT:  3 4 PROGRAM_ERROR
--  OUTPUT:  3 5 CONSTRAINT_ERROR
--  OUTPUT:  3 6 PROGRAM_ERROR
--  OUTPUT:  3 7 CONSTRAINT_ERROR
--  OUTPUT:  3 8 CONSTRAINT_ERROR
--  OUTPUT:  3 9 PROGRAM_ERROR
--  OUTPUT:  3 10 PROGRAM_ERROR
--  OUTPUT:  3 11 CONSTRAINT_ERROR
--  OUTPUT:  3 12 PROGRAM_ERROR
--  OUTPUT:  3 13 CONSTRAINT_ERROR
--  OUTPUT:  3 14 PROGRAM_ERROR
--  TEST: run -gnatX0 -O2
--  OUTPUT:  1 1 CONSTRAINT_ERROR
--  OUTPUT:  1 2 ok
--  OUTPUT:  1 3 PROGRAM_ERROR
--  OUTPUT:  1 4 PROGRAM_ERROR
--  OUTPUT:  1 5 CONSTRAINT_ERROR
--  OUTPUT:  1 6 PROGRAM_ERROR
--  OUTPUT:  1 7 CONSTRAINT_ERROR
--  OUTPUT:  1 8 CONSTRAINT_ERROR
--  OUTPUT:  1 9 PROGRAM_ERROR
--  OUTPUT:  1 10 PROGRAM_ERROR
--  OUTPUT:  1 11 CONSTRAINT_ERROR
--  OUTPUT:  1 12 PROGRAM_ERROR
--  OUTPUT:  1 13 CONSTRAINT_ERROR
--  OUTPUT:  1 14 PROGRAM_ERROR
--  OUTPUT:  2 1 CONSTRAINT_ERROR
--  OUTPUT:  2 2 ok
--  OUTPUT:  2 3 PROGRAM_ERROR
--  OUTPUT:  2 4 PROGRAM_ERROR
--  OUTPUT:  2 5 CONSTRAINT_ERROR
--  OUTPUT:  2 6 PROGRAM_ERROR
--  OUTPUT:  2 7 CONSTRAINT_ERROR
--  OUTPUT:  2 8 CONSTRAINT_ERROR
--  OUTPUT:  2 9 PROGRAM_ERROR
--  OUTPUT:  2 10 PROGRAM_ERROR
--  OUTPUT:  2 11 CONSTRAINT_ERROR
--  OUTPUT:  2 12 PROGRAM_ERROR
--  OUTPUT:  2 13 CONSTRAINT_ERROR
--  OUTPUT:  2 14 PROGRAM_ERROR
--  OUTPUT:  3 1 CONSTRAINT_ERROR
--  OUTPUT:  3 2 ok
--  OUTPUT:  3 3 PROGRAM_ERROR
--  OUTPUT:  3 4 PROGRAM_ERROR
--  OUTPUT:  3 5 CONSTRAINT_ERROR
--  OUTPUT:  3 6 PROGRAM_ERROR
--  OUTPUT:  3 7 CONSTRAINT_ERROR
--  OUTPUT:  3 8 CONSTRAINT_ERROR
--  OUTPUT:  3 9 PROGRAM_ERROR
--  OUTPUT:  3 10 PROGRAM_ERROR
--  OUTPUT:  3 11 CONSTRAINT_ERROR
--  OUTPUT:  3 12 PROGRAM_ERROR
--  OUTPUT:  3 13 CONSTRAINT_ERROR
--  OUTPUT:  3 14 PROGRAM_ERROR
--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT-LINE: rejected: 0
