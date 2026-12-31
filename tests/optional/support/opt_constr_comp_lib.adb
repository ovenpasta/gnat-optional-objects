package body Opt_Constr_Comp_Lib is
   function Make (D : Integer) return Priv is ((D, 7, (others => 'p')));

   function Value (X : Priv) return Integer is (X.X);

   function Link (X : Node; S : null or String) return Node is
     ((T => S, P => Make (5), Next => X));

   function Text (X : Node) return null or String is (X.T);
end Opt_Constr_Comp_Lib;
