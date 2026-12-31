--  A type T and its optional wrapper are frozen together, T first, by a type
--  with a component of type T before one of type null or T: the bodies of the
--  subprograms of the wrapper need its Finalize_Address procedure. The body
--  of an invariant procedure is analyzed out of the package of the type.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_wrapper_order_p.ads
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: library 22 5
--  OUTPUT: local 33 TRUE
--  OUTPUT: private 44 FALSE
--  OUTPUT: size 1
--  OUTPUT: block 1 AE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_wrapper_order_p.ads
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: library 22 5
--  OUTPUT: local 33 TRUE
--  OUTPUT: private 44 FALSE
--  OUTPUT: size 1
--  OUTPUT: block 1 AE

with Ada.Assertions;      use Ada.Assertions;
with Ada.Text_IO;         use Ada.Text_IO;
with Opt_Wrapper_Order_P; use Opt_Wrapper_Order_P;

procedure Opt_Wrapper_Order is

   Checks : Integer := 0;

   package Values is
      type Value is private with Type_Invariant => Valid (Value);
      function Valid (X : Value) return Boolean;
      function Make (I : Integer) return Value;
   private
      type Value is record
         A : Integer := 1;
      end record;
   end Values;

   package body Values is
      function Valid (X : Value) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0;
      end Valid;

      function Make (I : Integer) return Value is (A => I);
   end Values;

   --  Without private types

   type Item is record
      P : Integer := 1;
   end record;

   type Pair is record
      C0 : Item;
      C1 : null or Item;
   end record;

   --  A visible type whose components have invariants, in a private type

   package Mixed is
      type Inner is record
         C0 : Integer := 4;
         C1 : null or Values.Value;
      end record;

      type Outer is private;
      function Make (I : Integer) return Outer;
      function Sum (X : Outer) return Integer;
      function Is_Null (X : Outer) return Boolean;
   private
      type Outer is record
         C0 : Inner;
         C1 : null or Inner;
      end record;

      function Make (I : Integer) return Outer is
        (C0 => (C0 => I, C1 => null),
         C1 => Inner'(C0 => 10 * I, C1 => null));
      function Sum (X : Outer) return Integer is (X.C0.C0 + X.C1.C0);
      function Is_Null (X : Outer) return Boolean is (X.C1 = null);
   end Mixed;

   --  The types are frozen by the attribute, in the private part

   package Sized is
      type Outer is record
         C0 : Values.Value;
         C1 : null or Values.Value;
      end record;
      procedure Set (X : in out Outer);
   private
      Known : constant Boolean := Outer'Size > 0;
   end Sized;

   package body Sized is
      procedure Set (X : in out Outer) is
      begin
         X.C1 := null;
         Checks := 0;
      end Set;
   end Sized;

   P : constant Opt_Wrapper_Order_P.Pair := Make (2);
   N : constant Named := Make (2);
   L : Pair := (C0 => (P => 3), C1 => Item'(P => 30));
   L2 : constant Pair := L;
   M : constant Mixed.Outer := Mixed.Make (4);
   Z : Sized.Outer;

begin
   Put_Line ("library" & Sum (P)'Image & Sum (N)'Image);

   L.C1 := null;
   Put_Line ("local" & Integer'Image (L2.C0.P + L2.C1.P) & " "
             & Boolean'Image (L.C1 = null));

   Put_Line ("private" & Mixed.Sum (M)'Image & " "
             & Mixed.Is_Null (M)'Image);

   Sized.Set (Z);
   Put_Line ("size" & Checks'Image);

   declare
      package B is
         type E is private;
         type T is private;
         procedure Set (X : in out E; I : Integer);
      private
         type E is record
            C : null or T;
         end record;
         type T is record
            V : Values.Value;
         end record;
      end B;

      X : B.E;

      package body B is
         procedure Set (X : in out E; I : Integer) is
         begin
            X.C := T'(V => Values.Make (I));
            Checks := 0;
         end Set;
      end B;
   begin
      B.Set (X, 5);
      Put ("block" & Checks'Image);
      B.Set (X, -5);
      Put_Line (" not checked");
   exception
      when Assertion_Error =>
         Put_Line (" AE");
   end;
end Opt_Wrapper_Order;
