--  The extension can also be enabled with the configuration pragma
pragma Extensions_Allowed (All_Extensions);

package Opt_Pragma is
   type T is record
      A : Integer;
   end record;

   X : null or T;
end Opt_Pragma;

--  TEST: compile -gnats -gnatdo
--  EXPECT: x : null or t;
--  NOT-EXPECT: error

--  Since phase 2.1, the object is supported (full analysis and expansion)
--  TEST: compile -gnatG
--  EXPECT: x : opt_pragma__tNI;
--  NOT-EXPECT: error
