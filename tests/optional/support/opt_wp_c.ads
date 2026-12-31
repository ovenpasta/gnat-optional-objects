--  The body of an instance in the spec uses the optional types, which are
--  first named in the body of the package
with Opt_Wp_Gen;
package Opt_Wp_C is
   type T is record A : Integer := 1; end record;
   package I is new Opt_Wp_Gen (T, (A => 3));
   generic
   package G is
      function Two return Boolean;
   end G;
   function Three return Boolean;
end Opt_Wp_C;
