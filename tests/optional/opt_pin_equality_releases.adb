--  Interference check (pins), spike2/repro/w8.adb (W8): the user-defined "="
--  of the payload, called by the generated equality with both values by
--  reference, releases one of them: the equality pins both values.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Opt_Pin_W8_P; use Opt_Pin_W8_P;
procedure Opt_Pin_Equality_Releases is
begin
   O1 := Node'(Data => 1, S => (others => 'a'));
   O2 := Node'(Data => 1, S => (others => 'a'));
   begin
      Put_Line (Boolean'Image (O1 = O2));
   exception
      when E : Program_Error => Put_Line ("Program_Error: " & Exception_Message (E));
   end;
   Put_Line ("O1 is " & (if O1 = null then "null" else "not null"));
   O1 := null; O2 := null;
end Opt_Pin_Equality_Releases;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_w8_p.ads
--  WITH: support/opt_pin_w8_p.adb
--  VALGRIND
--  OUTPUT: Program_Error: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: O1 is not null

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_w8_p.ads
--  WITH: support/opt_pin_w8_p.adb
--  VALGRIND
--  OUTPUT: Program_Error: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: O1 is not null
