--  Incomplete types used in null inclusions and completed by a private
--  type, a private extension, a task type or a protected type
--  (review2/b/b01.ads, b35.ads, b36.ads), and records that are limited
--  because of a component and have a self-referencing optional component
--  (review2/b/b48.ads, b49.ads, review2/a17): all rejected at the first
--  null inclusion of the type.

package Opt_Reject_Completion is
   type Root is tagged null record;
   type T1;
   type T2;
   type T3;
   type T4;
   type R is record
      A : null or T1;
      B : null or T2;
      C : null or T3;
      D : null or T4;
   end record;
   type T1 is private;
   type T2 is new Root with private;
   task type T3;
   protected type T4 is
      procedure P;
   end T4;

   type Lim is limited null record;
   type R2 is record
      L    : Lim;
      Next : null or R2;
   end record;

   task type TT;
   type R3 is record
      T    : TT;
      Next : null or R3;
   end record;

   type L4;
   type R4 is record
      C : null or L4;
   end record;
   type L4 is record
      T : TT;
   end record;
private
   type T1 is record
      I : Integer;
   end record;
   type T2 is new Root with record
      I : Integer;
   end record;
end Opt_Reject_Completion;

--  TEST: error -gnatX0
--  EXPECT: opt_reject_completion.ads:15:19: error: null inclusion is not yet supported for private types
--  EXPECT: opt_reject_completion.ads:16:19: error: null inclusion is not yet supported for private types
--  EXPECT: opt_reject_completion.ads:17:19: error: null inclusion is not yet supported for task types
--  EXPECT: opt_reject_completion.ads:18:19: error: null inclusion is not yet supported for protected types
--  EXPECT: opt_reject_completion.ads:30:22: error: null inclusion is not yet supported for limited types
--  EXPECT: opt_reject_completion.ads:36:22: error: null inclusion is not yet supported for limited types
--  EXPECT: opt_reject_completion.ads:41:19: error: null inclusion is not yet supported for limited types
--  ERRORS: 7
