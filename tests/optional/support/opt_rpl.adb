with Opt_Rpl.Priv;

package body Opt_Rpl is
   function Next (X : T) return null or T is (X.L);

   function Mk (K : Integer; N : null or T := null) return T is
     ((K, N, null));

   function Sum (X : T) return Integer is
     (X.K + (if X.L = null then 0 else Sum (X.L))
      + (if X.M = null then 0 else Sum (X.M)));

   function Mk (K : Integer; N : T) return U is
     ((K, U'(K + 1, null, N), T'(0, N, U'(5, null, null))));

   function Sum_U (X : U) return Integer is separate;
   function Sum (X : U) return Integer is (Sum_U (X));

   function Mk (K : Integer) return R is ((K, null));
   function Push (X : R; K : Integer) return R is ((K, X));

   function Sum (X : R) return Integer is
     (X.K + (if X.L = null then 0 else Sum (X.L)));

   function Report (X : T) return Integer is (Priv.Length (Priv.Copy (X)));

   package body Nested is
      function Push (X : V; Y : T) return V is ((Y, X));
      function Sum (X : V) return Integer is
        ((if X.A = null then 0 else Sum (X.A))
         + (if X.B = null then 0 else Sum (X.B)));
   end Nested;
end Opt_Rpl;
