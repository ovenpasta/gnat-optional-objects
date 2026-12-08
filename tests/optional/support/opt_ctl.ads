--  Helper for the run tests of optional objects: a strictly controlled
--  payload that counts its live objects, its copies and its finalizations,
--  reports double finalization and finalization of garbage, and can raise
--  an exception in the N-th Adjust or Finalize (fault injection)

with Ada.Finalization;

package Opt_Ctl is
   Live      : Integer := 0;   --  Number of live C objects
   Adj_Count : Natural := 0;   --  Number of calls to Adjust
   Fin_Count : Natural := 0;   --  Number of calls to Finalize

   Fail_Adjust_At : Integer := -1;
   --  If N >= 0, the N-th next call to Adjust (counting from 0) raises Boom

   Fail_Fin_At : Integer := -1;
   --  If N >= 0, the N-th next call to Finalize raises Boom (after having
   --  finalized the object)

   Errors : Natural := 0;
   --  Number of double finalizations and finalizations of garbage

   Boom : exception;

   type C is new Ada.Finalization.Controlled with record
      Id    : Integer := 0;
      Magic : Integer := 16#C0FFEE#;
   end record;
   overriding procedure Initialize (X : in out C);
   overriding procedure Adjust     (X : in out C);
   overriding procedure Finalize   (X : in out C);
end Opt_Ctl;
