package Opt_Type_Use_P is
   type I is null or range 1 .. 100;
   type E is null or (Low, Mid, High);
   subtype NI is not null I;
   subtype IS3 is I range 1 .. 3;
   function "+" (L, R : I) return I is (if L = null then R else L);
   function "-" (L, R : not null I) return I is (null);
   function "&" (L : I; R : E) return Integer is (7);
   procedure Show (X : I);
   procedure Show_Value (X : not null I);
   function Not_Primitive return Integer is (1);

   type W is range 1 .. 100;
   subtype OW is null or W;
   type Other is (Low, Unrelated);
end Opt_Type_Use_P;
