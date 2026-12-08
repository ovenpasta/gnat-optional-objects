--  Run time of the interference check (review7 B4, review 8 R1): switch
--  from the sequential mode to the shared mode when a second thread uses
--  optional objects (a task of a tasking run time loaded by dlopen after
--  the first pin, or a foreign thread). This program has no tasking: a
--  foreign thread makes a release check while the main thread holds pins
--  (some of them more than once, one of them on a detached block); the
--  test checks that the pins are seen and removed in the shared mode, and
--  that Pins_In_Use follows the meaning of the shared mode.

with Ada.Text_IO;          use Ada.Text_IO;
with System;               use System;
with System.Optional_Pins; use System.Optional_Pins;
with System.Soft_Links;

procedure Opt_Rt_Switch is

   package SSL renames System.Soft_Links;

   N : constant := 3;
   --  Number of other blocks pinned (the table of the sequential mode
   --  stays in its static entries)

   function pthread_create
     (Thread : access Long_Long_Integer;
      Attr   : Address;
      Start  : Address;
      Arg    : Address) return Integer
     with Import, Convention => C, External_Name => "pthread_create";
   function pthread_join
     (Thread : Long_Long_Integer; Result : Address)
      return Integer
     with Import, Convention => C, External_Name => "pthread_join";

   Errors : Natural := 0;

   type Blocks is array (0 .. N + 3) of aliased Long_Long_Integer;
   B : Blocks;

   function A (I : Natural) return Address is (B (I)'Address);
   --  A (0): pinned once and detached; A (1): pinned twice; A (2): never
   --  pinned; A (3 .. N + 2): pinned once; A (N + 3): pinned in the shared
   --  mode

   procedure Expect_In_Use (I : Natural; Expected : Boolean) is
   begin
      Check_Release (A (I));

      if Expected then
         Put_Line ("block" & I'Image & ": NOT detected");
      end if;

   exception
      when Program_Error =>
         if not Expected then
            Put_Line ("block" & I'Image & ": spurious Program_Error");
         end if;
   end Expect_In_Use;

   function Foreign (Arg : Address) return Address
     with Convention => C;
   function Foreign (Arg : Address) return Address is
      pragma Unreferenced (Arg);
   begin
      Expect_In_Use (2, False);
      return Null_Address;
   end Foreign;

   Last   : Boolean;
   Thread : aliased Long_Long_Integer;

begin
   Pin (A (0));
   Pin (A (1));
   Pin (A (1));

   for I in 3 .. N + 2 loop
      Pin (A (I));
   end loop;

   Put_Line ("detached: " & Detach (A (0))'Image);
   Put_Line ("sequential: pins in use" & Pins_In_Use'Image
             & ", pin count" & Pin_Count'Image);

   --  The first operation of another thread switches to the shared mode

   if Integer (pthread_create
                 (Thread'Access, Null_Address, Foreign'Address, Null_Address))
        /= 0
     or else Integer (pthread_join (Thread, Null_Address)) /= 0
   then
      Errors := Errors + 1;
   end if;

   Put_Line ("shared: pins in use" & Pins_In_Use'Image
             & ", pin count" & Pin_Count'Image);

   Expect_In_Use (0, True);
   Expect_In_Use (1, True);
   Expect_In_Use (2, False);

   for I in 3 .. N + 2 loop
      Expect_In_Use (I, True);
   end loop;

   --  A new pin in the shared mode, and the removal of the moved ones

   Pin (A (N + 3));
   Expect_In_Use (N + 3, True);
   Last := Unpin (A (N + 3));
   Expect_In_Use (N + 3, False);

   Put_Line ("last pin of the detached block: " & Unpin (A (0))'Image);
   Expect_In_Use (0, False);
   Last := Unpin (A (1));
   Expect_In_Use (1, True);
   Last := Unpin (A (1));
   Expect_In_Use (1, False);

   for I in 3 .. N + 2 loop
      Last := Unpin (A (I));
   end loop;

   --  The table of the task is kept (idle) after its last unpin: it is
   --  taken back by the second release check after it

   Put_Line ("no pin left: pins in use" & Pins_In_Use'Image
             & ", pin count" & Pin_Count'Image);
   Expect_In_Use (3, False);
   Put_Line ("after one release check: pins in use" & Pins_In_Use'Image);
   Expect_In_Use (N + 2, False);
   Put_Line ("after two release checks: pins in use" & Pins_In_Use'Image);

   Pin (A (2));
   Put_Line ("pinned again: pins in use" & Pins_In_Use'Image);
   Last := Unpin (A (2));
   Put_Line ("lock errors:" & Errors'Image);
end Opt_Rt_Switch;

--  The global area and the table allocated by the switch are never freed,
--  hence VALGRIND-ACCESS rather than VALGRIND. ("lock errors" counts the
--  failures to create or join the thread.)

--  TEST: run -gnatX0
--  VALGRIND-ACCESS
--  OUTPUT: detached: TRUE
--  OUTPUT: sequential: pins in use 6, pin count 6
--  OUTPUT: shared: pins in use 1, pin count 6
--  OUTPUT: last pin of the detached block: TRUE
--  OUTPUT: no pin left: pins in use 1, pin count 0
--  OUTPUT: after one release check: pins in use 1
--  OUTPUT: after two release checks: pins in use 0
--  OUTPUT: pinned again: pins in use 1
--  OUTPUT: lock errors: 0
