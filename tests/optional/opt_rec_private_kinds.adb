--  Recursive private types of the other kinds: limited view, unknown and
--  known discriminants, variant parts, Type_Invariant, predicate, tagged
--  types, private extensions (of a recursive private type too), and an
--  untagged view of a tagged type.

pragma Assertion_Policy (Check);

with Ada.Assertions;
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Rec_Private_Kinds is

   package Lim is
      type T is limited private;
      procedure Push (X : in out T; K : Integer);
      function Sum (X : T) return Integer;
   private
      type T is record
         K : Integer := 0;
         L : null or T;
      end record;
   end Lim;

   package body Lim is
      procedure Push (X : in out T; K : Integer) is
      begin
         X := (K, X);
      end Push;

      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));
   end Lim;

   package Unk is
      type T (<>) is private;
      function Next (X : T) return null or T;
      function Mk (K : Integer; N : null or T := null) return T;
      function Sum (X : T) return Integer;
   private
      type T is record
         K : Integer;
         L : null or T;
      end record;
   end Unk;

   package body Unk is
      function Next (X : T) return null or T is (X.L);
      function Mk (K : Integer; N : null or T := null) return T is ((K, N));
      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));
   end Unk;

   package Disc is
      type T (D : Natural) is private;
      function Mk (D : Natural; N : null or T := null) return T;
      function Sum (X : T) return Integer;
   private
      type T (D : Natural) is record
         B : String (1 .. D) := (others => 'x');

         case D is
            when 0      => null;
            when others => L : null or T;
         end case;
      end record;
   end Disc;

   package body Disc is
      function Mk (D : Natural; N : null or T := null) return T is
         R : T (D);
      begin
         if D /= 0 then
            R.L := N;
         end if;

         return R;
      end Mk;

      function Sum (X : T) return Integer is
        (if X.D = 0 then 1000
         else X.B'Length + (if X.L = null then 0 else Sum (X.L)));
   end Disc;

   package Var is
      type T is private;
      function Leaf (V : Integer) return T;
      function Add (L, R : T) return T;
      function Eval (X : T) return Integer;
   private
      type T (Is_Leaf : Boolean := True) is record
         case Is_Leaf is
            when True  => V : Integer := 0;
            when False => L, R : null or T;
         end case;
      end record;
   end Var;

   package body Var is
      function Leaf (V : Integer) return T is ((True, V));
      function Add (L, R : T) return T is ((False, L, R));
      function Eval (X : T) return Integer is
        (if X.Is_Leaf then X.V else Eval (X.L) + Eval (X.R));
   end Var;

   package Inv is
      type T is private with Type_Invariant => Sorted (T);
      function Sorted (X : T) return Boolean;
      function Mk (K : Integer) return T;
      function Push (X : T; K : Integer) return T;
      function Top (X : T) return Integer;
   private
      type T is record
         K : Integer := 1;
         L : null or T;
      end record;
   end Inv;

   package body Inv is
      function Sorted (X : T) return Boolean is
        (X.L = null or else (X.K > X.L.K and then Sorted (X.L)));
      function Mk (K : Integer) return T is ((K, null));
      function Push (X : T; K : Integer) return T is ((K, X));
      function Top (X : T) return Integer is (X.K);
   end Inv;

   package Pred is
      type T is private;
      function Mk (K : Integer; N : null or T := null) return T;
      function Sum (X : T) return Integer;
   private
      type T is record
         K : Integer := 1;
         L : null or T;
      end record
        with Dynamic_Predicate => T.K < 100;
   end Pred;

   package body Pred is
      function Mk (K : Integer; N : null or T := null) return T is ((K, N));
      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));
   end Pred;

   type Root is tagged record
      R : Integer := 2;
   end record;

   package Tag is
      type T is new Root with private;
      function Mk (K : Integer; N : null or T := null) return T;
      function Sum (X : T) return Integer;

      type X is new T with private;
      overriding function Mk (K : Integer; N : null or T := null) return X;
      function Deep (K : Integer) return X;
      overriding function Sum (Y : X) return Integer;

      type U is tagged private;
      function Next (Z : U) return null or U;
      function Mk (K : Integer) return U;
      function Get (Z : U) return Integer;

      type V is private;
      function Mk (K : Integer) return V;
      function Sum (Z : V) return Integer;
   private
      type T is new Root with record
         K : Integer := 1;
         L : null or T;
      end record;

      type X is new T with record
         XL : null or X;
         YL : null or T;
      end record;

      type U is tagged record
         K : Integer := 1;
         L : null or U;
      end record;

      type V is tagged record
         K : Integer := 1;
         L : null or V;
      end record;
   end Tag;

   package body Tag is
      function Mk (K : Integer; N : null or T := null) return T is
        ((2, K, N));
      overriding function Mk (K : Integer; N : null or T := null) return X is
        ((T'(Mk (K, N)) with null, N));
      function Deep (K : Integer) return X is
        ((T'(Mk (K)) with X'(T'(Mk (K + 1)) with null, null), Mk (K + 2)));
      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));
      overriding function Sum (Y : X) return Integer is
        (Sum (T (Y)) + (if Y.XL = null then 0 else Sum (Y.XL))
         + (if Y.YL = null then 0 else Sum (Y.YL)));
      function Next (Z : U) return null or U is (Z.L);
      function Mk (K : Integer) return U is ((K, U'(K + 1, null)));
      function Get (Z : U) return Integer is (Z.K);
      function Mk (K : Integer) return V is ((K, V'(K + 1, null)));
      function Sum (Z : V) return Integer is
        (Z.K + (if Z.L = null then 0 else Sum (Z.L)));
   end Tag;

begin
   declare
      X : Lim.T;
   begin
      Lim.Push (X, 4);
      Lim.Push (X, 5);
      Put_Line ("limited" & Lim.Sum (X)'Image);
   end;

   declare
      X : constant Unk.T := Unk.Mk (3, Unk.Mk (4));
      Y : null or Unk.T := X;
   begin
      Put_Line ("unknown" & Unk.Sum (Y)'Image);
      Y := Unk.Next (Y);
      Put_Line ("unknown" & Unk.Sum (Y)'Image);
      Y := Unk.Next (Y);
      declare
         use Unk;
      begin
         Put_Line ("unknown " & Boolean'Image (Y = null));
      end;
   end;

   declare
      use Disc;
      X : null or Disc.T := Disc.Mk (3, Disc.Mk (5, Disc.Mk (0)));
      Y : constant null or Disc.T := X;
   begin
      Put_Line ("discriminant" & Disc.Sum (X)'Image & X.D'Image & " "
                & Boolean'Image (X = Y));
      X := Disc.Mk (1);
      Put_Line ("discriminant" & Disc.Sum (X)'Image & Y.D'Image);
   end;

   declare
      use Var;
      X : Var.T := Add (Leaf (1), Add (Leaf (2), Leaf (3)));
      Y : null or Var.T := X;
   begin
      X := Add (X, Y);
      Put_Line ("variant" & Eval (X)'Image & Eval (Y)'Image);
      Y := Leaf (7);
      X := Y;
      Put_Line ("variant" & Eval (X)'Image);
   end;

   declare
      X : Inv.T := Inv.Push (Inv.Mk (1), 2);
      Y : constant null or Inv.T := X;
   begin
      X := Inv.Push (X, 3);
      Put_Line ("invariant" & Inv.Top (X)'Image & Inv.Top (Y)'Image);
      X := Inv.Push (X, 0);
      Put_Line ("not reached");
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("invariant" & Inv.Top (X)'Image);
   end;

   declare
      X : null or Pred.T := Pred.Mk (1, Pred.Mk (2));
   begin
      Put_Line ("predicate" & Pred.Sum (X)'Image);
      X := Pred.Mk (1, Pred.Mk (200));
      Put_Line ("not reached");
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("predicate" & Pred.Sum (X)'Image);
   end;

   declare
      use Tag;
      A : X := Deep (10);
      B : constant null or X := A;
      C : null or T := T (A);
      W : T'Class := A;
      N : null or U := U'(Mk (6));
      M : null or V := V'(Mk (6));
   begin
      Put_Line ("tagged" & Sum (A)'Image & Sum (B)'Image & Sum (C)'Image
                & Sum (W)'Image & " " & Boolean'Image (A = B) & " "
                & Boolean'Image (T (A) = C));
      A := Mk (1);
      Put_Line ("tagged " & Boolean'Image (A = B));
      W := T'Class (X'(B));
      Put_Line ("tagged" & Sum (W)'Image);
      C := Mk (5, C);
      Put_Line ("tagged" & Sum (C)'Image);
      N := N.Next;
      Put_Line ("tagged" & N.Get'Image & " " & Boolean'Image (N.Next = null));
      Put_Line ("untagged view" & Sum (M)'Image);
      M := null;
   end;
end Opt_Rec_Private_Kinds;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: limited 9
--  OUTPUT: unknown 7
--  OUTPUT: unknown 4
--  OUTPUT: unknown TRUE
--  OUTPUT: discriminant 1008 3 TRUE
--  OUTPUT: discriminant 1 3
--  OUTPUT: variant 12 6
--  OUTPUT: variant 7
--  OUTPUT: invariant 3 2
--  OUTPUT: invariant 3
--  OUTPUT: predicate 3
--  OUTPUT: predicate 3
--  OUTPUT: tagged 33 33 10 33 TRUE TRUE
--  OUTPUT: tagged FALSE
--  OUTPUT: tagged 33
--  OUTPUT: tagged 15
--  OUTPUT: tagged 7 TRUE
--  OUTPUT: untagged view 13

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: limited 9
--  OUTPUT: unknown 7
--  OUTPUT: unknown 4
--  OUTPUT: unknown TRUE
--  OUTPUT: discriminant 1008 3 TRUE
--  OUTPUT: discriminant 1 3
--  OUTPUT: variant 12 6
--  OUTPUT: variant 7
--  OUTPUT: invariant 3 2
--  OUTPUT: invariant 3
--  OUTPUT: predicate 3
--  OUTPUT: predicate 3
--  OUTPUT: tagged 33 33 10 33 TRUE TRUE
--  OUTPUT: tagged FALSE
--  OUTPUT: tagged 33
--  OUTPUT: tagged 15
--  OUTPUT: tagged 7 TRUE
--  OUTPUT: untagged view 13
