--  Run time of the interference check (review7 B2): a stack overflow
--  (Storage_Error) in a deep recursion where each level holds a pin (a
--  by-reference actual that is a part of an optional object). The pins are
--  removed while the Storage_Error is propagated, by Unpin, which must not
--  fail even when it is called right next to the guard page: afterwards the
--  task holds no pin and the tree is releasable. The frame size of the
--  recursion varies, so that the overflow happens at many different places
--  relative to the calls to Pin and Unpin. When all the tasks are done, the
--  release checks of the environment task take their pin tables back:
--  Pins_In_Use is zero again.

with Ada.Text_IO;          use Ada.Text_IO;
with System.Optional_Pins; use System.Optional_Pins;

procedure Opt_Rt_Overflow_Unpin is

   type Node is record
      Data : Integer := 0;
      Next : null or Node;
   end record;

   Runs      : Natural := 0;
   Bad_Count : Natural := 0;
   Bad_Rel   : Natural := 0;
   Not_SE    : Natural := 0;
   pragma Atomic (Runs);

   procedure Walk (T : in out null or Node; Pad_Size : Positive) is
      Pad : String (1 .. Pad_Size);
      pragma Volatile (Pad);
   begin
      Pad (1) := 'x';

      if T = null then
         T := Node'(Data => Pad_Size, Next => null);
      end if;

      Walk (T.Next, Pad_Size);   --  pins the block of T during the call
      Pad (Pad_Size) := 'y';
   end Walk;

   task type Worker (Pad_Size : Positive) is
      pragma Storage_Size (128 * 1024);
   end Worker;

   task body Worker is
      L : null or Node;
   begin
      begin
         Walk (L, Pad_Size);
      exception
         when Storage_Error =>
            null;
         when others =>
            Not_SE := Not_SE + 1;
      end;

      if Pin_Count /= 0 then
         Bad_Count := Bad_Count + 1;
      end if;

      begin
         L := null;
      exception
         when others =>
            Bad_Rel := Bad_Rel + 1;
      end;

      Runs := Runs + 1;
   end Worker;

   N : null or Node;

begin
   --  One task at a time, frames from about 60 to 1200 bytes

   for Pad in 1 .. 64 loop
      declare
         W : Worker (Pad_Size => 3 + 17 * Pad);
      begin
         null;
      end;
   end loop;

   Put_Line ("runs:" & Runs'Image
             & ", other exceptions:" & Not_SE'Image
             & ", pins left:" & Bad_Count'Image
             & ", failed releases:" & Bad_Rel'Image);

   --  Two release checks (Pins_In_Use is not zero while a task keeps an
   --  idle table): the first marks the idle tables, the second frees them

   N := Node'(Data => 1, Next => null);
   N := null;
   N := Node'(Data => 2, Next => null);
   N := null;
   Put_Line ("pins in use:" & Pins_In_Use'Image);
end Opt_Rt_Overflow_Unpin;

--  No valgrind directive: under memcheck, any stack overflow in a task (with
--  or without optional objects) gives "uninitialised value" reports in
--  _Unwind_RaiseException, so the error count cannot be zero. Checked by
--  hand: no block definitely, indirectly or possibly lost; the blocks still
--  reachable are those of tools/valgrind-tasking-allow.txt.

--  TEST: run -gnatX0
--  SKIP-WITH: -gnatp the program waits for the Program_Error of the interference check, which -gnatp suppresses
--  OUTPUT: runs: 64, other exceptions: 0, pins left: 0, failed releases: 0
--  OUTPUT: pins in use: 0

--  TEST: run -gnatX0 -O2
--  SKIP-WITH: -gnatp the program waits for the Program_Error of the interference check, which -gnatp suppresses
--  OUTPUT: runs: 64, other exceptions: 0, pins left: 0, failed releases: 0
--  OUTPUT: pins in use: 0
