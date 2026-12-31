--  The first to name the optional types are a generic child that has no
--  instance and the generic body of a unit that depends on this one
package Opt_Wp_B is
   type T is record A : Integer := 1; S : String (1 .. 3) := "abc"; end record;
   type C is (Red, Green);
   function Go return Boolean;
end Opt_Wp_B;
