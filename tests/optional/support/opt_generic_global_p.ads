--  For opt_generic_global.adb: a null inclusion of R before the templates

package Opt_Generic_Global_P is
   type R is record
      A : Integer := 0;
   end record;

   First : null or R;

   generic
      type E is private;
   package G is
      X : null or R := (A => 3);
      Y : null or E;
      function Copy (Z : null or R) return null or R is (Z);
   end G;

   generic
      type E is private;
      Init : E;
   package Outer is
      type L is record
         V : E := Init;
      end record;

      Before : null or L := (V => Init);

      generic
      package Inner is
         X : null or L := Before;
         Y : null or R := First;
         function Get return null or L is (X);
      end Inner;

      package Here is new Inner;
   end Outer;
end Opt_Generic_Global_P;
