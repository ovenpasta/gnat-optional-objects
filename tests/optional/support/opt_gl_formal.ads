--  null or F, F a formal type of the outer generic unit, in a nested one

package Opt_Gl_Formal is
   type R is record
      S : String (1 .. 3) := "abc";
   end record;

   generic
      type F is private;
   package Out_G is
      generic
      package In_G is
         V : null or F;
      end In_G;
   end Out_G;

   package O1 is new Out_G (R);
   package J is new O1.In_G;
end Opt_Gl_Formal;
