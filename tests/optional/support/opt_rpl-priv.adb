package body Opt_Rpl.Priv is
   function Copy (X : T) return null or T is (X);
   function Length (X : null or T) return Natural is
     (if X = null then 0 else 1 + Length (X.L));
end Opt_Rpl.Priv;
