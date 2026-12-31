package Opt_Formal_Op_P is
   type K is range -100 .. 100;
   function "+" (L, R : null or K) return null or K is (50);
   function "-" (L : null or K) return null or K is (51);
   function "*" (L : null or K; R : K) return K is (52);
   function "<" (L, R : null or K) return Boolean is (True);
   function F (L : null or K) return null or K;
   procedure Q (L : null or K; N : out Integer);

   type R is record
      X : Integer;
   end record;
   function "+" (L, Q : null or R) return null or R;
end Opt_Formal_Op_P;
