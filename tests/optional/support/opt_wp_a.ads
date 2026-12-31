--  Its nongeneric child is the first to name the optional types
package Opt_Wp_A is
   type T is record A : Integer := 1; B : Boolean := True; end record;
   type C is (Red, Green);
   type P is private;
   function Go return Boolean;
private
   type P is record S : String (1 .. 2) := "pp"; end record;
end Opt_Wp_A;
