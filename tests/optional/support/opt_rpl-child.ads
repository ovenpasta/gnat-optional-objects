--  Null inclusions of the partial views in the visible part of a child, and
--  of the full views in its private part and its body

package Opt_Rpl.Child is
   type Pair is record
      A : null or T;
      B : null or R;
   end record;

   function Rest (X : R) return null or R;
   function Drop (X : Pair) return Pair;

   type W is private;
   function Mk (X : T) return W;
   function Sum (X : W) return Integer;
private
   type W is record
      O : null or T;
      P : null or W;
      Q : null or U;
   end record;

   function Rest (X : R) return null or R is (X.L);
end Opt_Rpl.Child;
