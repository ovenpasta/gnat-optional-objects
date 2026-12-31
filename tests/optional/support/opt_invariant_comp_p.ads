--  Used by opt_invariant_component.adb: D has an invariant, the other private
--  types only have it through their components, null or D.

package Opt_Invariant_Comp_P is

   Checks : Natural := 0;
   --  Number of evaluations of the invariant of D

   type D is private with Type_Invariant => Ok (D);
   function Ok (X : D) return Boolean;

   type Rec is private;
   procedure Set (X : in out Rec; I : Integer);

   type Arr is private;
   procedure Set (X : in out Arr; I : Integer);

   type Matrix is private;
   procedure Set (X : in out Matrix; I : Integer);

   type Nested is private;
   procedure Set (X : in out Nested; I : Integer);

   type Variant (K : Integer := 1) is private;
   procedure Set (X : in out Variant; I : Integer);

   type Root is tagged private;
   procedure Set (X : in out Root; I : Integer);

   type Ext is new Root with private;
   procedure Set_Ext (X : in out Ext; I : Integer);

   type Derived is private;
   procedure Set (X : in out Derived; I : Integer);

   type Both is private with Type_Invariant => Ok_Both (Both);
   function Ok_Both (X : Both) return Boolean;
   procedure Set (X : in out Both; I : Integer);

private

   type D is record
      A : Integer := 1;
   end record;

   type Rec is record
      N : Integer := 0;
      B : null or D := D'(A => 1);
   end record;

   type D_Array is array (1 .. 3) of null or D;
   type Arr is record
      A : D_Array := (1 .. 3 => D'(A => 1));
   end record;

   type Arr_Array is array (1 .. 2, 1 .. 2) of Arr;
   type Matrix is record
      M : Arr_Array;
   end record;

   type Pair is record
      P, Q : null or D := D'(A => 1);
   end record;
   function New_Pair return Pair;

   type Nested is record
      S : null or Pair := New_Pair;
      R : Pair;
   end record;

   type Variant (K : Integer := 1) is record
      F : null or D := D'(A => 1);
      case K is
         when 1 =>
            B : null or D := D'(A => 1);
         when 2 =>
            C : D;
            G : null or D;
         when others =>
            Z : Integer;
      end case;
   end record;

   type Root is tagged record
      B : null or D := D'(A => 1);
   end record;

   type Ext is new Root with record
      C : null or D := D'(A => 1);
   end record;

   type Derived is new Rec;

   type Both is record
      A : D_Array := (1 .. 3 => D'(A => 1));
      B : null or D := D'(A => 1);
      C : D;
      V : Pair;
   end record;

end Opt_Invariant_Comp_P;
