--  The invariants of a type include those of the values of its components null
--  or D: records, arrays, nested types, variant parts, extensions, derived
--  types, a type with an invariant of its own, recursive types and null values.
--  The numbers of checks of the first lines are those of components of type D.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_invariant_comp_p.ads support/opt_invariant_comp_p.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec 1 1 1 AE
--  OUTPUT: arr 3 3 3 AE
--  OUTPUT: matrix 12 12 8 AE
--  OUTPUT: nested 6 4 2 AE
--  OUTPUT: variant 0 3 3 AE
--  OUTPUT: root 1 1 1 AE
--  OUTPUT: ext 2 2 1 AE
--  OUTPUT: derived 1 1 1 AE
--  OUTPUT: both 7 7 2 AE
--  OUTPUT: mutual 2 2 AE
--  OUTPUT: tree 5 3 AE
--  OUTPUT: null 1 1 AE
--  OUTPUT: visible 1 1 AE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_invariant_comp_p.ads support/opt_invariant_comp_p.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec 1 1 1 AE
--  OUTPUT: arr 3 3 3 AE
--  OUTPUT: matrix 12 12 8 AE
--  OUTPUT: nested 6 4 2 AE
--  OUTPUT: variant 0 3 3 AE
--  OUTPUT: root 1 1 1 AE
--  OUTPUT: ext 2 2 1 AE
--  OUTPUT: derived 1 1 1 AE
--  OUTPUT: both 7 7 2 AE
--  OUTPUT: mutual 2 2 AE
--  OUTPUT: tree 5 3 AE
--  OUTPUT: null 1 1 AE
--  OUTPUT: visible 1 1 AE

with Ada.Assertions;       use Ada.Assertions;
with Ada.Text_IO;          use Ada.Text_IO;
with Opt_Invariant_Comp_P; use Opt_Invariant_Comp_P;

procedure Opt_Invariant_Component is

   generic
      Name : String;
      type T is private;
      with procedure Set (X : in out T; I : Integer);
   procedure Test;

   procedure Test is
   begin
      Checks := 0;
      declare
         X : T;
      begin
         Put (Name & Checks'Image);
         Checks := 0;
         Set (X, 5);
         Put (Checks'Image);
         Checks := 0;
         Set (X, -5);
         Put_Line (" not checked");
      end;
   exception
      when Assertion_Error =>
         Put_Line (Checks'Image & " AE");
   end Test;

   type Variant_1 is new Variant;

   procedure Test_Rec     is new Test ("rec", Rec, Set);
   procedure Test_Arr     is new Test ("arr", Arr, Set);
   procedure Test_Matrix  is new Test ("matrix", Matrix, Set);
   procedure Test_Nested  is new Test ("nested", Nested, Set);
   procedure Test_Variant is new Test ("variant", Variant_1, Set);
   procedure Test_Root    is new Test ("root", Root, Set);
   procedure Test_Ext     is new Test ("ext", Ext, Set_Ext);
   procedure Test_Derived is new Test ("derived", Derived, Set);
   procedure Test_Both    is new Test ("both", Both, Set);

   --  Null values, and types that are mutually recursive or recursive

   Sum : Natural := 0;

   package Q is
      type D is private with Type_Invariant => Ok (D);
      function Ok (X : D) return Boolean;

      type Outer is private;
      procedure Set (X : in out Outer; I : Integer);

      type Tree is private;
      procedure Set (X : in out Tree; I : Integer);

      type Holder is private;
      procedure Set (X : in out Holder; I : Integer);

      type Visible is record
         L : null or D;
      end record;
      procedure Set (X : in out Visible; I : Integer);
   private
      type D is record
         A : Integer := 1;
      end record;

      type Inner;
      type Outer is record
         N : Integer := 0;
         L : null or Inner;
      end record;
      type Inner is record
         C  : D;
         Up : null or Outer;
      end record;

      type Tree is record
         V           : D;
         Left, Right : null or Tree;
      end record;

      type Holder is record
         A, B : null or D;
      end record;
   end Q;

   package body Q is
      function Ok (X : D) return Boolean is
      begin
         Sum := Sum + 1;
         return X.A > 0;
      end Ok;

      procedure Set (X : in out Outer; I : Integer) is
      begin
         X.L :=
           Inner'(C  => (A => 1),
                  Up => Outer'(N => 1,
                               L => Inner'(C => (A => I), Up => null)));
      end Set;

      procedure Set (X : in out Tree; I : Integer) is
      begin
         X.Left :=
           Tree'(V     => (A => 1),
                 Left  => null,
                 Right => Tree'(V => (A => I), others => null));
         X.Right := X.Left;
      end Set;

      procedure Set (X : in out Holder; I : Integer) is
      begin
         X.A := null;
         X.B := D'(A => I);
      end Set;

      procedure Set (X : in out Visible; I : Integer) is
      begin
         X.L := D'(A => I);
      end Set;
   end Q;

   generic
      Name : String;
      type T is private;
      with procedure Set (X : in out T; I : Integer);
   procedure Test_Q;

   procedure Test_Q is
      X : T;
   begin
      Sum := 0;
      Set (X, 5);
      Put (Name & Sum'Image);
      Sum := 0;
      Set (X, -5);
      Put_Line (" not checked");
   exception
      when Assertion_Error =>
         Put_Line (Sum'Image & " AE");
   end Test_Q;

   procedure Test_Outer   is new Test_Q ("mutual", Q.Outer, Q.Set);
   procedure Test_Tree    is new Test_Q ("tree", Q.Tree, Q.Set);
   procedure Test_Holder  is new Test_Q ("null", Q.Holder, Q.Set);
   procedure Test_Visible is new Test_Q ("visible", Q.Visible, Q.Set);

begin
   Test_Rec;
   Test_Arr;
   Test_Matrix;
   Test_Nested;
   Test_Variant;
   Test_Root;
   Test_Ext;
   Test_Derived;
   Test_Both;
   Test_Outer;
   Test_Tree;
   Test_Holder;
   Test_Visible;
end Opt_Invariant_Component;
