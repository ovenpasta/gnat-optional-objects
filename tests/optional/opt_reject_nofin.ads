--  Null inclusion needs finalization: rejected under No_Finalization
pragma Restrictions (No_Finalization);

package Opt_Reject_Nofin is
   type Tree is record
      Data : Integer;
      Next : null or Tree;
   end record;
   type R is record
      I : Integer;
   end record;
   X : null or R;
end Opt_Reject_Nofin;

--  TEST: error -gnatX0
--  EXPECT: opt_reject_nofin.ads:7:22: error: null inclusion not allowed with restriction No_Finalization
--  EXPECT: opt_reject_nofin.ads:12:16: error: null inclusion not allowed with restriction No_Finalization
--  ERRORS: 2
