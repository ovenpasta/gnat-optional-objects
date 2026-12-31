--  The invariants of the values of components null or T are checked if T is
--  being frozen when its components are, and if T is a private type of a
--  package that is not a library unit. T has invariants through its components
--  only, and is recursive in most cases. Each line gives the number of values
--  of type D in the object, and the last one of them is invalid at the end.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_invariant_comp_q.ads support/opt_invariant_comp_q.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: library tree 2 AE 2
--  OUTPUT: library pair 2 AE 2
--  OUTPUT: library optional 2 AE 2
--  OUTPUT: library inner 2 AE 2
--  OUTPUT: library outer 2 AE 2
--  OUTPUT: library array 3 AE 3
--  OUTPUT: nested tree 2 AE 2
--  OUTPUT: nested pair 2 AE 2
--  OUTPUT: nested optional 2 AE 2
--  OUTPUT: nested inner 2 AE 2
--  OUTPUT: nested outer 2 AE 2
--  OUTPUT: nested array 3 AE 3
--  OUTPUT: nested early 5 AE 5
--  OUTPUT: instance tree 2 AE 2
--  OUTPUT: instance pair 2 AE 2
--  OUTPUT: instance optional 2 AE 2
--  OUTPUT: instance inner 2 AE 2
--  OUTPUT: instance outer 2 AE 2
--  OUTPUT: instance array 3 AE 3

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_invariant_comp_q.ads support/opt_invariant_comp_q.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: library tree 2 AE 2
--  OUTPUT: library pair 2 AE 2
--  OUTPUT: library optional 2 AE 2
--  OUTPUT: library inner 2 AE 2
--  OUTPUT: library outer 2 AE 2
--  OUTPUT: library array 3 AE 3
--  OUTPUT: nested tree 2 AE 2
--  OUTPUT: nested pair 2 AE 2
--  OUTPUT: nested optional 2 AE 2
--  OUTPUT: nested inner 2 AE 2
--  OUTPUT: nested outer 2 AE 2
--  OUTPUT: nested array 3 AE 3
--  OUTPUT: nested early 5 AE 5
--  OUTPUT: instance tree 2 AE 2
--  OUTPUT: instance pair 2 AE 2
--  OUTPUT: instance optional 2 AE 2
--  OUTPUT: instance inner 2 AE 2
--  OUTPUT: instance outer 2 AE 2
--  OUTPUT: instance array 3 AE 3

with Ada.Assertions;       use Ada.Assertions;
with Ada.Text_IO;          use Ada.Text_IO;
with Opt_Invariant_Comp_Q;

procedure Opt_Invariant_Component_3 is

   package Nested is

      Checks : Natural := 0;
      --  Number of evaluations of the invariant of D

      type D is private with Type_Invariant => Ok (D);
      function Ok (X : D) return Boolean;

      --  The type of the children is frozen while the private type is

      type Tree is private;
      type Kids is array (1 .. 2) of null or Tree;
      procedure Set (X : in out Tree; I : Integer);

      type Pair_Tree is private;
      type Pair is record
         L, R : null or Pair_Tree;
      end record;
      procedure Set (X : in out Pair_Tree; I : Integer);

      type Opt_Tree is private;
      type Opt_Kids is array (1 .. 2) of null or Opt_Tree;
      procedure Set (X : in out Opt_Tree; I : Integer);

      --  The enclosing type is frozen before the type of its component

      type Outer is private;
      type Inner is private;
      type Outer_Array is array (1 .. 2) of null or Outer;
      procedure Set (X : in out Outer; I : Integer);
      procedure Set (X : in out Inner; I : Integer);
      procedure Set (X : in out Outer_Array; I : Integer);

      --  These types are frozen in the private part, before the types of their
      --  components.

      type Early is private;
      type Late is private;
      type Late_Array is private;
      procedure Set (X : in out Early; I : Integer);

   private

      type D is record
         A : Integer := 1;
      end record;

      type Tree is record
         V : D;
         K : Kids;
      end record;

      type Pair_Tree is record
         V : D;
         K : Pair;
      end record;

      type Opt_Tree is record
         V : null or D;
         K : Opt_Kids;
      end record;

      type Outer is record
         C : null or Inner;
      end record;

      type Mid is record
         W : D;
      end record;

      type Inner is record
         V : Mid;
         P : null or D;
      end record;

      type Late is record
         V : Mid;
         A : null or Late_Array;
      end record;

      type Early is record
         C : null or Late;
         T : null or Late_Array;
      end record;

      type Late_Array is array (1 .. 2) of null or Inner;

      Early_Is_Frozen : constant Boolean := Early'Size > 0;

   end Nested;

   package body Nested is

      function Ok (X : D) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0;
      end Ok;

      procedure Set (X : in out Tree; I : Integer) is
         Child : constant Tree := (V => (A => I), K => (null, null));
      begin
         X := (V => (A => 1), K => (Child, null));
         Checks := 0;
      end Set;

      procedure Set (X : in out Pair_Tree; I : Integer) is
         Child : constant Pair_Tree := (V => (A => I), K => (null, null));
      begin
         X := (V => (A => 1), K => (null, Child));
         Checks := 0;
      end Set;

      procedure Set (X : in out Opt_Tree; I : Integer) is
         Child : constant Opt_Tree := (V => D'(A => I), K => (null, null));
      begin
         X := (V => D'(A => 1), K => (Child, null));
         Checks := 0;
      end Set;

      procedure Set (X : in out Inner; I : Integer) is
      begin
         X := (V => (W => (A => 1)), P => D'(A => I));
         Checks := 0;
      end Set;

      procedure Set (X : in out Outer; I : Integer) is
      begin
         X.C := Inner'(V => (W => (A => 1)), P => D'(A => I));
         Checks := 0;
      end Set;

      procedure Set (X : in out Outer_Array; I : Integer) is
         Good, Bad : Outer;
      begin
         Good.C := Inner'(V => (W => (A => 1)), P => null);
         Bad.C := Inner'(V => (W => (A => 1)), P => D'(A => I));
         X := (Good, Bad);
         Checks := 0;
      end Set;

      procedure Set (X : in out Early; I : Integer) is
         One : constant Inner := (V => (W => (A => 1)), P => null);
         Two : constant Inner := (V => (W => (A => 1)), P => D'(A => I));
      begin
         X := (C => Late'(V => (W => (A => 1)), A => Late_Array'(One, null)),
               T => Late_Array'(One, Two));
         Checks := 0;
      end Set;

   end Nested;

   generic
   package Gen is

      Checks : Natural := 0;
      --  Number of evaluations of the invariant of D

      type D is private with Type_Invariant => Ok (D);
      function Ok (X : D) return Boolean;

      --  The type of the children is frozen while the private type is

      type Tree is private;
      type Kids is array (1 .. 2) of null or Tree;
      procedure Set (X : in out Tree; I : Integer);

      type Pair_Tree is private;
      type Pair is record
         L, R : null or Pair_Tree;
      end record;
      procedure Set (X : in out Pair_Tree; I : Integer);

      type Opt_Tree is private;
      type Opt_Kids is array (1 .. 2) of null or Opt_Tree;
      procedure Set (X : in out Opt_Tree; I : Integer);

      --  The enclosing type is frozen before the type of its component

      type Outer is private;
      type Inner is private;
      type Outer_Array is array (1 .. 2) of null or Outer;
      procedure Set (X : in out Outer; I : Integer);
      procedure Set (X : in out Inner; I : Integer);
      procedure Set (X : in out Outer_Array; I : Integer);

   private

      type D is record
         A : Integer := 1;
      end record;

      type Tree is record
         V : D;
         K : Kids;
      end record;

      type Pair_Tree is record
         V : D;
         K : Pair;
      end record;

      type Opt_Tree is record
         V : null or D;
         K : Opt_Kids;
      end record;

      type Outer is record
         C : null or Inner;
      end record;

      type Mid is record
         W : D;
      end record;

      type Inner is record
         V : Mid;
         P : null or D;
      end record;

   end Gen;

   package body Gen is

      function Ok (X : D) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0;
      end Ok;

      procedure Set (X : in out Tree; I : Integer) is
         Child : constant Tree := (V => (A => I), K => (null, null));
      begin
         X := (V => (A => 1), K => (Child, null));
         Checks := 0;
      end Set;

      procedure Set (X : in out Pair_Tree; I : Integer) is
         Child : constant Pair_Tree := (V => (A => I), K => (null, null));
      begin
         X := (V => (A => 1), K => (null, Child));
         Checks := 0;
      end Set;

      procedure Set (X : in out Opt_Tree; I : Integer) is
         Child : constant Opt_Tree := (V => D'(A => I), K => (null, null));
      begin
         X := (V => D'(A => 1), K => (Child, null));
         Checks := 0;
      end Set;

      procedure Set (X : in out Inner; I : Integer) is
      begin
         X := (V => (W => (A => 1)), P => D'(A => I));
         Checks := 0;
      end Set;

      procedure Set (X : in out Outer; I : Integer) is
      begin
         X.C := Inner'(V => (W => (A => 1)), P => D'(A => I));
         Checks := 0;
      end Set;

      procedure Set (X : in out Outer_Array; I : Integer) is
         Good, Bad : Outer;
      begin
         Good.C := Inner'(V => (W => (A => 1)), P => null);
         Bad.C := Inner'(V => (W => (A => 1)), P => D'(A => I));
         X := (Good, Bad);
         Checks := 0;
      end Set;

   end Gen;

   package Instance is new Gen;

begin
   declare
      X : Opt_Invariant_Comp_Q.Tree;
   begin
      Opt_Invariant_Comp_Q.Set (X, 1);
      Put ("library tree" & Opt_Invariant_Comp_Q.Checks'Image);
      Opt_Invariant_Comp_Q.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Opt_Invariant_Comp_Q.Checks'Image);
   end;

   declare
      X : Opt_Invariant_Comp_Q.Pair_Tree;
   begin
      Opt_Invariant_Comp_Q.Set (X, 1);
      Put ("library pair" & Opt_Invariant_Comp_Q.Checks'Image);
      Opt_Invariant_Comp_Q.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Opt_Invariant_Comp_Q.Checks'Image);
   end;

   declare
      X : Opt_Invariant_Comp_Q.Opt_Tree;
   begin
      Opt_Invariant_Comp_Q.Set (X, 1);
      Put ("library optional" & Opt_Invariant_Comp_Q.Checks'Image);
      Opt_Invariant_Comp_Q.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Opt_Invariant_Comp_Q.Checks'Image);
   end;

   declare
      X : Opt_Invariant_Comp_Q.Inner;
   begin
      Opt_Invariant_Comp_Q.Set (X, 1);
      Put ("library inner" & Opt_Invariant_Comp_Q.Checks'Image);
      Opt_Invariant_Comp_Q.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Opt_Invariant_Comp_Q.Checks'Image);
   end;

   declare
      X : Opt_Invariant_Comp_Q.Outer;
   begin
      Opt_Invariant_Comp_Q.Set (X, 1);
      Put ("library outer" & Opt_Invariant_Comp_Q.Checks'Image);
      Opt_Invariant_Comp_Q.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Opt_Invariant_Comp_Q.Checks'Image);
   end;

   declare
      X : Opt_Invariant_Comp_Q.Outer_Array;
   begin
      Opt_Invariant_Comp_Q.Set (X, 1);
      Put ("library array" & Opt_Invariant_Comp_Q.Checks'Image);
      Opt_Invariant_Comp_Q.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Opt_Invariant_Comp_Q.Checks'Image);
   end;

   declare
      X : Nested.Tree;
   begin
      Nested.Set (X, 1);
      Put ("nested tree" & Nested.Checks'Image);
      Nested.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Nested.Checks'Image);
   end;

   declare
      X : Nested.Pair_Tree;
   begin
      Nested.Set (X, 1);
      Put ("nested pair" & Nested.Checks'Image);
      Nested.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Nested.Checks'Image);
   end;

   declare
      X : Nested.Opt_Tree;
   begin
      Nested.Set (X, 1);
      Put ("nested optional" & Nested.Checks'Image);
      Nested.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Nested.Checks'Image);
   end;

   declare
      X : Nested.Inner;
   begin
      Nested.Set (X, 1);
      Put ("nested inner" & Nested.Checks'Image);
      Nested.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Nested.Checks'Image);
   end;

   declare
      X : Nested.Outer;
   begin
      Nested.Set (X, 1);
      Put ("nested outer" & Nested.Checks'Image);
      Nested.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Nested.Checks'Image);
   end;

   declare
      X : Nested.Outer_Array;
   begin
      Nested.Set (X, 1);
      Put ("nested array" & Nested.Checks'Image);
      Nested.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Nested.Checks'Image);
   end;

   declare
      X : Nested.Early;
   begin
      Nested.Set (X, 1);
      Put ("nested early" & Nested.Checks'Image);
      Nested.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Nested.Checks'Image);
   end;

   declare
      X : Instance.Tree;
   begin
      Instance.Set (X, 1);
      Put ("instance tree" & Instance.Checks'Image);
      Instance.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Instance.Checks'Image);
   end;

   declare
      X : Instance.Pair_Tree;
   begin
      Instance.Set (X, 1);
      Put ("instance pair" & Instance.Checks'Image);
      Instance.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Instance.Checks'Image);
   end;

   declare
      X : Instance.Opt_Tree;
   begin
      Instance.Set (X, 1);
      Put ("instance optional" & Instance.Checks'Image);
      Instance.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Instance.Checks'Image);
   end;

   declare
      X : Instance.Inner;
   begin
      Instance.Set (X, 1);
      Put ("instance inner" & Instance.Checks'Image);
      Instance.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Instance.Checks'Image);
   end;

   declare
      X : Instance.Outer;
   begin
      Instance.Set (X, 1);
      Put ("instance outer" & Instance.Checks'Image);
      Instance.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Instance.Checks'Image);
   end;

   declare
      X : Instance.Outer_Array;
   begin
      Instance.Set (X, 1);
      Put ("instance array" & Instance.Checks'Image);
      Instance.Set (X, -1);
      Put_Line (" not detected");
   exception
      when Assertion_Error =>
         Put_Line (" AE" & Instance.Checks'Image);
   end;
end Opt_Invariant_Component_3;
