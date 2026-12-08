--  Membership test of an optional object with its designated subtype (AI22-
--  0152-1, 4.5.2(28)): Y in P is True iff Y is not null. A constrained or
--  predicated subtype of the designated type is not yet supported.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Membership_Designated is
   type P is record
      N : Integer := 1;
   end record;
   subtype Opt_P is null or P;
   Y : Opt_P;
begin
   Put_Line (Boolean'Image (Y in P) & Boolean'Image (Y not in P)
             & Boolean'Image (Y in null));
   Y := (N => 2);
   Put_Line (Boolean'Image (Y in P) & Boolean'Image (Y not in P)
             & Boolean'Image (Y in null) & Boolean'Image (Y in Opt_P));
end Opt_Membership_Designated;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: FALSETRUETRUE
--  OUTPUT: TRUEFALSEFALSETRUE
