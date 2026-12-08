--  Helper for opt_gen_formal.adb: a generic child unit of Opt_Gf_Gen

generic
package Opt_Gf_Gen.Child is
   function Cons (X : E; L : null or Node) return Node is
     ((V => X, Next => L));
   Last : null or E;
end Opt_Gf_Gen.Child;
