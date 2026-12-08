--  Run time of the interference check (review7 B3): a stack overflow
--  (Storage_Error) in a deep recursion where each level owns a local
--  optional object, while another task holds a pin (so Pins_In_Use is not
--  zero and the finalization of each local calls Detach). Detach must not
--  fail next to the guard page when the block is not pinned: the exception
--  that reaches the handler is Storage_Error (not Program_Error from a
--  failed finalization), and every local block is freed (no leak under
--  valgrind). The frame size varies, so that the overflow happens at many
--  places relative to the calls to Detach.

with Ada.Text_IO;          use Ada.Text_IO;
with System.Optional_Pins; use System.Optional_Pins;

procedure Opt_Rt_Overflow_Detach is

   type Arr is array (1 .. 4) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;

   Runs   : Natural := 0;
   Not_SE : Natural := 0;
   pragma Atomic (Runs);

   procedure Touch_4K with No_Inline;
   procedure Touch_4K is
      B : String (1 .. 4096);
      pragma Volatile (B);
   begin
      for I in reverse 1 .. 4 loop
         B (I * 1024) := ' ';
      end loop;
   end Touch_4K;

   procedure Rec_Down (Pad_Size : Positive) is
      L   : null or Rec;
      Pad : String (1 .. Pad_Size);
      pragma Volatile (Pad);
   begin
      Pad (1) := 'x';
      Touch_4K;
      L := Rec'(others => <>);
      Rec_Down (Pad_Size);
      Pad (Pad_Size) := Character'Val (L.A (1));
   end Rec_Down;

   G : null or Rec := Rec'(others => <>);

   protected Gate is
      procedure Pinned;
      entry Wait_Pinned;
      procedure Open;
      entry Wait;
   private
      P, O : Boolean := False;
   end Gate;

   protected body Gate is
      procedure Pinned is
      begin
         P := True;
      end Pinned;

      entry Wait_Pinned when P is
      begin
         P := False;
      end Wait_Pinned;

      procedure Open is
      begin
         O := True;
      end Open;

      entry Wait when O is
      begin
         O := False;
      end Wait;
   end Gate;

   procedure Hold (A : in out Arr) is
   begin
      Gate.Pinned;
      Gate.Wait;
      A (2) := 3;
   end Hold;

   task H;
   task body H is
   begin
      Hold (G.A);   --  pins G until the workers are done
   end H;

   task type Worker (Pad_Size : Positive) is
      pragma Storage_Size (128 * 1024);
   end Worker;

   task body Worker is
   begin
      Rec_Down (Pad_Size);
   exception
      when Storage_Error =>
         Runs := Runs + 1;
      when others =>
         Not_SE := Not_SE + 1;
         Runs := Runs + 1;
   end Worker;

begin
   Gate.Wait_Pinned;

   for Pad in 1 .. 64 loop
      declare
         W : Worker (Pad_Size => 5 + 23 * Pad);
      begin
         null;
      end;
   end loop;

   Gate.Open;
   Put_Line ("runs:" & Runs'Image & ", other exceptions:" & Not_SE'Image);
end Opt_Rt_Overflow_Detach;

--  No valgrind directive: under memcheck, any stack overflow in a task (with
--  or without optional objects) gives "uninitialised value" reports in
--  _Unwind_RaiseException, so the error count cannot be zero. Checked by
--  hand: no block definitely, indirectly or possibly lost; the blocks still
--  reachable are those of tools/valgrind-tasking-allow.txt.

--  TEST: run -gnatX0
--  OUTPUT: runs: 64, other exceptions: 0

--  TEST: run -gnatX0 -O2
--  OUTPUT: runs: 64, other exceptions: 0
