--  See opt_scalar_inline.adb

package Opt_Scalar_Inline_P is
   type R is record
      A : Integer;
   end record;
   type Rec is record
      X : null or Integer;
      Z : null or R;
   end record;

   G  : null or Integer := 9;
   GR : null or R := R'(A => 8);

   function Value (X : null or Integer) return Integer with Inline_Always;
   function Opt (X : Integer) return null or Integer with Inline_Always;
   function Same (X : null or Integer) return null or Integer is (X)
     with Inline_Always;
   function Is_3 (X : null or Integer) return Boolean with Inline;
   function Comp (X : Rec) return Integer with Inline_Always;
   function Nulls (X : Rec) return Boolean with Inline;
   function Global return Integer with Inline_Always;
   function Global_R return Integer with Inline_Always;
   function Whole (X : null or R) return R with Inline_Always;
   function Image (X : null or Integer) return String with Inline;
   function Plain (X : Integer) return Integer with Inline_Always;
   procedure Swap_Null (X : in out null or Integer; Y : Integer)
     with Inline_Always;
   procedure Reset (X : in out Rec) with Inline_Always;
end Opt_Scalar_Inline_P;
