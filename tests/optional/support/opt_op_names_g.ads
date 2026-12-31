--  See opt_op_names.adb

generic
   type T is range <>;
   with function "+" (L, R : T) return T is <>;
   with function "<" (L, R : T) return Boolean is <>;
package Opt_Op_Names_G is
   function Sum (A, B : T) return T;
   function Less (A, B : T) return Boolean;

   --  A nested generic whose defaults are the formals of the outer one

   generic
      with function "+" (L, R : T) return T is <>;
   package Inner is
      function Sum (A, B : T) return T is (A + B);
   end Inner;

   function Nested_Sum (A, B : T) return T;
end Opt_Op_Names_G;
