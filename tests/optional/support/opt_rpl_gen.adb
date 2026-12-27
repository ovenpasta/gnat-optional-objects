package body Opt_Rpl_Gen is
   function Nil return T is ((null, null));
   function Push (X : T; V : E) return T is ((V, X));
   function Rest (X : T) return null or T is (X.L);
   function Top (X : T) return E is (X.V);
   function Length (X : T) return Natural is
     (if X.L = null then 0 else 1 + Length (X.L));
end Opt_Rpl_Gen;
