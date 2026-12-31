--  Another operator for the type K of Opt_Op_Hiding_P, and operators for
--  the types without one

with Opt_Op_Hiding_P; use Opt_Op_Hiding_P;
package Opt_Op_Hiding_Q is
   function "*" (L, R : null or K) return null or K is (60);
   function "and" (L, R : null or M) return null or M is (61);
   function "not" (L : null or M) return null or M is (62);
   function "&" (L, R : null or NS) return null or NS is ("user");
   function "/" (L, R : null or Fl) return null or Fl is (63.0);
end Opt_Op_Hiding_Q;
