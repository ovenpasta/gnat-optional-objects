--  Used by opt_invariant_component_3.adb: private types that have invariants
--  only through their components, some of which are null or the type that is
--  being frozen.

package Opt_Invariant_Comp_Q is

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

end Opt_Invariant_Comp_Q;
