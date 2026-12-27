with Opt_Li_Other; with Opt_Li_Types;
generic
   type E is private;
package Opt_Li_G is
   X : null or Opt_Li_Other.S;
   Y : Opt_Li_Types.Opt;
   Z : null or E;
   A : Opt_Li_Types.Str;
   procedure Set (V : E; K : Integer);
   function Image return String;
end Opt_Li_G;
