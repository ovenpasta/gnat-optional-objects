--  Core extensions (-gnatX, pragma Extensions_Allowed (On)) do not enable
--  null inclusion: it needs all extensions
pragma Extensions_Allowed (On);

package Opt_Core_Only is
   type T is record
      A : Integer;
   end record;

   X : null or T;
end Opt_Core_Only;

--  TEST: error
--  EXPECT: opt_core_only.ads:10:08: error: null inclusion is a GNAT-specific extension
--  EXPECT: unit must be compiled with -gnatX0
--  ERRORS: 2

--  TEST: error -gnatX
--  EXPECT: opt_core_only.ads:10:08: error: null inclusion is a GNAT-specific extension
--  ERRORS: 2
