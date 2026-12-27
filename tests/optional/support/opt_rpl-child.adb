package body Opt_Rpl.Child is
   function Drop (X : Pair) return Pair is
      Y : Pair := X;
   begin
      Y.A := X.A.L;
      Y.B.L := null;
      return Y;
   end Drop;

   function Mk (X : T) return W is
     ((X, W'(X.L, null, null), U'(K => X.K, L => null, M => X)));

   function Sum (X : W) return Integer is
     ((if X.O = null then 0 else Sum (X.O))
      + (if X.P = null then 0 else Sum (X.P))
      + (if X.Q = null then 0 else Sum (X.Q)));
end Opt_Rpl.Child;
