--  Strictly controlled payload with counters and fault injection
with Ada.Finalization;
package Opt_Pin_Ctl is
   Live : Integer := 0;
   Fin_Count, Adj_Count : Integer := 0;
   Fail_Adjust_At : Integer := -1;   --  raise in the N-th Adjust
   Fail_Init_At : Integer := -1;
   Fail_Fin_At : Integer := -1;      --  raise in the N-th Finalize
   Boom : exception;
   type C is new Ada.Finalization.Controlled with record
      Id : Integer := 0;
      Magic : Integer := 16#C0FFEE#;
   end record;
   overriding procedure Initialize (X : in out C);
   overriding procedure Adjust (X : in out C);
   overriding procedure Finalize (X : in out C);
end Opt_Pin_Ctl;
