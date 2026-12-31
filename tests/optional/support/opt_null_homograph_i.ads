--  Expressions that are analyzed again where a type is derived, for
--  opt_null_homograph_inherit*.adb: "<" and F are resolved here.

package Opt_Null_Homograph_I is
   type T is array (Positive range <>) of Integer;
   type R is record
      A : Integer;
   end record;

   T2 : constant T := (1, 3);

   function F (X : R) return Boolean is (X.A = 1);

   type Cond is tagged record
      X : T (1 .. 2) := (1, 2);
      V : R := (A => 1);
   end record;
   function Q (Y : Cond) return Integer is (1)
     with Pre'Class  => Y.X < T2 and then F (Y.V),
          Post'Class => Q'Result > 0 and then Y.X < T2;

   type Inv is tagged private
     with Type_Invariant'Class => Value (Inv) < T2;
   function Value (X : Inv) return T;
   procedure Set (X : in out Inv; I : Integer);

   type Dic is tagged private
     with Default_Initial_Condition => Value (Dic) < T2 and then F ((A => 1));
   function Value (X : Dic) return T;

   function D
     (B : Boolean := T2 < T2; C : Boolean := F ((A => 1))) return Boolean
   is (C and then not B);

private
   type Inv is tagged record
      C : T (1 .. 2) := (1, 2);
   end record;
   type Dic is tagged record
      C : T (1 .. 2) := (1, 2);
   end record;
   function Value (X : Inv) return T is (X.C);
   function Value (X : Dic) return T is (X.C);
end Opt_Null_Homograph_I;
