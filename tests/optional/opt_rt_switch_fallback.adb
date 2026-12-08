--  Run time of the interference check (review7 B4, review 8 R2): the soft
--  links for RTS locks installed after the first pin (as by a tasking run
--  time loaded by dlopen without calling __gnat_optional_pins_tasking_init)
--  used to leave the program in a fallback where every operation that adds
--  a pin or looks up a block raised Program_Error. The pins no longer
--  depend on the soft links: the operations go on normally in the thread
--  that uses them (a second thread would switch to the shared mode).

with Ada.Exceptions;       use Ada.Exceptions;
with Ada.Text_IO;          use Ada.Text_IO;
with System;               use System;
with System.Optional_Pins; use System.Optional_Pins;
with System.Soft_Links;

procedure Opt_Rt_Switch_Fallback is

   package SSL renames System.Soft_Links;

   procedure Fake_Lock (L : Address) is null;
   --  Never called

   B1, B2 : aliased Integer := 0;
   Last   : Boolean;

begin
   Pin (B1'Address);
   Put_Line ("sequential: pins in use" & Pins_In_Use'Image);

   SSL.Initialize_RTS_Lock := Fake_Lock'Unrestricted_Access;
   SSL.Finalize_RTS_Lock   := Fake_Lock'Unrestricted_Access;
   SSL.Acquire_RTS_Lock    := Fake_Lock'Unrestricted_Access;
   SSL.Release_RTS_Lock    := Fake_Lock'Unrestricted_Access;

   begin
      Pin (B2'Address);
      Put_Line ("Pin: no exception");
   exception
      when E : Program_Error =>
         Put_Line ("Pin: " & Exception_Message (E));
   end;

   begin
      Check_Release (B2'Address);
      Put_Line ("Check_Release: no exception");
   exception
      when E : Program_Error =>
         Put_Line ("Check_Release: " & Exception_Message (E));
   end;

   begin
      Put_Line ("Detach: " & Detach (B2'Address)'Image);
   exception
      when E : Program_Error =>
         Put_Line ("Detach: " & Exception_Message (E));
   end;

   Last := Unpin (B1'Address);
   Put_Line ("Unpin: pin count" & Pin_Count'Image
             & ", pins in use" & Pins_In_Use'Image);
   Put_Line ("last pin of the detached block: " & Unpin (B2'Address)'Image);
   Put_Line ("pin count" & Pin_Count'Image
             & ", pins in use" & Pins_In_Use'Image);
end Opt_Rt_Switch_Fallback;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: sequential: pins in use 1
--  OUTPUT: Pin: no exception
--  OUTPUT: Check_Release: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: Detach: TRUE
--  OUTPUT: Unpin: pin count 1, pins in use 1
--  OUTPUT: last pin of the detached block: TRUE
--  OUTPUT: pin count 0, pins in use 0
