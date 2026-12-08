--  Interference check (pins), item 0 (fail closed): the constructs where no
--  region is supported yet (see opt_pin_verify_reject.adb) are accepted by
--  the verifier when no call that may execute user code can run while the
--  reference is in use (the verifier judges these dereferences "no region
--  needed").

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Verify_Accept is
   type Rec is record
      N : Integer := 1;
   end record;
   X : null or Rec := (N => 1);

   task type TT is
      entry E (1 .. X.N + 1);
   end TT;
   task body TT is
   begin
      select
         accept E (1);
      or
         terminate;
      end select;
   end TT;

   task type TA is
      entry Fam (1 .. 2);
   end TA;
   task body TA is
   begin
      accept Fam (X.N);
   end TA;

   type TA_Arr is array (1 .. 2) of TA;
   Tasks : TA_Arr;
   T     : TT;
begin
   T.E (1);
   Tasks (1).Fam (1);
   abort Tasks (X.N + 1);
   Put_Line ("done");
end Opt_Pin_Verify_Accept;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: done

--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT: rejected: 0
--  NOT-EXPECT: elided E1 (no call): 0
