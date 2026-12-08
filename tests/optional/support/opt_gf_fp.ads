--  Helper for opt_gen_formal.adb: a generic unit with a formal package

with Opt_Gf_Gen;

generic
   with package P is new Opt_Gf_Gen (<>);
package Opt_Gf_Fp is
   function Two (X : P.E) return P.Node is
     ((V => X, Next => P.Node'(V => X, Next => null)));
   Keep : null or P.E;
end Opt_Gf_Fp;
