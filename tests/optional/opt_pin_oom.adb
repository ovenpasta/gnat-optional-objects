--  Interference check (pins), review6/rt/oom (item 7): Storage_Error while
--  the generated Adjust of an optional copy takes its pins (the group stack
--  or the pin table cannot grow, injected with -Wl,--wrap=malloc, see
--  support/opt_fail_malloc.ads). The pins are taken in the block whose
--  cleanup removes them, and a pin that fails records nothing: no pin is
--  left after the exception, and the source can be released. (The partial
--  copy leaks, decision 3 of the plan, hence VALGRIND-ACCESS.)

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Interfaces.C; use type Interfaces.C.size_t;
with System.Optional_Pins;
with Opt_Fail_Malloc; use Opt_Fail_Malloc;
with Opt_Pin_Oom_P; use Opt_Pin_Oom_P;
procedure Opt_Pin_Oom is
   type Size_List is array (1 .. 2) of Interfaces.C.size_t;
begin
   --  256 bytes: growth of the group stack from 16 to 32 entries; 2048
   --  bytes: growth of the pin table from 64 to 128 entries

   for Size of Size_List'(256, 2048) loop
      X := Node'(P => <>, K => (others => (Sub => Pay'(S => (others => 'a')))));
      Fail_Hits := 0;
      Fail_Size := Size;
      begin
         Y := X;
         Put_Line ("copy succeeded (injection missed)");
      exception
         when E : Storage_Error =>
            Put_Line ("copy: Storage_Error");
      end;
      Put_Line ("injected failures:" & Fail_Hits'Image
                & ", pins left:" & System.Optional_Pins.Pin_Count'Image
                & ", group mark:" & System.Optional_Pins.Group_Mark'Image);
      begin
         X := null;
         Put_Line ("X := null OK");
      exception
         when E : Program_Error =>
            Put_Line ("X := null: Program_Error");
      end;
      Y := null;
   end loop;
end Opt_Pin_Oom;

--  TEST: run -gnatX0
--  WITH: support/opt_fail_malloc.ads support/opt_fail_malloc.adb
--  WITH: support/opt_pin_oom_p.ads support/opt_pin_oom_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: copy: Storage_Error
--  OUTPUT: injected failures: 1, pins left: 0, group mark: 0
--  OUTPUT: X := null OK
--  OUTPUT: copy: Storage_Error
--  OUTPUT: injected failures: 1, pins left: 0, group mark: 0
--  OUTPUT: X := null OK

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_fail_malloc.ads support/opt_fail_malloc.adb
--  WITH: support/opt_pin_oom_p.ads support/opt_pin_oom_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: copy: Storage_Error
--  OUTPUT: injected failures: 1, pins left: 0, group mark: 0
--  OUTPUT: X := null OK
--  OUTPUT: copy: Storage_Error
--  OUTPUT: injected failures: 1, pins left: 0, group mark: 0
--  OUTPUT: X := null OK
