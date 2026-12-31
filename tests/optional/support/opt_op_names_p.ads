--  See opt_op_names.adb. "+" and "<" are visible only in the private part.

with Opt_Op_Names_G;
package Opt_Op_Names_P is
   type K is range 0 .. 100;
   package Before is new Opt_Op_Names_G (K);

   type L is range 0 .. 100;
   overriding function "+" (A, B : null or L) return null or L is (50);
   not overriding function "*" (A : null or L; B : Boolean) return L is (51);
   overriding function "<" (A, B : null or L) return Boolean is (True);
   overriding function "-" (A : null or L) return null or L;
   function Plus (A, B : L) return L is (60);
   function Less (A, B : L) return Boolean is (Integer (A) > Integer (B));
private
   function "+" (A, B : null or K) return null or K is (70);
   function "<" (A, B : null or K) return Boolean is (True);
end Opt_Op_Names_P;
