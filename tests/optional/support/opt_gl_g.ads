with Opt_Gl_Pk; use Opt_Gl_Pk;

generic
package Opt_Gl_G is
   V : null or Shape;
   procedure Swap (N : in out null or Integer);
   function Same_C (C : null or Num) return null or Num;
   function Same_P (P : null or Point) return null or Point;
end Opt_Gl_G;
