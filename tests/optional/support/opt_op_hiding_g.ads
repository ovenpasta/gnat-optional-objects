--  In a template the operators are those visible in the template

with Opt_Op_Hiding_P; use Opt_Op_Hiding_P;
generic
   type T is range <>;
package Opt_Op_Hiding_G is
   type L is range -100 .. 100;
   function "+" (A, B : null or L) return null or L is (54);
   function Global (Q : K) return K;
   function Global_Opt (Q : K) return null or K;
   function Local (Q : L) return L;
   function Formal (Q : T) return T;  --  always the predefined "+"
end Opt_Op_Hiding_G;
