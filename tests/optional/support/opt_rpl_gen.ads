--  A generic library package with a recursive private type

generic
   type E is private;
package Opt_Rpl_Gen is
   type T is private;
   function Nil return T;
   function Push (X : T; V : E) return T;
   function Rest (X : T) return null or T;
   function Top (X : T) return E;
   function Length (X : T) return Natural;
private
   type T is record
      V : null or E;
      L : null or T;
   end record;
end Opt_Rpl_Gen;
