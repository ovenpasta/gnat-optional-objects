--  Subprograms without null for opt_null_homograph*.adb. The operators and
--  calls in this package are resolved here, not where it is used.

package Opt_Null_Homograph_P is
   type T is array (Positive range <>) of Integer;
   type R is record
      A : Integer;
   end record;

   A1 : T := (1, 2);
   A2 : T := (3, 4);

   function F (L : R) return Integer is (70);

   function D
     (B : Boolean := A1 < A2; I : Integer := F ((A => 1))) return Integer
   is (Boolean'Pos (B) + I)
     with Inline;

   function E (X, Y : T) return Boolean is
     (X < Y and then F ((A => 1)) = 70)
     with Inline;

   procedure Q (X : in out T)
     with Inline, Pre => X < A2, Post => X < A2;

   subtype S is T with Dynamic_Predicate => S < A2;

   generic
      type Z is array (Positive range <>) of Integer;
   package G is
      function L (X, Y : Z) return Boolean is (X < Y);
      function M (X, Y : T) return Boolean is (X < Y);
      function N (X : R) return Integer is (F (X));
   end G;
end Opt_Null_Homograph_P;
