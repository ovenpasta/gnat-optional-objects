--  A static default expression of a scalar optional component is static for the
--  rules of preelaborated units; another one is still rejected.

package Opt_Scalar_Sub_Preelab with Preelaborate is
   function F return Integer;
   type R is record
      X : null or Integer := 5;
      Y : null or Natural := 6;
      Z : null or Natural := null;
   end record;
   Good : R;
   type S is record
      X : null or Integer := F;
   end record;
   Bad : S;
end Opt_Scalar_Sub_Preelab;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_sub_preelab.ads:15:04: error: object in preelaborated unit has non-static default at line 13
--  ERRORS: 1
