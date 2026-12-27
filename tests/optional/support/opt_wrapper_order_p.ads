--  Used by opt_wrapper_order: a type and its optional wrapper are frozen by
--  the same type, first the type

package Opt_Wrapper_Order_P is

   type Pair is private;
   type Named is private;
   type Middle is private;

   function Make (I : Integer) return Pair;
   function Make (I : Integer) return Named;
   function Sum (X : Pair) return Integer;
   function Sum (X : Named) return Integer;

private

   type Item is record
      P : Integer := 1;
   end record;

   type Pair is record
      C0 : Item;
      C1 : null or Item;
   end record;

   type Item_2 is record
      P : Integer := 1;
   end record;

   subtype Opt_Item_2 is null or Item_2;

   type Named is record
      R : Item_2;
      S : Opt_Item_2 := Item_2'(P => 3);
   end record;

   type Item_3 is array (1 .. 3) of Integer;

   type Middle is record
      A : null or Item;
      B : Item_3;
      C : Item_2;
      D : null or Item_3;
   end record;

   function Make (I : Integer) return Pair is
     (C0 => (P => I), C1 => Item'(P => 10 * I));
   function Make (I : Integer) return Named is
     (R => (P => I), S => <>);
   function Sum (X : Pair) return Integer is
     (X.C0.P + (if X.C1 = null then 0 else X.C1.P));
   function Sum (X : Named) return Integer is
     (X.R.P + (if X.S = null then 0 else X.S.P));

end Opt_Wrapper_Order_P;
