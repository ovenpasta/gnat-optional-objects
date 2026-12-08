--  Interference check (pins), W7 with an array of records with optional
--  components in the payload: the generated Adjust pins the blocks owned by
--  the elements on the group stack of the task (their number is not known
--  statically). The user-defined Adjust of the copy releases one of them:
--  Program_Error, no invalid access; the partial copy leaks (decision 3 of
--  the plan), hence VALGRIND-ACCESS.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Pin_Adjust_Array_P; use Opt_Pin_Adjust_Array_P; with Ada.Finalization;
procedure Opt_Pin_Adjust_Array is
begin
   X := Node'(P => (Ada.Finalization.Controlled with Kill => False),
              K => (others => (Sub => Pay'(S => (others => 'a')))));
   X.P.Kill := True;
   begin
      Y := X;
      Put_Line ("copied " & Y.K (1).Sub.S (1));
   exception
      when Program_Error => Put_Line ("Program_Error");
   end;
   X := null; Y := null;
end Opt_Pin_Adjust_Array;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_adjust_array_p.ads
--  WITH: support/opt_pin_adjust_array_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: Program_Error

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_adjust_array_p.ads
--  WITH: support/opt_pin_adjust_array_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: Program_Error
