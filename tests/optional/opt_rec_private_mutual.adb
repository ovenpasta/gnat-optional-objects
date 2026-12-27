--  Recursion of private types through an array component, through a second
--  type (one or both of them private, in both orders), with null inclusions
--  of the partial views in visible records, arrays and profiles, deferred
--  constants, a generic package whose private type is recursive (nested
--  instances), a type derived from a recursive private type, a container.

with Ada.Containers.Vectors;
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Rec_Private_Mutual is

   package Arr is
      type T is private;
      function Mk (K : Integer) return T;
      procedure Set (X : in out T; I : Positive; V : null or T);
      function Sum (X : T) return Integer;
   private
      type Sons is array (1 .. 3) of null or T;

      type T is record
         K : Integer := 1;
         S : Sons;
      end record;
   end Arr;

   package body Arr is
      function Mk (K : Integer) return T is ((K, (others => null)));

      procedure Set (X : in out T; I : Positive; V : null or T) is
      begin
         X.S (I) := V;
      end Set;

      function Sum (X : T) return Integer is
         R : Integer := X.K;
      begin
         for I in X.S'Range loop
            if X.S (I) /= null then
               R := R + Sum (X.S (I));
            end if;
         end loop;

         return R;
      end Sum;
   end Arr;

   --  T is private, U is a local type

   package One is
      type T is private;
      function Mk (K : Integer; N : null or T) return T;
      function Sum (X : T) return Integer;
   private
      type U is record
         L : null or T;
         N : Integer := 7;
      end record;

      type T is record
         K : Integer := 1;
         A : null or U;
         B : U;
      end record;
   end One;

   package body One is
      function Mk (K : Integer; N : null or T) return T is
        ((K, U'(N, 8), (N, 9)));
      function Sum (X : T) return Integer is
        (X.K + (if X.A = null then 0
                else X.A.N + (if X.A.L = null then 0 else Sum (X.A.L)))
         + X.B.N + (if X.B.L = null then 0 else Sum (X.B.L)));
   end One;

   --  Both types are private

   package Both is
      type T is private;
      type U is private;

      type Pub is record
         O : null or T;
         V : null or U;
      end record;

      type Pub_Array is array (1 .. 2) of null or U;

      Z   : constant T;
      Z_P : constant Pub;

      function Mk (K : Integer) return T;
      function Mk (K : Integer) return U;
      function Is_Leaf (X : T) return Boolean;
      function Sum (X : T) return Integer;
      function Get (X : Pub) return null or T is (X.O);
   private
      type T is record
         K : Integer := 1;
         L : null or T;
         W : null or U;
      end record;

      type U is record
         L : null or T;
         M : null or U;
         P : Pub;
         N : Integer := 4;
      end record;

      function Is_Leaf (X : T) return Boolean is
        (X.L = null and then X.W = null);

      Z   : constant T := (3, T'(4, null, null), null);
      Z_P : constant Pub :=
        (Z, U'(L => Z, M => null, P => <>, N => 2));

      function Mk (K : Integer) return T is
        ((K, T'(K, null, null), U'(Z, null, Z_P, K)));
      function Mk (K : Integer) return U is
        ((Mk (K), U'(others => <>), (Mk (K), null), K));
   end Both;

   package body Both is
      function Sum (X : U) return Integer is
        (X.N + (if X.L = null then 0 else Sum (X.L))
         + (if X.M = null then 0 else Sum (X.M))
         + (if X.P.O = null then 0 else Sum (X.P.O))
         + (if X.P.V = null then 0 else Sum (X.P.V)));
      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L))
         + (if X.W = null then 0 else Sum (X.W)));
   end Both;

   --  A generic package; its instances are the actuals of other instances

   generic
      type E is private;
      with function Image (X : E) return Integer;
   package Stacks is
      type T is private;
      function Nil return T;
      function Push (X : T; V : E) return T;
      function Pop (X : T) return null or T;
      function Total (X : T) return Integer;
   private
      type T is record
         V    : null or E;
         Rest : null or T;
      end record;
   end Stacks;

   package body Stacks is
      function Nil return T is ((null, null));
      function Push (X : T; V : E) return T is ((V, X));
      function Pop (X : T) return null or T is (X.Rest);
      function Total (X : T) return Integer is
        ((if X.V = null then 0 else Image (X.V))
         + (if X.Rest = null then 0 else Total (X.Rest)));
   end Stacks;

   package S1 is new Stacks (Arr.T, Arr.Sum);
   package S2 is new Stacks (S1.T, S1.Total);

   --  A type derived from a recursive private type

   type D is new Arr.T;

   package V1 is new Ada.Containers.Vectors (Positive, Arr.T, Arr."=");

begin
   declare
      A : Arr.T := Arr.Mk (1);
      B : null or Arr.T;
      C : null or D;
      V : V1.Vector;
   begin
      Arr.Set (A, 2, Arr.Mk (2));
      Arr.Set (A, 3, A);
      B := A;
      Arr.Set (A, 1, B);
      Put_Line ("array" & Arr.Sum (A)'Image & Arr.Sum (B)'Image);
      C := D (A);
      V.Append (A);
      V.Append (B);
      Arr.Set (A, 1, null);
      Put_Line ("array" & Arr.Sum (A)'Image & Sum (C)'Image
                & Arr.Sum (V (1))'Image & Arr.Sum (V (2))'Image);
   end;

   declare
      A : One.T := One.Mk (1, null);
      B : null or One.T := A;
   begin
      A := One.Mk (2, B);
      Put_Line ("one" & One.Sum (A)'Image & One.Sum (B)'Image);
      B := A;
      A := One.Mk (0, null);
      Put_Line ("one" & One.Sum (A)'Image & One.Sum (B)'Image);
   end;

   declare
      use Both;
      A : constant Pub := (Mk (5), Mk (6));
      B : Pub := A;
      C : Pub_Array := (Mk (1), null);
      D : Pub_Array := C;
      E : null or T;
   begin
      Put_Line ("both" & Sum (Get (A))'Image & Sum (Z_P.O)'Image & " "
                & Boolean'Image (A = B) & " " & Boolean'Image (C = D)
                & " " & Boolean'Image (Is_Leaf (Z)));
      E := B.O'Move;
      Put_Line ("both " & Boolean'Image (A = B) & " "
                & Boolean'Image (A.O = E));
      B.O := E;
      Put_Line ("both " & Boolean'Image (A = B));
      D (2) := D (1);
      D (1) := null;
      Put_Line ("both " & Boolean'Image (C = D));
      C (2) := C (1);
      C (1) := null;
      Put_Line ("both " & Boolean'Image (C = D));
   end;

   declare
      A : constant S1.T := S1.Push (S1.Push (S1.Nil, Arr.Mk (3)), Arr.Mk (4));
      B : constant S2.T := S2.Push (S2.Push (S2.Nil, A), A);
      C : null or S1.T := A;
      D : null or S2.T := S2.Pop (B);
   begin
      Put_Line ("generic" & S1.Total (A)'Image & S2.Total (B)'Image
                & S2.Total (D)'Image);
      C := S1.Pop (C);
      Put_Line ("generic" & S1.Total (C)'Image);
      C := S1.Pop (S1.Pop (C));
      D := S2.Pop (S2.Pop (D));
      declare
         use S1;
         use S2;
      begin
         Put_Line ("generic " & Boolean'Image (C = null) & " "
                   & Boolean'Image (D = null));
      end;
   end;
end Opt_Rec_Private_Mutual;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: array 12 6
--  OUTPUT: array 6 12 12 6
--  OUTPUT: one 55 18
--  OUTPUT: one 17 55
--  OUTPUT: both 38 7 TRUE TRUE FALSE
--  OUTPUT: both FALSE TRUE
--  OUTPUT: both TRUE
--  OUTPUT: both FALSE
--  OUTPUT: both TRUE
--  OUTPUT: generic 7 14 7
--  OUTPUT: generic 3
--  OUTPUT: generic TRUE TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: array 12 6
--  OUTPUT: array 6 12 12 6
--  OUTPUT: one 55 18
--  OUTPUT: one 17 55
--  OUTPUT: both 38 7 TRUE TRUE FALSE
--  OUTPUT: both FALSE TRUE
--  OUTPUT: both TRUE
--  OUTPUT: both FALSE
--  OUTPUT: both TRUE
--  OUTPUT: generic 7 14 7
--  OUTPUT: generic 3
--  OUTPUT: generic TRUE TRUE
