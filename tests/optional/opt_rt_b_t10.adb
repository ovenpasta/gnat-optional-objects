--  Run time of the interference check, ported from tools/review8/b/t10.adb
--  (review 8 run-time stress programs).

--  Stack overflow (Storage_Error) in deep pinned recursion in shared mode:
--  each level of Walk holds a pin on its node (by-reference formal of an
--  optional component). The overflow is caught in the task; afterwards no
--  pin may remain (Pin_Count 0) and the tree must be releasable.
--  Expected: "caught Storage_Error, pin count 0", "release ok".
with Ada.Text_IO; use Ada.Text_IO;
with System.Optional_Pins; use System.Optional_Pins;
procedure Opt_Rt_B_T10 is
   type Node is record
      Data : Integer := 0;
      Next : null or Node;
   end record;
   Depth : Natural := 0;
   pragma Volatile (Depth);
   procedure Walk (T : in out null or Node) is
      Pad : String (1 .. 200);
      pragma Volatile (Pad);
   begin
      Pad (1) := 'x';
      Depth := Depth + 1;
      if T = null then
         T := Node'(Data => Depth, Next => null);
      end if;
      Walk (T.Next);     --  pins the block of T for the duration
      Pad (200) := 'y';
   end Walk;

   task W is
      pragma Storage_Size (512 * 1024);
   end W;
   task body W is
      L : null or Node;
   begin
      begin
         Walk (L);
      exception
         when Storage_Error =>
            Put_Line ("caught Storage_Error at depth" & Depth'Image
                      & ", pin count" & Pin_Count'Image
                      & ", pins in use" & Pins_In_Use'Image);
      end;
      begin
         L := null;
         Put_Line ("release ok");
      exception
         when E : Program_Error =>
            Put_Line ("release: Program_Error (spurious)");
         when Storage_Error =>
            Put_Line ("release: Storage_Error");
      end;
   end W;
begin
   null;
end Opt_Rt_B_T10;

--  TEST: run -gnatX0
--  (no memory check: valgrind and ASan do not handle the stack overflow
--  of a task well)
--  OUTPUT: caught Storage_Error at depth 1462, pin count 0, pins in use 1
--  OUTPUT: release ok
