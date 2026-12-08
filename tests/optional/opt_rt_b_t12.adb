--  Run time of the interference check, ported from tools/review8/b/t12.adb
--  (review 8 run-time stress programs).

--  Group pins across tasks: the deep copy of X (80 elements with optional
--  components: group stack on the heap, pin table grown) runs a user Adjust
--  that makes another task release the block of element 70 (not yet
--  copied): (a) explicitly, (b) by assigning the owner record (implicit
--  release: detach). Expected, for each of a and b:
--    R: Program_Error / main: copied a (or Program_Error) / X.K(70) set
--    (b: X.K(70) null if detached), pin count 0
--  and no invalid access under memcheck (a partial copy may leak).
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
with T12_P; use T12_P;
with System.Optional_Pins;
procedure Opt_Rt_B_T12 is
begin
   for M in Character range 'a' .. 'b' loop
      T12_P.Mode := M;
      X := Node'(P => (Ada.Finalization.Controlled with Kill => False),
                 K => (others => (Sub => Pay'(S => (others => 'a')))));
      X.P.Kill := True;
      begin
         Y := X;
         Put_Line ("main: copied " & Y.K (70).Sub.S (1));
      exception
         when Program_Error => Put_Line ("main: Program_Error");
      end;
      Put_Line (M & ": X.K(70) " & (if X.K (70).Sub = null then "null" else "set")
                & ", pin count" & System.Optional_Pins.Pin_Count'Image);
      X := null; Y := null;
   end loop;
end Opt_Rt_B_T12;

--  TEST: run -gnatX0
--  WITH: support/t12_p.ads support/t12_p.adb
--  VALGRIND-TASKING
--  OUTPUT: R: Program_Error
--  OUTPUT: main: copied a
--  OUTPUT: a: X.K(70) set, pin count 0
--  OUTPUT: R: Program_Error
--  OUTPUT: main: copied a
--  OUTPUT: b: X.K(70) set, pin count 0
