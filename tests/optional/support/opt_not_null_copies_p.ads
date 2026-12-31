--  Library-level uses of "not null S" and "S range A .. B", for
--  opt_not_null_copies.adb

package Opt_Not_Null_Copies_P is
   function One return Integer is (1);
   subtype Opt_Int is null or Integer;
   subtype Dyn is Opt_Int range One .. One + 9;
   type Rec is record
      A : not null Opt_Int := 1;
      B : Opt_Int range 1 .. 10 := null;
      C : Dyn := 2;
   end record;
   V : Opt_Int range 1 .. 10;
   W : not null Opt_Int range 1 .. 10 := 3;
   type Shape is tagged null record;
   procedure Set (S : in out Shape; X : not null Opt_Int);
   function Get (S : Shape; X : not null Opt_Int) return not null Opt_Int
     with Pre'Class => X > 0, Post'Class => Get'Result >= X;
   procedure Nothing (S : Shape; X : not null Opt_Int) is null;
   type Child is new Shape with null record;
   overriding function Get (S : Child; X : Integer) return Integer;
   function Inl (X : not null Opt_Int; Y : Dyn) return not null Opt_Int
     with Inline;
   procedure Sep (X : not null Opt_Int; R : out not null Opt_Int);
end Opt_Not_Null_Copies_P;
