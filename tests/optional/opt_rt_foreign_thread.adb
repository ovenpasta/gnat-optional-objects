--  Run time of the interference check (review7 B4, review 8 R3): in a
--  program without the tasking run time, the pins are kept in a table of
--  the thread that used them first (the sequential mode). A thread that is
--  not an Ada task (created by C code), properly synchronized with it (the
--  main thread waits for it), may use optional objects too: its first
--  operation switches to the shared mode, which moves the pins of the main
--  thread to a table that every thread sees (formerly Program_Error, fail
--  safe). Here the foreign thread pins B2 (and ends without unpinning it,
--  so its table stays counted in Pins_In_Use), sees the pin of the main
--  thread on B1 (Check_Release raises Program_Error, Detach marks it
--  detached), and Unpin of a block it has not pinned does nothing.

with Ada.Exceptions;       use Ada.Exceptions;
with Ada.Text_IO;          use Ada.Text_IO;
with Interfaces.C;         use Interfaces.C;
with System;               use System;
with System.Optional_Pins; use System.Optional_Pins;

procedure Opt_Rt_Foreign_Thread is

   function pthread_create
     (Thread : access Interfaces.C.unsigned_long;
      Attr   : Address;
      Start  : Address;
      Arg    : Address) return int
     with Import, Convention => C, External_Name => "pthread_create";

   function pthread_join
     (Thread : Interfaces.C.unsigned_long; Result : Address) return int
     with Import, Convention => C, External_Name => "pthread_join";

   B1, B2 : aliased Integer := 0;

   Max : constant := 100;
   type Message is record
      Text : String (1 .. Max);
      Last : Natural := 0;
   end record;

   Results : array (1 .. 4) of Message;

   procedure Set (R : in out Message; S : String) is
      L : constant Natural := Natural'Min (S'Length, Max);
   begin
      R.Text (1 .. L) := S (S'First .. S'First + L - 1);
      R.Last := L;
   end Set;

   function Foreign (Arg : Address) return Address
     with Convention => C;

   function Foreign (Arg : Address) return Address is
      pragma Unreferenced (Arg);
   begin
      begin
         Pin (B2'Address);
         Set (Results (1), "no exception");
      exception
         when E : Program_Error =>
            Set (Results (1), Exception_Message (E));
      end;

      begin
         Check_Release (B1'Address);
         Set (Results (2), "no exception");
      exception
         when E : Program_Error =>
            Set (Results (2), Exception_Message (E));
      end;

      begin
         Set (Results (3), Detach (B1'Address)'Image);
      exception
         when E : Program_Error =>
            Set (Results (3), Exception_Message (E));
      end;

      Set (Results (4), Unpin (B1'Address)'Image);
      return Null_Address;
   end Foreign;

   Thread : aliased Interfaces.C.unsigned_long;
   Last   : Boolean;

begin
   Pin (B1'Address);

   if pthread_create
        (Thread'Access, Null_Address, Foreign'Address, Null_Address) /= 0
     or else pthread_join (Thread, Null_Address) /= 0
   then
      Put_Line ("cannot create a thread");
   end if;

   Put_Line ("foreign Pin: " & Results (1).Text (1 .. Results (1).Last));
   Put_Line ("foreign Check_Release: "
             & Results (2).Text (1 .. Results (2).Last));
   Put_Line ("foreign Detach: " & Results (3).Text (1 .. Results (3).Last));
   Put_Line ("foreign Unpin: " & Results (4).Text (1 .. Results (4).Last));

   begin
      Check_Release (B1'Address);
      Put_Line ("main: NOT detected");
   exception
      when E : Program_Error =>
         Put_Line ("main: " & Exception_Message (E));
   end;

   Last := Unpin (B1'Address);
   Put_Line ("main: pin count" & Pin_Count'Image
             & ", pins in use" & Pins_In_Use'Image);
end Opt_Rt_Foreign_Thread;

--  TEST: run -gnatX0
--  VALGRIND-ACCESS
--  OUTPUT: foreign Pin: no exception
--  OUTPUT: foreign Check_Release: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: foreign Detach: TRUE
--  OUTPUT: foreign Unpin: FALSE
--  OUTPUT: main: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: main: pin count 0, pins in use 2
